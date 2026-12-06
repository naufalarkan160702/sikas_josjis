import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sikas_josjis/config/app_config.dart';
import 'package:sikas_josjis/services/api_service.dart';

void main() {
  const testBaseUrl = 'https://script.google.com/macros/s/TEST_DEPLOYMENT/exec';

  setUp(() {
    AppConfig.webAppUrl = testBaseUrl;
  });

  group('ApiService - Validasi URL & Error Handling Umum', () {
    test('TC-03: melempar Exception saat webAppUrl kosong pada GET dan POST', () async {
      AppConfig.webAppUrl = '   ';
      final api = ApiService.withClient(
        MockClient((_) async => http.Response('[]', 200)),
      );

      expect(
        () => api.fetchKrupuk(),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('URL Web App Google Apps Script belum disetting'),
          ),
        ),
      );

      expect(
        () => api.insertKrupuk(
          namaKrupuk: 'Kerupuk Udang',
          harga: 10000,
          deskripsi: 'Enak',
        ),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('URL Web App Google Apps Script belum disetting'),
          ),
        ),
      );
    });

    test('TC-07: menangani TimeoutException pada GET dan POST', () async {
      final slowClient = MockClient((_) async {
        await Future.delayed(const Duration(milliseconds: 80));
        return http.Response('[]', 200);
      });

      final api = ApiService.withClient(
        slowClient,
        requestTimeout: const Duration(milliseconds: 15),
      );

      expect(
        () => api.fetchKrupuk(),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Koneksi waktu habis (Timeout)'),
          ),
        ),
      );

      expect(
        () => api.insertBahan(
          namaBahan: 'Minyak Goreng',
          kuantitas: '5 liter',
          totalBiaya: 80000,
        ),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Koneksi waktu habis saat menyimpan data'),
          ),
        ),
      );
    });

    test('menangani non-Exception error dari http client', () async {
      final errorClient = MockClient((_) async {
        throw StateError('Koneksi putus mendadak');
      });
      final api = ApiService.withClient(errorClient);

      expect(
        () => api.fetchKrupuk(),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Gagal menghubungi server'),
          ),
        ),
      );

      expect(
        () => api.insertPenjualan(
          idDataKrupuk: 'KRP-1',
          jumlahDijual: 2,
          totalPenjualan: 20000,
        ),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Gagal mengirim data ke server'),
          ),
        ),
      );
    });
  });

  group('ApiService - Endpoint Krupuk (GET, POST, Cache)', () {
    test('TC-01: fetchKrupuk mengembalikan list Krupuk saat respons 200 valid', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.queryParameters['action'], 'read_krupuk');
        return http.Response(
          jsonEncode([
            {
              'id_krupuk': 'KRP-1',
              'nama_krupuk': 'Kerupuk Bawang',
              'harga': 15000,
              'deskripsi': 'Renyah',
            },
            {
              'id_krupuk': 'KRP-2',
              'nama_krupuk': 'Kerupuk Ikan',
              'harga': 20000,
              'deskripsi': 'Tenggiri asli',
            },
          ]),
          200,
        );
      });

      final api = ApiService.withClient(mockClient);
      final list = await api.fetchKrupuk();

      expect(list.length, 2);
      expect(list[0].namaKrupuk, 'Kerupuk Bawang');
      expect(list[1].harga, 20000.0);
    });

    test('TC-02: fetchKrupuk mengembalikan list kosong saat respons [] atau bukan List', () async {
      final emptyClient = MockClient((_) async => http.Response('[]', 200));
      final apiEmpty = ApiService.withClient(emptyClient);
      expect(await apiEmpty.fetchKrupuk(), isEmpty);

      final objectClient = MockClient((_) async => http.Response('{"status":"ok"}', 200));
      final apiObj = ApiService.withClient(objectClient);
      expect(await apiObj.fetchKrupuk(), isEmpty);
    });

    test('TC-04, TC-05, TC-06: fetchKrupuk menangani status 500, Action GET tidak dikenal, dan JSON rusak', () async {
      final api500 = ApiService.withClient(
        MockClient((_) async => http.Response('Server Error', 500)),
      );
      expect(
        () => api500.fetchKrupuk(),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('kode status: 500'),
          ),
        ),
      );

      final apiActionErr = ApiService.withClient(
        MockClient((_) async => http.Response('Action GET tidak ditemukan', 200)),
      );
      expect(
        () => apiActionErr.fetchKrupuk(),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Action read_krupuk tidak dikenali'),
          ),
        ),
      );

      final apiHtml = ApiService.withClient(
        MockClient((_) async => http.Response('<html>Not JSON</html>', 200)),
      );
      expect(
        () => apiHtml.fetchKrupuk(),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Format data respon tidak valid'),
          ),
        ),
      );
    });

    test('TC-08 & TC-09: mekanisme cache dan invalidasi pada insertKrupuk & updateKrupuk', () async {
      int readCount = 0;
      final mockClient = MockClient((request) async {
        if (request.method == 'GET' &&
            request.url.queryParameters['action'] == 'read_krupuk') {
          readCount++;
          return http.Response(
            jsonEncode([
              {
                'id_krupuk': 'KRP-1',
                'nama_krupuk': 'Kerupuk Udang',
                'harga': 12000,
                'deskripsi': 'Enak',
              }
            ]),
            200,
          );
        }
        if (request.method == 'POST') {
          if (request.bodyFields['action'] == 'insert_krupuk') {
            return http.Response('Berhasil menambah data kerupuk master', 200);
          }
          if (request.bodyFields['action'] == 'update_krupuk') {
            return http.Response('Berhasil update data kerupuk', 200);
          }
        }
        return http.Response('Unexpected', 400);
      });

      final api = ApiService.withClient(mockClient);

      // Panggilan 1: hit server
      await api.fetchKrupuk();
      expect(readCount, 1);

      // Panggilan 2: ambil dari cache (server tidak dipanggil ulang)
      await api.fetchKrupuk();
      expect(readCount, 1);

      // Panggilan forceRefresh: bypass cache
      await api.fetchKrupuk(forceRefresh: true);
      expect(readCount, 2);

      // Insert mereset cache krupuk
      final insertRes = await api.insertKrupuk(
        namaKrupuk: 'Kerupuk Udang',
        harga: 12000,
        deskripsi: 'Enak',
      );
      expect(insertRes, 'Berhasil menambah data kerupuk master');
      await api.fetchKrupuk();
      expect(readCount, 3);

      // Update mereset cache krupuk
      final updateRes = await api.updateKrupuk(
        idKrupuk: 'KRP-1',
        namaKrupuk: 'Kerupuk Udang Super',
        harga: 14000,
        deskripsi: 'Mantap',
      );
      expect(updateRes, 'Berhasil update data kerupuk');
      await api.fetchKrupuk();
      expect(readCount, 4);
    });
  });

  group('ApiService - Endpoint Penjualan & Bahan Baku', () {
    test('fetchPenjualan & insertPenjualan bekerja beserta cache dan error handling', () async {
      int readCount = 0;
      final mockClient = MockClient((request) async {
        if (request.method == 'GET') {
          readCount++;
          return http.Response(
            jsonEncode([
              {
                'id_penjualan': 'PNJ-1',
                'id_data_krupuk': 'KRP-1',
                'jumlah_dijual': 5,
                'total_penjualan': 75000,
                'tanggal_penjualan': '2026-11-24T01:00:00.000Z',
              }
            ]),
            200,
          );
        }
        return http.Response('Berhasil mencatat penjualan', 200);
      });

      final api = ApiService.withClient(mockClient);
      final list = await api.fetchPenjualan();
      expect(list.length, 1);
      expect(list.first.totalPenjualan, 75000.0);

      // Cache hit
      await api.fetchPenjualan();
      expect(readCount, 1);

      // Insert invalidates cache
      final msg = await api.insertPenjualan(
        idDataKrupuk: 'KRP-1',
        jumlahDijual: 5,
        totalPenjualan: 75000,
      );
      expect(msg, 'Berhasil mencatat penjualan');
      await api.fetchPenjualan();
      expect(readCount, 2);

      // Non-list response
      final apiNonList = ApiService.withClient(
        MockClient((_) async => http.Response('{}', 200)),
      );
      expect(await apiNonList.fetchPenjualan(), isEmpty);

      // Action GET error & Invalid JSON
      final apiActionErr = ApiService.withClient(
        MockClient((_) async => http.Response('Action GET salah', 200)),
      );
      expect(() => apiActionErr.fetchPenjualan(), throwsException);

      final apiBadJson = ApiService.withClient(
        MockClient((_) async => http.Response('bad-json', 200)),
      );
      expect(() => apiBadJson.fetchPenjualan(), throwsException);
    });

    test('fetchBahan & insertBahan bekerja beserta cache dan error handling', () async {
      int readCount = 0;
      final mockClient = MockClient((request) async {
        if (request.method == 'GET') {
          readCount++;
          return http.Response(
            jsonEncode([
              {
                'id_bahan': 'BHN-1',
                'nama_bahan': 'Tepung Tapioka',
                'kuantitas': '2 karung',
                'total_biaya': 45000,
                'tanggal_pembelian': '2026-11-24T01:28:53.000Z',
              }
            ]),
            200,
          );
        }
        return http.Response('Berhasil mencatat belanja bahan', 200);
      });

      final api = ApiService.withClient(mockClient);
      final list = await api.fetchBahan();
      expect(list.length, 1);
      expect(list.first.namaBahan, 'Tepung Tapioka');

      // Cache hit
      await api.fetchBahan();
      expect(readCount, 1);

      // Insert invalidates cache
      final msg = await api.insertBahan(
        namaBahan: 'Tepung Tapioka',
        kuantitas: '2 karung',
        totalBiaya: 45000,
      );
      expect(msg, 'Berhasil mencatat belanja bahan');
      await api.fetchBahan();
      expect(readCount, 2);

      // Non-list response
      final apiNonList = ApiService.withClient(
        MockClient((_) async => http.Response('{}', 200)),
      );
      expect(await apiNonList.fetchBahan(), isEmpty);

      // Action GET error & Invalid JSON
      final apiActionErr = ApiService.withClient(
        MockClient((_) async => http.Response('Action GET salah', 200)),
      );
      expect(() => apiActionErr.fetchBahan(), throwsException);

      final apiBadJson = ApiService.withClient(
        MockClient((_) async => http.Response('bad-json', 200)),
      );
      expect(() => apiBadJson.fetchBahan(), throwsException);
    });
  });

  group('ApiService - Redirect 302 & Delete Record', () {
    test('POST mengikuti redirect 302 khas Google Apps Script ke endpoint echo', () async {
      const echoUrl = 'https://script.googleusercontent.com/macros/echo?user_content_key=abc';

      final mockClient = MockClient((request) async {
        if (request.method == 'POST') {
          return http.Response(
            '',
            302,
            headers: {'location': echoUrl},
          );
        }
        if (request.method == 'GET' && request.url.toString() == echoUrl) {
          return http.Response('Berhasil menghapus data dari data_krupuk', 200);
        }
        return http.Response('Not found', 404);
      });

      final api = ApiService.withClient(mockClient);
      final res = await api.deleteRecord(sheetName: 'data_krupuk', id: 'KRP-1');
      expect(res, 'Berhasil menghapus data dari data_krupuk');
    });

    test('POST menangani redirect tanpa location, redirect error, dan POST status 500', () async {
      final apiNoLocation = ApiService.withClient(
        MockClient((_) async => http.Response('Redirecting', 302)),
      );
      expect(
        await apiNoLocation.deleteRecord(sheetName: 'penjualan_kerupuk', id: 'PNJ-1'),
        'Redirecting',
      );

      final apiRedirectFail = ApiService.withClient(
        MockClient((request) async {
          if (request.method == 'POST') {
            return http.Response('', 302, headers: {'location': 'https://example.com/echo'});
          }
          return http.Response('Error', 500);
        }),
      );
      expect(
        () => apiRedirectFail.deleteRecord(sheetName: 'belanja_bahan_baku', id: 'BHN-1'),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('kode status: 500'),
          ),
        ),
      );

      final apiPostFail = ApiService.withClient(
        MockClient((_) async => http.Response('Server Down', 500)),
      );
      expect(
        () => apiPostFail.deleteRecord(sheetName: 'sheet_lain', id: 'ID-1'),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('kode status: 500'),
          ),
        ),
      );
    });

    test('deleteRecord selektif mereset cache sesuai nama sheet', () async {
      int krupukReads = 0;
      int penjualanReads = 0;
      int bahanReads = 0;

      final mockClient = MockClient((request) async {
        if (request.method == 'GET') {
          final action = request.url.queryParameters['action'];
          if (action == 'read_krupuk') krupukReads++;
          if (action == 'read_penjualan') penjualanReads++;
          if (action == 'read_bahan') bahanReads++;
          return http.Response('[]', 200);
        }
        return http.Response('Deleted', 200);
      });

      final api = ApiService.withClient(mockClient);
      await api.fetchKrupuk();
      await api.fetchPenjualan();
      await api.fetchBahan();
      expect(krupukReads, 1);
      expect(penjualanReads, 1);
      expect(bahanReads, 1);

      // Hapus data_krupuk hanya mereset cache krupuk
      await api.deleteRecord(sheetName: 'data_krupuk', id: 'KRP-1');
      await api.fetchKrupuk();
      await api.fetchPenjualan();
      await api.fetchBahan();
      expect(krupukReads, 2);
      expect(penjualanReads, 1);
      expect(bahanReads, 1);

      // Hapus penjualan_kerupuk hanya mereset cache penjualan
      await api.deleteRecord(sheetName: 'penjualan_kerupuk', id: 'PNJ-1');
      await api.fetchKrupuk();
      await api.fetchPenjualan();
      await api.fetchBahan();
      expect(krupukReads, 2);
      expect(penjualanReads, 2);
      expect(bahanReads, 1);

      // Hapus belanja_bahan_baku hanya mereset cache bahan
      await api.deleteRecord(sheetName: 'belanja_bahan_baku', id: 'BHN-1');
      await api.fetchKrupuk();
      await api.fetchPenjualan();
      await api.fetchBahan();
      expect(krupukReads, 2);
      expect(penjualanReads, 2);
      expect(bahanReads, 2);

      // Hapus sheet lain mereset semua cache
      await api.deleteRecord(sheetName: 'other_sheet', id: 'X-1');
      await api.fetchKrupuk();
      await api.fetchPenjualan();
      await api.fetchBahan();
      expect(krupukReads, 3);
      expect(penjualanReads, 3);
      expect(bahanReads, 3);
    });
  });
}
