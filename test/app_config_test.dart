import 'package:flutter_test/flutter_test.dart';
import 'package:sikas_josjis/config/app_config.dart';

void main() {
  group('AppConfig.formatRupiah', () {
    test('Partisi Valid: memformat angka ribuan dan jutaan dengan titik', () {
      expect(AppConfig.formatRupiah(500), 'Rp 500');
      expect(AppConfig.formatRupiah(25000), 'Rp 25.000');
      expect(AppConfig.formatRupiah(1250000), 'Rp 1.250.000');
    });

    test('Partisi Batas/Invalid: menangani null, nol, dan negatif', () {
      expect(AppConfig.formatRupiah(null), 'Rp 0');
      expect(AppConfig.formatRupiah(0), 'Rp 0');
      expect(AppConfig.formatRupiah(-15000), '- Rp 15.000');
    });
  });

  group('AppConfig.formatNumber', () {
    test('Partisi Valid: memformat angka biasa dengan pemisah ribuan', () {
      expect(AppConfig.formatNumber(12), '12');
      expect(AppConfig.formatNumber(1500), '1.500');
    });

    test('Partisi Batas/Invalid: menangani null dan nol', () {
      expect(AppConfig.formatNumber(null), '0');
      expect(AppConfig.formatNumber(0), '0');
    });
  });

  group('AppConfig.formatDate', () {
    test('Partisi Valid: memformat tanggal ISO 8601', () {
      final result = AppConfig.formatDate('2026-11-24T01:05:00');
      expect(result, '24 Nov 2026, 01:05 WIB');
    });

    test('Partisi Valid: memformat tanggal yyyy-MM-dd HH:mm:ss', () {
      final result = AppConfig.formatDate('2026-05-09 14:30:15');
      expect(result, '9 Mei 2026, 14:30 WIB');
    });

    test('Partisi Invalid: menangani null, kosong, dan format tidak dikenal', () {
      expect(AppConfig.formatDate(null), '-');
      expect(AppConfig.formatDate('   '), '-');
      expect(AppConfig.formatDate('24/11/2026'), '24/11/2026');
      expect(AppConfig.formatDate('invalid-date 10:00'), 'invalid-date 10:00');
      expect(AppConfig.formatDate('2026-99-99T99:99:99'), '2026-99-99T99:99:99');
    });
  });
}
