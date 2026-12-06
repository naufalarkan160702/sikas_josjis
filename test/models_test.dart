import 'package:flutter_test/flutter_test.dart';
import 'package:sikas_josjis/models/bahan_model.dart';
import 'package:sikas_josjis/models/krupuk_model.dart';
import 'package:sikas_josjis/models/penjualan_model.dart';

void main() {
  group('Model Krupuk', () {
    test('Partisi Valid: fromJson, toJson, dan copyWith bekerja akurat', () {
      final json = {
        'id_krupuk': 'KRP-001',
        'nama_krupuk': 'Kerupuk Bawang',
        'harga': 15000,
        'deskripsi': 'Gurih dan renyah',
      };

      final krupuk = Krupuk.fromJson(json);
      expect(krupuk.idKrupuk, 'KRP-001');
      expect(krupuk.namaKrupuk, 'Kerupuk Bawang');
      expect(krupuk.harga, 15000.0);
      expect(krupuk.deskripsi, 'Gurih dan renyah');
      expect(krupuk.toJson(), {
        'id_krupuk': 'KRP-001',
        'nama_krupuk': 'Kerupuk Bawang',
        'harga': 15000.0,
        'deskripsi': 'Gurih dan renyah',
      });

      final updated = krupuk.copyWith(harga: 18000);
      expect(updated.idKrupuk, 'KRP-001');
      expect(updated.harga, 18000.0);

      final renamed = krupuk.copyWith(namaKrupuk: 'Kerupuk Bawang Spesial');
      expect(renamed.namaKrupuk, 'Kerupuk Bawang Spesial');
      expect(renamed.harga, 15000.0);
    });

    test('Partisi Invalid: JSON kosong atau harga tidak valid memakai nilai default aman', () {
      final empty = Krupuk.fromJson({});
      expect(empty.idKrupuk, '');
      expect(empty.namaKrupuk, '');
      expect(empty.harga, 0.0);
      expect(empty.deskripsi, '');

      final badPrice = Krupuk.fromJson({'harga': 'bukan_angka'});
      expect(badPrice.harga, 0.0);
    });
  });

  group('Model Penjualan', () {
    test('Partisi Valid: fromJson dan toJson bekerja akurat', () {
      final json = {
        'id_penjualan': 'PNJ-001',
        'id_data_krupuk': 'KRP-001',
        'jumlah_dijual': '10',
        'total_penjualan': '150000',
        'tanggal_penjualan': '2026-11-24T01:00:00.000Z',
      };

      final penjualan = Penjualan.fromJson(json);
      expect(penjualan.idPenjualan, 'PNJ-001');
      expect(penjualan.idDataKrupuk, 'KRP-001');
      expect(penjualan.jumlahDijual, 10);
      expect(penjualan.totalPenjualan, 150000.0);
      expect(penjualan.tanggalPenjualan, '2026-11-24T01:00:00.000Z');
      expect(penjualan.toJson()['jumlah_dijual'], 10);
    });

    test('Partisi Invalid: JSON kosong atau angka rusak tidak menyebabkan crash', () {
      final empty = Penjualan.fromJson({
        'jumlah_dijual': 'abc',
        'total_penjualan': null,
      });
      expect(empty.idPenjualan, '');
      expect(empty.jumlahDijual, 0);
      expect(empty.totalPenjualan, 0.0);
    });
  });

  group('Model BahanBaku', () {
    test('Partisi Valid: fromJson dan toJson bekerja akurat', () {
      final json = {
        'id_bahan': 'BHN-001',
        'nama_bahan': 'Tepung Tapioka',
        'kuantitas': '2 karung',
        'total_biaya': 45000,
        'tanggal_pembelian': '2026-11-24T01:28:53.000Z',
      };

      final bahan = BahanBaku.fromJson(json);
      expect(bahan.idBahan, 'BHN-001');
      expect(bahan.namaBahan, 'Tepung Tapioka');
      expect(bahan.kuantitas, '2 karung');
      expect(bahan.totalBiaya, 45000.0);
      expect(bahan.toJson()['nama_bahan'], 'Tepung Tapioka');
    });

    test('Partisi Invalid: JSON kosong atau biaya rusak memakai nilai default aman', () {
      final empty = BahanBaku.fromJson({'total_biaya': 'invalid'});
      expect(empty.idBahan, '');
      expect(empty.namaBahan, '');
      expect(empty.kuantitas, '');
      expect(empty.totalBiaya, 0.0);
      expect(empty.tanggalPembelian, '');
    });
  });
}
