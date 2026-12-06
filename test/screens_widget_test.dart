import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sikas_josjis/config/app_config.dart';
import 'package:sikas_josjis/screens/bahan/bahan_list_screen.dart';
import 'package:sikas_josjis/screens/home_dashboard_screen.dart';
import 'package:sikas_josjis/screens/krupuk/krupuk_list_screen.dart';
import 'package:sikas_josjis/screens/penjualan/penjualan_list_screen.dart';
import 'package:sikas_josjis/screens/settings_screen.dart';
import 'package:sikas_josjis/services/api_service.dart';

void main() {
  const testUrl = 'https://script.google.com/macros/s/WIDGET_TEST/exec';

  MockClient createFullMockClient({
    List<Map<String, dynamic>>? krupukData,
    List<Map<String, dynamic>>? penjualanData,
    List<Map<String, dynamic>>? bahanData,
    bool failAll = false,
    List<String>? recordedPostActions,
  }) {
    final krupuk = krupukData ??
        [
          {
            'id_krupuk': 'KRP-1',
            'nama_krupuk': 'Kerupuk Bawang',
            'harga': 15000,
            'deskripsi': 'Gurih renyah',
          },
          {
            'id_krupuk': 'KRP-2',
            'nama_krupuk': 'Kerupuk Udang',
            'harga': 20000,
            'deskripsi': 'Udang asli',
          },
        ];
    final penjualan = penjualanData ??
        [
          {
            'id_penjualan': 'PNJ-1',
            'id_data_krupuk': 'KRP-1',
            'jumlah_dijual': 10,
            'total_penjualan': 150000,
            'tanggal_penjualan': DateTime.now().toIso8601String(),
          },
        ];
    final bahan = bahanData ??
        [
          {
            'id_bahan': 'BHN-1',
            'nama_bahan': 'Tepung Tapioka / Aci',
            'kuantitas': '2 karung',
            'total_biaya': 45000,
            'tanggal_pembelian': DateTime.now().toIso8601String(),
          },
        ];

    return MockClient((request) async {
      if (failAll) {
        return http.Response('Server Error', 500);
      }
      if (request.method == 'GET') {
        final action = request.url.queryParameters['action'];
        if (action == 'read_krupuk') return http.Response(jsonEncode(krupuk), 200);
        if (action == 'read_penjualan') return http.Response(jsonEncode(penjualan), 200);
        if (action == 'read_bahan') return http.Response(jsonEncode(bahan), 200);
      }
      if (request.method == 'POST') {
        final action = request.bodyFields['action'] ?? '';
        recordedPostActions?.add(action);
        return http.Response('Operasi $action berhasil', 200);
      }
      return http.Response('Not Found', 404);
    });
  }

  setUp(() {
    AppConfig.webAppUrl = testUrl;
  });

  group('Widget Test - SettingsScreen', () {
    testWidgets('validasi URL kosong, simpan URL, dan Uji Koneksi sukses & gagal',
        (tester) async {
      ApiService().setClientForTesting(createFullMockClient());

      await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
      await tester.pumpAndSettle();

      // Clear URL dan klik Uji Koneksi
      await tester.tap(find.byIcon(Icons.clear));
      await tester.pump();
      await tester.tap(find.text('Uji Koneksi'));
      await tester.pumpAndSettle();
      expect(find.text('Harap isi URL terlebih dahulu.'), findsOneWidget);

      // Isi URL kembali, Simpan, lalu Uji Koneksi sukses
      await tester.enterText(find.byType(TextField), testUrl);
      await tester.tap(find.text('Simpan URL'));
      await tester.pump();
      expect(find.text('URL Web App Google Apps Script berhasil disimpan!'), findsOneWidget);

      await tester.tap(find.text('Uji Koneksi'));
      await tester.pumpAndSettle();
      expect(
        find.text('Koneksi Berhasil! Ditemukan 2 varian kerupuk dari spreadsheet.'),
        findsOneWidget,
      );

      // Uji Koneksi gagal saat server error 500
      ApiService().setClientForTesting(createFullMockClient(failAll: true));
      await tester.tap(find.text('Uji Koneksi'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Koneksi Gagal:'), findsOneWidget);
    });
  });

  group('Widget Test - KrupukListScreen & KrupukFormDialog', () {
    testWidgets('menampilkan katalog, pencarian, tambah, edit, hapus, dan error state',
        (tester) async {
      final postActions = <String>[];
      ApiService().setClientForTesting(
        createFullMockClient(recordedPostActions: postActions),
      );

      await tester.pumpWidget(const MaterialApp(home: KrupukListScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Kerupuk Bawang'), findsOneWidget);
      expect(find.text('Kerupuk Udang'), findsOneWidget);

      // Uji pencarian
      await tester.enterText(find.byType(TextField).first, 'Udang');
      await tester.pump();
      expect(find.text('Kerupuk Bawang'), findsNothing);
      expect(find.text('Kerupuk Udang'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.clear));
      await tester.pump();
      expect(find.text('Kerupuk Bawang'), findsOneWidget);

      // Tambah Varian Baru -> validasi kosong dulu
      await tester.tap(find.text('Tambah Kerupuk'));
      await tester.pumpAndSettle();
      expect(find.text('Tambah Varian Baru'), findsOneWidget);

      await tester.tap(find.text('Simpan'));
      await tester.pump();
      expect(find.text('Nama kerupuk wajib diisi'), findsOneWidget);
      expect(find.text('Harga wajib diisi'), findsOneWidget);

      // Isi form tambah valid dan Simpan
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Kerupuk'),
        'Kerupuk Ikan',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Harga Jual Satuan (Rp)'),
        '18000',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Deskripsi / Kemasan'),
        'Kemasan 200gr',
      );
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(postActions, contains('insert_krupuk'));

      // Edit Varian
      await tester.tap(find.byIcon(Icons.edit).first);
      await tester.pumpAndSettle();
      expect(find.text('Edit Varian Kerupuk'), findsOneWidget);
      await tester.tap(find.text('Perbarui'));
      await tester.pumpAndSettle();
      expect(postActions, contains('update_krupuk'));

      // Hapus Varian
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      expect(find.text('Hapus Varian Kerupuk?'), findsOneWidget);
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(postActions, contains('delete'));

      // Error state
      ApiService().setClientForTesting(createFullMockClient(failAll: true));
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pumpAndSettle();
      expect(find.text('Coba Lagi'), findsOneWidget);
    });
  });

  group('Widget Test - PenjualanListScreen & AddPenjualanScreen', () {
    testWidgets('riwayat penjualan, filter periode, kalkulator otomatis, simpan & hapus',
        (tester) async {
      final postActions = <String>[];
      ApiService().setClientForTesting(
        createFullMockClient(recordedPostActions: postActions),
      );

      await tester.pumpWidget(const MaterialApp(home: PenjualanListScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Kerupuk Bawang'), findsOneWidget);
      expect(find.text('Kuantitas: 10 pcs'), findsOneWidget);
      expect(find.text('Rp 150.000'), findsOneWidget);

      // Uji filter chip
      await tester.tap(find.text('Hari Ini'));
      await tester.pump();
      expect(find.text('1 transaksi ditampilkan'), findsOneWidget);

      await tester.tap(find.text('Bulan Ini'));
      await tester.pump();
      expect(find.text('1 transaksi ditampilkan'), findsOneWidget);

      // Buka AddPenjualanScreen
      await tester.tap(find.text('Catat Penjualan'));
      await tester.pumpAndSettle();
      expect(find.text('Catat Penjualan Kerupuk'), findsOneWidget);

      // Validasi kosong
      await tester.ensureVisible(find.text('Simpan Transaksi Penjualan'));
      await tester.tap(find.text('Simpan Transaksi Penjualan'));
      await tester.pump();
      expect(find.text('Harap masukkan jumlah'), findsOneWidget);

      // Isi jumlah -> kalkulator otomatis menghitung 10 x 15.000 = Rp 150.000
      await tester.enterText(find.byType(TextFormField).last, '10');
      await tester.pump();
      expect(find.text('Rp 150.000'), findsOneWidget);

      await tester.ensureVisible(find.text('Simpan Transaksi Penjualan'));
      await tester.tap(find.text('Simpan Transaksi Penjualan'));
      await tester.pumpAndSettle();
      expect(postActions, contains('insert_penjualan'));

      // Hapus nota
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(postActions, contains('delete'));
    });
  });

  group('Widget Test - BahanListScreen & AddBahanScreen', () {
    testWidgets('riwayat belanja bahan, quick chip, validasi, simpan & hapus',
        (tester) async {
      final postActions = <String>[];
      ApiService().setClientForTesting(
        createFullMockClient(recordedPostActions: postActions),
      );

      await tester.pumpWidget(const MaterialApp(home: BahanListScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Tepung Tapioka / Aci'), findsOneWidget);
      expect(find.text('Rp 45.000'), findsOneWidget);

      // Buka AddBahanScreen
      await tester.tap(find.text('Catat Belanja'));
      await tester.pumpAndSettle();
      expect(find.text('Catat Belanja Bahan Baku'), findsOneWidget);

      // Validasi kosong
      await tester.ensureVisible(find.text('Simpan Belanja Bahan'));
      await tester.tap(find.text('Simpan Belanja Bahan'));
      await tester.pump();
      expect(find.text('Nama bahan wajib diisi'), findsOneWidget);
      expect(find.text('Kuantitas bahan wajib diisi'), findsOneWidget);
      expect(find.text('Nominal pengeluaran wajib diisi'), findsOneWidget);

      // Klik quick chip & isi kuantitas + biaya
      await tester.ensureVisible(find.text('Minyak Goreng'));
      await tester.tap(find.text('Minyak Goreng'));
      await tester.pump();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(1), '5 liter');
      await tester.enterText(fields.at(2), '80000');
      await tester.pump();
      expect(find.text('Terbilang: Rp 80.000'), findsOneWidget);

      await tester.ensureVisible(find.text('Simpan Belanja Bahan'));
      await tester.tap(find.text('Simpan Belanja Bahan'));
      await tester.pumpAndSettle();
      expect(postActions, contains('insert_bahan'));

      // Hapus belanja
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(postActions, contains('delete'));
    });
  });

  group('Widget Test - HomeDashboardScreen & Navigasi Tab', () {
    testWidgets('menampilkan ringkasan kas dan navigasi antar 4 tab berjalan lancar',
        (tester) async {
      ApiService().setClientForTesting(createFullMockClient());

      await tester.pumpWidget(const MaterialApp(home: HomeDashboardScreen()));
      await tester.pumpAndSettle();

      // Verifikasi saldo kas: pemasukan 150.000 - pengeluaran 45.000 = Rp 105.000
      expect(find.text('SIKAS Mobile'), findsOneWidget);
      expect(find.text('Rp 105.000'), findsOneWidget);
      expect(find.text('Rp 150.000'), findsAtLeastNWidgets(1));
      expect(find.text('Rp 45.000'), findsAtLeastNWidgets(1));

      // Navigasi ke tab Penjualan, Belanja, Katalog, lalu kembali ke Beranda
      await tester.tap(find.text('Penjualan').last);
      await tester.pumpAndSettle();
      expect(find.text('Riwayat Penjualan (Kas Masuk)'), findsOneWidget);

      await tester.tap(find.text('Belanja').last);
      await tester.pumpAndSettle();
      expect(find.text('Belanja Bahan Baku (Kas Keluar)'), findsOneWidget);

      await tester.tap(find.text('Katalog').last);
      await tester.pumpAndSettle();
      expect(find.text('Katalog Varian Kerupuk'), findsOneWidget);

      await tester.tap(find.text('Beranda').last);
      await tester.pumpAndSettle();
      expect(find.text('Aksi Cepat Input Nota'), findsOneWidget);
    });
  });
}
