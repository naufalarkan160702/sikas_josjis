# Analisis *Code Coverage* dan Keandalan Integrasi Google Apps Script Menggunakan *Unit Testing* dan *HTTP Mocking*

**Penulis:** `[Nama Penulis 1]`¹, `[Nama Penulis 2 / Pembimbing]`²  
**Afiliasi:** Program Studi `[Nama Program Studi]`, `[Nama Universitas / Institusi]`  
**Email:** `[email.penulis@institusi.ac.id]`  

---

## Abstrak
Aplikasi pencatatan kas dan stok UMKM berbasis Flutter (**SIKAS Mobile**) memanfaatkan Google Sheets melalui layanan Google Apps Script sebagai *serverless backend*. Karakteristik layanan Google Apps Script—seperti *cold start*, latensi tinggi saat pemanggilan beruntun, serta mekanisme *HTTP 302 redirect*—menjadikan pengujian keandalan aplikasi secara manual sulit dilakukan secara konsisten, terutama untuk skenario gangguan server. Penelitian ini bertujuan mengukur keandalan integrasi API dan tingkat *code coverage* aplikasi SIKAS Mobile melalui pendekatan *White-Box Testing* yang menggabungkan *Unit Testing*, *Widget Testing* (`flutter_test`), dan *HTTP Mocking* (`MockClient`). Perancangan skenario uji disusun menggunakan teknik *Equivalence Partitioning* untuk mencakup kondisi valid, batas, dan gangguan jaringan pada lima modul inti (`ApiService`, `AppConfig`, `Krupuk`, `Penjualan`, dan `BahanBaku`) serta delapan layar antarmuka aplikasi. Hasil eksekusi menunjukkan tingkat keberhasilan (*Pass Rate*) sebesar **100%** (31 dari 31 kasus uji lulus), dengan capaian *Line Coverage* sebesar **100,00%** (225 dari 225 baris) pada seluruh modul target inti dan meningkat dari **42,11%** menjadi **90,00%** (1.161 dari 1.290 baris) secara keseluruhan proyek setelah penambahan *widget test*. Pengujian otomatis ini juga mengungkap dua cacat logika nyata pada kode produksi, yaitu blok *redirect 302* yang tidak terjangkau (*unreachable code*) pada metode `POST` dan invalidasi *cache* yang tidak selektif, serta perilaku *date overflow* pada fungsi pemformatan tanggal.

**Kata Kunci:** *Flutter, Unit Testing, HTTP Mocking, Code Coverage, Google Apps Script.*

---

## 1. Pendahuluan

### 1.1 Latar Belakang
Transformasi digital pada Usaha Mikro, Kecil, dan Menengah (UMKM)—khususnya pada sektor produksi dan perdagangan makanan ringan seperti kerupuk—memerlukan sistem pencatatan keuangan yang praktis, transparan, dan berbiaya operasional minimal. Pembukuan manual rentan terhadap kesalahan perhitungan, kehilangan nota, serta keterlambatan rekapitulasi arus kas harian. Untuk menjawab kebutuhan tersebut, dikembangkan aplikasi mobile lintas platform **SIKAS Mobile** (`sikas_josjis`) menggunakan kerangka kerja **Flutter** yang terintegrasi dengan **Google Sheets** melalui **Google Apps Script Web App** sebagai *serverless backend*. Melalui arsitektur ini, pemilik usaha dapat mencatat varian kerupuk, transaksi penjualan (kas masuk), dan pembelian bahan baku (kas keluar) dari perangkat mobile, sementara seluruh data tersimpan secara otomatis di Google Spreadsheet yang mudah diaudit.

Walaupun pemanfaatan Google Apps Script menawarkan kemudahan implementasi tanpa biaya sewa peladen (*server*), integrasi antarmuka HTTP dengan layanan tersebut memiliki sejumlah tantangan teknis dari sisi keandalan (*reliability*). Pertama, Google Apps Script berjalan pada lingkungan *serverless* yang mengalami fase *cold start* apabila tidak diakses selama beberapa waktu, sehingga waktu respons dapat melampaui batas tunggu standar klien dan memicu `TimeoutException`. Pada pengujian langsung terhadap *endpoint* produksi aplikasi ini, pemanggilan tiga aksi pembacaan secara bersamaan bahkan membutuhkan waktu puluhan detik hingga lebih dari satu menit akibat antrean eksekusi serial. Kedua, permintaan `POST` pada Google Apps Script tidak mengembalikan badan respons secara langsung, melainkan menghasilkan kode status *HTTP 302 redirect* menuju domain `script.googleusercontent.com`. Ketiga, respons galat dari Apps Script sering kali dikirim dalam bentuk teks biasa (seperti `"Action GET tidak ditemukan"`) atau halaman HTML alih-alih format JSON standar.

Menguji seluruh kondisi gangguan tersebut secara manual di perangkat pengguna sangat sulit direproduksi secara konsisten, memakan waktu lama, dan berisiko mencemari data transaksi asli di Google Sheets. Oleh sebab itu, dibutuhkan kerangka pengujian otomatis di tingkat kode yang mampu mensimulasikan berbagai skenario respons server secara terisolasi, cepat, dan deterministik.

### 1.2 Celah dan Kebaruan Penelitian
Berbagai penelitian sebelumnya telah membahas pengembangan aplikasi mobile Flutter dengan pengujian fungsional maupun implementasi Google Apps Script untuk pembukuan UMKM [1], [2]. Namun, sebagian besar kajian pengembangan aplikasi UMKM masih berfokus pada pengujian fungsional antarmuka (*black-box*) pada kondisi jaringan normal, dan belum banyak yang mengevaluasi secara kuantitatif keandalan lapisan integrasi *client–serverless* Google Apps Script menggunakan kombinasi *HTTP Mocking* dan pengukuran *Code Coverage*.

Kebaruan penelitian ini terletak pada:
1. Penerapan injeksi dependensi `http.Client` (`MockClient`) pada aplikasi Flutter–Google Apps Script untuk menguji skenario gangguan spesifik Apps Script (redirect `302` pada `POST`, `TimeoutException`, respons non-JSON, serta mekanisme *in-memory cache* 3 menit).
2. Integrasi terpadu antara *Unit Testing* lapisan layanan/model dan *Widget Testing* seluruh layar antarmuka guna melihat dampak kuantitatifnya terhadap kenaikan *Line Coverage* keseluruhan proyek.
3. Identifikasi empiris terhadap cacat logika tersembunyi (*unreachable code* dan kesalahan invalidasi *cache*) yang terungkap selama perancangan kasus uji.

### 1.3 Rumusan Masalah
1. Bagaimana merancang dan mengimplementasikan kerangka pengujian otomatis berbasis *Unit Testing*, *Widget Testing*, dan *HTTP Mocking* dengan teknik *Equivalence Partitioning* pada integrasi Google Apps Script aplikasi SIKAS Mobile?
2. Berapa tingkat keberhasilan kasus uji (*Pass Rate*) dan cakupan baris kode (*Line Coverage*) yang dicapai pada modul target inti maupun keseluruhan proyek aplikasi?
3. Cacat logika (*defect*) serta perilaku batas (*edge-case*) apa saja yang berhasil diidentifikasi selama proses pengujian otomatis tersebut?

### 1.4 Tujuan Penelitian
Penelitian ini bertujuan: (1) membangun rangkaian skenario uji otomatis yang terisolasi dari ketergantungan jaringan menggunakan `flutter_test` dan `MockClient`; (2) mengukur secara kuantitatif tingkat keandalan integrasi API dan *Line Coverage* aplikasi SIKAS Mobile; serta (3) mendokumentasikan temuan cacat logika dan perbaikan kode yang dihasilkan dari proses pengujian.

---

## 2. Tinjauan Pustaka

### 2.1 Google Apps Script sebagai *Serverless Backend* UMKM
Google Sheets dan Google Apps Script semakin banyak dimanfaatkan sebagai tulang punggung basis data ringan pada sistem informasi skala kecil dan menengah. Constantine dkk. [1] mengembangkan sistem keuangan berbasis Google Apps Script untuk sektor usaha guna mengotomatisasi pencatatan transaksi dan penyusunan laporan keuangan secara *real-time* tanpa investasi peladen khusus. Pola integrasi ini umumnya mengekspos fungsi `doGet(e)` dan `doPost(e)` sebagai *web app endpoint* berbasis HTTP yang menerima parameter *action* dan mengembalikan data dalam format JSON. Kendati demikian, keterbatasan kuota eksekusi konkuren dan mekanisme pengalihan (*redirect*) pada Google Apps Script menuntut lapisan klien memiliki penanganan galat dan manajemen *timeout* yang tangguh.

### 2.2 Pengujian Aplikasi Flutter (*Unit* dan *Widget Testing*)
Flutter menyediakan paket bawaan `flutter_test` yang mendukung piramida pengujian mulai dari *unit test* untuk menguji logika fungsi/kelas secara terisolasi hingga *widget test* untuk memverifikasi rendering komponen UI dan interaksi pengguna tanpa perlu menjalankan emulator penuh [7]. Ayyubi dan Rismayana [2] menunjukkan bahwa penerapan Flutter dalam pengembangan aplikasi mobile yang disertai tahapan *unit testing* dan *integration testing* mampu memastikan kesesuaian fungsionalitas sistem sebelum dirilis. Pemisahan antara lapisan layanan (*service*), model data, dan tampilan (*screens*) menjadi syarat utama agar pengujian otomatis dapat berjalan cepat dan mudah dipelihara.

### 2.3 *White-Box Testing*, *Code Coverage*, dan Kriteria Pengujian API
*White-box testing* berfokus pada pemeriksaan struktur internal kode sumber untuk memastikan setiap jalur logika, percabangan (`if/else`), dan blok penanganan pengecualian (`try/catch`) telah dieksekusi oleh kasus uji. Salah satu metrik objektif yang umum digunakan adalah *Line Coverage*, yakni rasio jumlah baris kode yang tereksekusi terhadap total baris yang dapat dieksekusi.

Meskipun demikian, Arcuri [3] menjelaskan bahwa pengujian otomatis pada layanan web berbasis HTTP memiliki tantangan tersendiri karena melibatkan alur permintaan-respons, serialisasi data, dan status transaksi, di mana pengujian terstruktur berbasis *white-box* efektif mengungkap cacat nyata pada layanan API. Sejalan dengan itu, Martin-Lopez dkk. [5] menegaskan bahwa metrik cakupan kode struktural saja belum cukup untuk menjamin keandalan integrasi REST API apabila kasus uji tidak mencakup variasi kode status HTTP, kombinasi parameter, serta respons gagal. Oleh karena itu, dalam penelitian ini pengukuran *Line Coverage* dipadukan dengan teknik *Equivalence Partitioning* [6] untuk menjamin keberagaman skenario masukan valid maupun tidak valid.

### 2.4 *HTTP Mocking* (*Test Double*) dalam Pengujian Unit
Dalam pengujian perangkat lunak, *mocking* adalah teknik mengganti dependensi eksternal yang lambat atau tidak stabil—seperti basis data atau server jaringan—dengan objek tiruan (*test double*) yang perilakunya dapat dikendalikan sepenuhnya di dalam kode uji. Studi empiris oleh Spadini dkk. [4] pada proyek-proyek perangkat lunak menemukan bahwa penggunaan *mock* paling sering ditujukan untuk mengisolasi ketergantungan jaringan dan layanan eksternal agar pengujian unit berjalan cepat, konsisten, dan bebas dari kegagalan acak (*flaky tests*). Pada ekosistem Dart dan Flutter, pustaka resmi `package:http/testing.dart` menyediakan kelas `MockClient` [8] yang memungkinkan peneliti mensimulasikan respons HTTP `200`, `302`, `500`, JSON rusak, maupun jeda waktu (*timeout*) secara instan.

### 2.5 Perbandingan dengan Penelitian Terdahulu
| Peneliti & Tahun | Fokus Kajian | Teknologi / Objek | Metode Uji & Metrik | Celah yang Dilengkapi Penelitian Ini |
| :--- | :--- | :--- | :--- | :--- |
| Constantine dkk. (2025) [1] | Sistem keuangan & laporan *real-time* UMKM | Google Apps Script & Google Sheets | Implementasi & uji fungsional | Belum menyertakan pengujian unit otomatis klien mobile & *code coverage* |
| Ayyubi & Rismayana (2024) [2] | Pengembangan aplikasi mobile layanan wisata | Flutter *Framework* | *Unit* & *integration testing* fungsional | Belum berfokus pada *HTTP mocking* skenario gangguan jaringan & LCOV |
| Spadini dkk. (2017) [4] | Studi empiris praktik penggunaan *mocking* | Proyek perangkat lunak (Java/OSS) | Analisis empiris praktik *test double* | Diterapkan secara spesifik pada arsitektur klien Flutter–Apps Script |
| Martin-Lopez dkk. (2019) [5] | Kriteria cakupan pengujian RESTful Web API | Layanan Web RESTful | *Test Coverage Levels* (variasi status & payload) | Diadaptasi pada sisi klien mobile untuk respons sukses, *redirect 302*, & error |
| Tyanafisya dkk. (2025) [6] | Pengujian aplikasi web berbasis partisi | Aplikasi Web | *Black-Box Equivalence Partitioning* | Dikombinasikan dengan *white-box unit/widget testing* & *Line Coverage* |

---

## 3. Metode Penelitian

### 3.1 Desain dan Lingkungan Penelitian
Penelitian ini menerapkan desain **eksperimental kuantitatif** dengan pendekatan ***White-Box Testing*** (*Unit* dan *Widget Testing*) serta ***HTTP Mocking***, yang disusun secara sistematis menggunakan teknik ***Equivalence Partitioning***. Seluruh eksperimen pengujian dijalankan pada lingkungan pengembangan berikut:
* **Bahasa & Kerangka Kerja:** Dart SDK `^3.7.2` dan Flutter Framework (`flutter_test`).
* **Pustaka Pengujian & Jaringan:** `http: ^1.2.2` beserta `package:http/testing.dart` (`MockClient`) dan `flutter_lints: ^5.0.0`.
* **Objek Perangkat Lunak:** Proyek aplikasi **SIKAS Mobile** (`sikas_josjis`) yang terdiri atas 14 berkas kode sumber di direktori [`../aplikasi/lib/`](../aplikasi/lib/).

### 3.2 Subjek dan Ruang Lingkup Pengujian
1. **Modul Target Inti (Lapisan Layanan, Utilitas, dan Model — 5 Berkas):**
   * [`../aplikasi/lib/services/api_service.dart`](../aplikasi/lib/services/api_service.dart): Kelas `ApiService` (`GET`/`POST`, penanganan *redirect* `301`/`302`/`303`, *timeout* 50 detik & 35 detik, serta *in-memory cache* 3 menit).
   * [`../aplikasi/lib/config/app_config.dart`](../aplikasi/lib/config/app_config.dart): Utilitas format `formatRupiah`, `formatNumber`, dan `formatDate`.
   * [`../aplikasi/lib/models/krupuk_model.dart`](../aplikasi/lib/models/krupuk_model.dart), [`../aplikasi/lib/models/penjualan_model.dart`](../aplikasi/lib/models/penjualan_model.dart), dan [`../aplikasi/lib/models/bahan_model.dart`](../aplikasi/lib/models/bahan_model.dart).
2. **Lapisan Antarmuka Pengguna (8 Layar & 1 Titik Masuk — 9 Berkas):**
   * `HomeDashboardScreen`, `SettingsScreen`, `KrupukListScreen`, `KrupukFormDialog`, `PenjualanListScreen`, `AddPenjualanScreen`, `BahanListScreen`, `AddBahanScreen`, dan `main.dart`.

### 3.3 Penyiapan *Testability* (*Dependency Injection*)
Pada implementasi awal, `ApiService` memanggil fungsi statis `http.get` dan `http.post` secara langsung sehingga tidak memungkinkan penyuntikan server tiruan saat pengujian. Dilakukan refaktorisasi ringan tanpa mengubah kontrak pemanggilan pada layar UI:
* Menambahkan bidang `http.Client _client` serta konstruktor `ApiService.withClient(http.Client client, {Duration requestTimeout, Duration redirectTimeout})`.
* Menambahkan metode `setClientForTesting(http.Client client)` pada *singleton* `ApiService()` agar pengujian *widget* antarmuka dapat menyuntikkan `MockClient` sekaligus mereset *cache* sebelum setiap skenario dijalankan.

### 3.4 Teknik Pengumpulan Data & Rancangan *Equivalence Partitioning*
| No | Kelompok Modul | Partisi Valid (Normal) | Partisi Invalid / Batas (Gangguan) | Jumlah Kasus Uji |
| :-: | :--- | :--- | :--- | :-: |
| 1 | `ApiService` (URL & Error Umum) | URL valid terisi | `webAppUrl` kosong/spasi (`GET` & `POST`), `TimeoutException`, galat non-`Exception` (`StateError`) | 3 |
| 2 | `ApiService` (Krupuk, Penjualan, Bahan) | Status `200` JSON Array isi/`[]`, `cache hit`, `forceRefresh: true`, `insert*`/`update*` | Status `500`, respons non-List `{}`, teks `"Action GET ..."`, JSON HTML rusak | 6 |
| 3 | `ApiService` (Redirect `302` & Delete) | `POST` `302` mengikuti `location`, `deleteRecord` reset cache selektif per sheet | `302` tanpa header `location`, `location` mengembalikan `500`, `POST` status `500`, sheet lain | 3 |
| 4 | `AppConfig` (Utilitas Format) | Angka ribuan/jutaan, tanggal ISO 8601, format `yyyy-MM-dd HH:mm:ss` | Nilai `null`, `0`, negatif (`-15000`), string kosong, format tanggal invalid (`'abcTdef'`) | 7 |
| 5 | Model (`Krupuk`, `Penjualan`, `BahanBaku`) | JSON lengkap, angka bertipe int/string, `toJson`, `copyWith` parsial | JSON kosong `{}`, field `null`, tipe angka non-numerik (`"bukan_angka"`, `"abc"`) | 6 |
| 6 | Layar Antarmuka (*Widget Test*) | Saldo kas, pencarian, filter periode, kalkulator otomatis, simpan/edit/hapus | Input form wajib kosong (*validator*), *Uji Koneksi* gagal, tampilan galat `Coba Lagi` | 6 *(5 layar + 1 smoke)* |

### 3.5 Prosedur Eksekusi dan Teknik Analisis Data
1. Menjalankan `flutter test --no-pub --coverage` di direktori `aplikasi/` untuk mengeksekusi 31 kasus uji dan merekam cakupan ke `coverage/lcov.info`.
2. Menjalankan `dart analyze lib test` untuk verifikasi statis serta memeriksa *endpoint* live Google Apps Script (`read_krupuk`, `read_bahan`, `read_penjualan`).
3. Menghitung ***Pass Rate*** dan ***Line Coverage***:
   $$\text{Pass Rate} = \frac{\text{Jumlah Kasus Uji Lulus}}{\text{Total Kasus Uji}} \times 100\%, \quad \text{Line Coverage} = \frac{\text{Lines Hit (LH)}}{\text{Lines Found (LF)}} \times 100\%$$

---

## 4. Hasil dan Pembahasan

### 4.1 Temuan Cacat Logika (*Defect Findings*) dan Perbaikan Kode
1. **Blok Penanganan *Redirect 302* yang Tidak Terjangkau (*Unreachable Code*) pada `_post`:** Kondisi awal `if (response.statusCode >= 200 && response.statusCode < 400)` ikut menangkap status `301`, `302`, dan `303`, sehingga blok `else if` yang bertugas mengikuti header `location` tidak pernah dijalankan, serta respons `>= 400` tidak melempar `Exception`. Perbaikan membatasi rentang sukses menjadi `200..299`, mengeksekusi `GET` lanjutan untuk `301`/`302`/`303`, dan melempar `Exception` untuk status `>= 400`.
2. **Invalidasi *Cache* Tidak Selektif pada `invalidateCache`:** Parameter bawaan `true` menyebabkan pemanggilan `invalidateCache(krupuk: true)` ikut menghapus *cache* penjualan dan bahan baku. Parameter diubah menjadi tipe *nullable* agar pembersihan *cache* berjalan selektif.

### 4.2 Hasil Eksekusi Kasus Uji Otomatis
| Kategori Pengujian | Berkas Uji | Jumlah Kasus Uji | Lulus | Gagal | *Pass Rate* |
| :--- | :--- | :---: | :---: | :---: | :---: |
| Integrasi API & *HTTP Mocking* | [`api_service_test.dart`](../aplikasi/test/api_service_test.dart) | 12 | 12 | 0 | 100% |
| Utilitas Format & Konfigurasi | [`app_config_test.dart`](../aplikasi/test/app_config_test.dart) | 7 | 7 | 0 | 100% |
| Parsing & Serialisasi Model | [`models_test.dart`](../aplikasi/test/models_test.dart) | 6 | 6 | 0 | 100% |
| Pengujian Alur Layar UI (*Widget Test*) | [`screens_widget_test.dart`](../aplikasi/test/screens_widget_test.dart) | 5 | 5 | 0 | 100% |
| *Smoke Test* Aplikasi | [`widget_test.dart`](../aplikasi/test/widget_test.dart) | 1 | 1 | 0 | 100% |
| **Total Keseluruhan** | | **31** | **31** | **0** | **100%** |

> **Observasi Kasus Batas pada `AppConfig.formatDate`:** Masukan `'2026-99-99T99:99:99'` dinormalisasi oleh `DateTime.parse()` di Dart (*date overflow*) menjadi `'11 Jun 2034, 04:40 WIB'`, sedangkan string non-tanggal `'abcTdef'` tertangkap oleh blok `catch`.

### 4.3 Hasil Pengukuran *Code Coverage* (`lcov.info`)
Penambahan *Widget Testing* pada delapan layar antarmuka meningkatkan cakupan proyek total dari **42,11%** menjadi **90,00%** (**1.161 dari 1.290 baris**), sekaligus mempertahankan **100,00%** (**225 dari 225 baris**) pada seluruh modul target inti (lihat visualisasi pada [`hasil_coverage/index.html`](hasil_coverage/index.html)):

| Kategori / Berkas Kode Sumber | Baris Teruji (`LH`) | Total Baris (`LF`) | *Line Coverage* |
| :--- | :---: | :---: | :---: |
| `app_config.dart` | 39 | 39 | **100,00%** |
| `api_service.dart` | 137 | 137 | **100,00%** |
| `bahan_model.dart` | 15 | 15 | **100,00%** |
| `krupuk_model.dart` | 19 | 19 | **100,00%** |
| `penjualan_model.dart` | 15 | 15 | **100,00%** |
| **Subtotal Modul Target Inti (5 Berkas)** | **225** | **225** | **100,00%** |
| `settings_screen.dart` | 84 | 84 | 100,00% |
| `add_bahan_screen.dart` | 76 | 79 | 96,20% |
| `krupuk_form_dialog.dart` | 66 | 70 | 94,29% |
| `krupuk_list_screen.dart` | 128 | 139 | 92,09% |
| `main.dart` | 21 | 24 | 87,50% |
| `penjualan_list_screen.dart` | 145 | 169 | 85,80% |
| `bahan_list_screen.dart` | 104 | 123 | 84,55% |
| `home_dashboard_screen.dart` | 201 | 241 | 83,40% |
| `add_penjualan_screen.dart` | 111 | 136 | 81,62% |
| **Total Keseluruhan Proyek (14 Berkas)** | **1.161** | **1.290** | **90,00%** |

### 4.4 Pembahasan Keterkaitan Hasil dengan Penelitian Terdahulu
Capaian *Pass Rate* 100% dan waktu eksekusi ~7 detik pada 31 kasus uji membuktikan pernyataan Spadini dkk. [4] mengenai manfaat isolasi jaringan melalui *mocking*. Saat diuji langsung ke *endpoint* Google Apps Script dengan `curl`, ketiga aksi baca memang mengembalikan `200` `[]`, tetapi mengalami latensi ~88–188 detik akibat *cold start* dan antrean eksekusi. Pemeriksaan statis `dart analyze lib test` juga menunjukkan **0 error** kompilasi (dengan 2 *warning* field tak terpakai di `home_dashboard_screen.dart` dan 9 *info* penggunaan `withOpacity`).

---

## 5. Kesimpulan dan Saran

### 5.1 Kesimpulan
1. Kerangka *Unit Testing*, *Widget Testing*, dan *HTTP Mocking* (`MockClient`) berbasis *Equivalence Partitioning* berhasil diimplementasikan pada seluruh lapisan SIKAS Mobile melalui injeksi `http.Client`.
2. Seluruh **31 kasus uji lulus 100%** dengan *Line Coverage* **100,00% (225/225 baris)** pada modul target inti dan **90,00% (1.161/1.290 baris)** secara keseluruhan proyek.
3. Simulasi skenario gangguan dan kasus batas mengungkap cacat logika nyata (*unreachable 302 redirect* pada `POST`, invalidasi *cache* tidak selektif, serta *date overflow* pada `DateTime.parse()`).

### 5.2 Saran
1. **Perbaikan Kode Lanjutan:** Menambahkan validasi regex pada `AppConfig.formatDate`, membersihkan field tak terpakai di `home_dashboard_screen.dart`, serta memperbarui `.withOpacity()` ke `.withValues()`.
2. **Otomatisasi *CI/CD*:** Mengintegrasikan `flutter test --coverage` ke GitHub Actions dengan ambang batas minimum cakupan ≥ 90%.
3. **Arah Riset Berikutnya:** Pengujian beban (*load/stress testing*) terhadap Google Apps Script Web App dan pengujian *end-to-end* pada perangkat fisik Android (`integration_test`).

---

## Daftar Pustaka
1. A. H. Constantine dkk., "Pengembangan Sistem Keuangan Menggunakan Google Appscript Studi Kasus Reyu Global Media Kediri," *JUSTIFY: Jurnal Sistem Informasi Ibrahimy*, vol. 4, no. 2, Jan. 2025.
2. M. K. Ayyubi dan A. H. Rismayana, "Aplikasi City Tour Berbasis Mobile di Kota Bandung (Studi Kasus Syahira Tours)," *Jurnal Nasional Komputasi dan Teknologi Informasi (JNKTI)*, vol. 7, no. 4, Agu. 2024.
3. A. Arcuri, "RESTful API Automated Test Case Generation with EvoMaster," *ACM Transactions on Software Engineering and Methodology (TOSEM)*, vol. 28, no. 1, art. 3, hlm. 1–37, 2019. DOI: 10.1145/3293455.
4. D. Spadini, M. Aniche, M. Bruntink, dan A. Bacchelli, "To Mock or Not To Mock? An Empirical Study on Mocking Practices," dalam *Proc. 2017 IEEE/ACM 14th International Conference on Mining Software Repositories (MSR)*, 2017, hlm. 402–412. DOI: 10.1109/MSR.2017.61.
5. A. Martin-Lopez, S. Segura, dan A. Ruiz-Cortés, "Test Coverage Criteria for RESTful Web APIs," dalam *Proc. 10th ACM SIGSOFT International Workshop on Automating TEST Case Design, Selection, and Evaluation (A-TEST '19)*, Tallinn, Estonia, 2019. DOI: 10.1145/3340433.3342822.
6. A. Tyanafisya, A. Faras, N. B. Nashwandra, R. Pratama, R. M. Thahir, A. Wicaksono, dan G. P. Mindara, "Black Box Testing Using Equivalence Partitioning Technique on Bakkar Website," *Jurnal INSTEK (Informatika Sains dan Teknologi)*, 2025.
7. Flutter Documentation, "Testing Flutter apps: An introduction to unit testing, widget testing & mocking dependencies," [Daring]. Tersedia: https://docs.flutter.dev/testing.
8. Dart `http` Package, "MockClient class (`package:http/testing.dart`)," [Daring]. Tersedia: https://pub.dev/documentation/http/latest/testing/MockClient-class.html.
