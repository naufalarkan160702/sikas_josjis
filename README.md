# SIKAS Mobile (`sikas_josjis`) — Repository Aplikasi, Penelitian & Referensi

Repositori ini berisi proyek aplikasi pencatatan kas & stok UMKM Kerupuk berbasis Flutter (**SIKAS Mobile**) beserta dokumentasi artikel ilmiah dan daftar pustaka rujukannya dalam satu struktur terorganisir.

---

## Struktur Direktori

```text
sikas_josjis/
├── aplikasi/       # Source code aplikasi Flutter (lib/, test/, coverage/, pubspec.yaml, dll.)
├── penelitian/     # Artikel ilmiah (.pdf & .md) dan salinan laporan visual Code Coverage
└── referensi/      # Daftar pustaka lengkap (DAFTAR_REFERENSI.md & referensi.bib)
```

### 1. [`aplikasi/`](aplikasi/)
Berisi proyek penuh Flutter **SIKAS Mobile** yang terintegrasi dengan Google Sheets melalui Google Apps Script Web App API, lengkap dengan rangkaian *unit test*, *HTTP mocking*, dan *widget test*:
* `aplikasi/lib/` — Kode sumber aplikasi (`ApiService`, `AppConfig`, `Models`, dan 8 layar antarmuka).
* `aplikasi/test/` — 31 kasus uji otomatis (`api_service_test.dart`, `app_config_test.dart`, `models_test.dart`, `screens_widget_test.dart`, `widget_test.dart`).
* `aplikasi/coverage/` — Laporan hasil `flutter test --coverage` (`lcov.info` & `html/index.html`).

**Cara menjalankan pengujian:**
```bash
cd aplikasi
flutter pub get
flutter test --coverage
```

### 2. [`penelitian/`](penelitian/)
Berisi naskah artikel penelitian berjudul *"Evaluasi Kinerja Serverless Backend Berbasis Google Apps Script dan Google Sheets pada Aplikasi Pencatatan Keuangan UMKM"*:
* `penelitian/Artikel_Penelitian_SIKAS_Mobile.pdf` — Naskah artikel ilmiah siap cetak.
* `penelitian/Artikel_Penelitian_SIKAS_Mobile.md` — Versi Markdown artikel.
* `penelitian/hasil_coverage/` — Salinan laporan visual HTML (`index.html`) dan data `lcov.info` (verifikasi lapisan klien: *Pass Rate* 100% dari 31 kasus uji, *Line Coverage* 100,00% modul inti / 90,00% total proyek).

### 3. [`referensi/`](referensi/)
Berisi daftar lengkap rujukan ilmiah (IEEE, ACM, jurnal nasional, dan dokumentasi resmi Flutter/Dart) yang disitasi di dalam artikel:
* `referensi/DAFTAR_REFERENSI.md` — Ringkasan literatur, DOI/tautan, serta relevansinya terhadap penelitian.
* `referensi/referensi.bib` — Berkas BibTeX untuk impor ke Zotero, Mendeley, atau LaTeX.
