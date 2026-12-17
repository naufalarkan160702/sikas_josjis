# Evaluasi Kinerja *Serverless Backend* Berbasis Google Apps Script dan Google Sheets pada Aplikasi Pencatatan Keuangan UMKM

**Penulis:** `[Nama Penulis 1]`¹, `[Nama Penulis 2 / Pembimbing]`²  
**Afiliasi:** Program Studi `[Nama Program Studi]`, `[Nama Universitas / Institusi]`  
**Email:** `[email.penulis@institusi.ac.id]`  

---

## Abstrak
Pemanfaatan Google Apps Script dan Google Sheets sebagai *serverless backend* menawarkan solusi berbiaya nol infrastruktur untuk aplikasi pencatatan keuangan Usaha Mikro, Kecil, dan Menengah (UMKM). Namun, arsitektur ini memiliki karakteristik kinerja unik—seperti *cold start*, latensi fase pengalihan *HTTP 302 redirect*, dan antrean eksekusi konkuren—yang berpotensi menimbulkan `TimeoutException` pada aplikasi klien. Penelitian ini mengevaluasi kinerja *serverless backend* Google Apps Script pada aplikasi **SIKAS Mobile** berbasis Flutter melalui pengukuran waktu respons langsung (*live benchmark*) pada operasi baca (`doGet`) dan tulis (`doPost`), perbandingan pola pemanggilan berurutan (*sequential*) versus paralel (*concurrent burst*), serta implementasi optimasi sisi klien berupa penyesuaian batas *timeout*, *in-memory caching* 3 menit, dan `IndexedStack`. Hasil pengukuran menunjukkan bahwa *cold start* mencapai **14.840 ms** (dengan **93,7%** waktu terserap pada fase eksekusi dan *redirect 302*), atau **4,50× lebih lambat** dibanding rata-rata kondisi hangat (*warm*) sebesar **3.297 ms**. Pada beban 3 *endpoint* sekaligus, pemanggilan paralel menaikkan latensi rata-rata per permintaan sebesar **+42,8%** (dari 2.463 ms menjadi 3.517 ms) akibat kontensi kontainer server. Sementara itu, operasi tulis `POST` `insert_krupuk` dan `delete` mencatat latensi masing-masing **2.723 ms** dan **3.764 ms** dengan status 100% berhasil. Penerapan strategi *caching*, *sequential loading*, serta perbaikan logika *redirect 302* pada `ApiService` kemudian diverifikasi melalui 31 kasus uji otomatis (`flutter_test` + `MockClient`) dengan hasil **100% *Pass Rate*** dan *Line Coverage* **100,00%** pada modul layanan inti (**90,00%** keseluruhan proyek).

**Kata Kunci:** *Google Apps Script, Google Sheets, Serverless Backend, Evaluasi Kinerja, Caching Flutter.*

---

## 1. Pendahuluan

### 1.1 Latar Belakang
Digitalisasi pencatatan arus kas pada Usaha Mikro, Kecil, dan Menengah (UMKM)—seperti produsen dan penjual kerupuk—memerlukan sistem yang murah, mudah diaudit, serta tidak membebani pelaku usaha dengan biaya sewa peladen (*server*) maupun pemeliharaan basis data konvensional. Aplikasi **SIKAS Mobile** (`sikas_josjis`) dikembangkan menggunakan kerangka kerja **Flutter** dengan memanfaatkan **Google Sheets** sebagai penyimpanan data dan **Google Apps Script Web App** sebagai *serverless backend* melalui fungsi `doGet(e)` dan `doPost(e)`. Dengan arsitektur ini, transaksi penjualan (kas masuk), belanja bahan baku (kas keluar), dan katalog varian produk tersimpan langsung di Google Spreadsheet yang familier bagi pemilik UMKM.

Meskipun ekonomis dan cepat dideploy, penggunaan Google Apps Script sebagai *backend* aplikasi mobile menghadirkan tantangan kinerja yang nyata. Pada pengujian penggunaan awal aplikasi SIKAS Mobile di browser, layar daftar transaksi kerap terhenti dengan pesan galat `TimeoutException after 0:00:25.000000: Future not completed` meskipun data sebenarnya berhasil tercatat di spreadsheet. Fenomena ini berkaitan erat dengan karakteristik lingkungan *serverless* Google Apps Script, yakni: (1) lonjakan latensi saat *cold start* ketika skrip lama tidak dipanggil; (2) mekanisme *HTTP 302 redirect* ke domain `script.googleusercontent.com` pada hampir setiap pemanggilan Web App; dan (3) pembatasan antrean eksekusi paralel ketika layar beranda menembak beberapa *endpoint* secara bersamaan (`Future.wait`).

### 1.2 Celah dan Kebaruan Penelitian
Sejumlah penelitian sebelumnya telah membahas pembangunan sistem keuangan UMKM berbasis Google Apps Script [1] serta pembandingan performa pemrosesan data Google Apps Script dengan kerangka kerja terdistribusi [2]. Namun, kajian tersebut umumnya menilai Google Apps Script dari sisi otomatisasi spreadsheet atau pemrosesan volume data internal, dan belum banyak yang mengevaluasi secara empiris perilaku latensi *end-to-end* (termasuk dekomposisi fase *HTTP 302 redirect*, perbandingan *cold start vs warm*, dan dampak *concurrent burst*) ketika Google Apps Script digunakan sebagai *API backend* oleh aplikasi mobile Flutter.

Kebaruan penelitian ini terletak pada:
1. Pengukuran empiris latensi *live* pada *serverless backend* Google Apps Script–Google Sheets yang memisahkan durasi fase *redirect/eksekusi* dan *download* pada skenario *cold start*, *warm state*, *sequential*, *concurrent burst*, serta operasi tulis `POST` (`insert` & `delete`).
2. Analisis penyebab teknis `TimeoutException` pada arsitektur Flutter–Apps Script serta implementasi solusi mitigasi sisi klien (*in-memory caching* selektif, *sequential loading*, *timeout tuning*, `IndexedStack`, dan perbaikan blok *redirect 302*).
3. Verifikasi keandalan lapisan klien hasil optimasi menggunakan 31 skenario pengujian otomatis (`flutter_test` + `MockClient`) dan pengukuran *Line Coverage*.

### 1.3 Rumusan Masalah
1. Bagaimana karakteristik kinerja latensi *serverless backend* Google Apps Script dan Google Sheets pada kondisi *cold start*, *warm*, pemanggilan sekuensial, pemanggilan konkuren (*concurrent burst*), serta operasi tulis `POST`?
2. Mengapa pola akses simultan pada antarmuka Flutter dapat memicu `TimeoutException` pada Google Apps Script, dan bagaimana efektivitas strategi optimasi sisi klien (*caching* & *sequential loading*) dalam mengatasinya?
3. Sejauh mana tingkat keandalan (*Pass Rate*) dan *Code Coverage* lapisan klien setelah optimasi kinerja dan perbaikan penanganan *redirect 302* diterapkan?

### 1.4 Tujuan Penelitian
Penelitian ini bertujuan: (1) mengevaluasi secara kuantitatif waktu respons, kontribusi fase *redirect*, dan kestabilan Google Apps Script sebagai *serverless backend* aplikasi kas UMKM; (2) mengimplementasikan mekanisme optimasi komunikasi data di Flutter untuk mencegah kegagalan *timeout*; serta (3) memverifikasi keandalan modul klien hasil optimasi melalui pengujian otomatis.

---

## 2. Tinjauan Pustaka

### 2.1 Google Apps Script dan Google Sheets untuk Sistem Keuangan UMKM
Google Sheets dan Google Apps Script menawarkan pendekatan *low-cost serverless* bagi UMKM karena tidak memerlukan biaya *hosting* maupun administrasi basis data SQL. Constantine dkk. [1] membuktikan bahwa pemanfaatan Google Apps Script dan Google Sheets efektif mempercepat pencatatan transaksi serta penyusunan laporan keuangan *real-time* pada skala usaha kecil dan menengah. Dalam pola integrasi aplikasi mobile lintas platform berbasis Flutter [6], Apps Script bertindak sebagai *middleware* REST-like API yang menerjemahkan permintaan HTTP `GET` dan `POST` menjadi operasi baca/tulis pada baris spreadsheet.

### 2.2 Karakteristik Kinerja *Serverless*: *Cold Start* dan Kontensi
Pada platform *serverless* atau *Function-as-a-Service* (FaaS), penyedia layanan tidak menjalankan instans kontainer secara terus-menerus apabila tidak ada lalu lintas permintaan. Studi pengukuran berskala besar oleh Wang dkk. [3] mengungkap bahwa fase *cold start*—saat platform harus menyiapkan lingkungan eksekusi baru—menimbulkan lonjakan latensi signifikan dibanding kondisi *warm*, serta memperlihatkan adanya penurunan performa akibat berbagi sumber daya atau kontensi saat permintaan dieksekusi bersamaan. Temuan tersebut sejalan dengan sifat eksekusi Google Apps Script pada akun Google standar yang memproses permintaan secara terbatas dan rentan mengalami antrean ketika menerima *burst* permintaan secara paralel.

### 2.3 Evaluasi Kinerja Google Apps Script sebagai Pemroses Data
Wijaya dan Hikmawati [2] melakukan analisis komparatif performa Google Apps Script terhadap kerangka kerja pemrosesan terdistribusi pada berbagai variasi volume data. Hasilnya menegaskan bahwa meskipun Google Apps Script memadai sebagai solusi *serverless* berbiaya rendah untuk skala kecil-menengah, keterbatasan *throughput* dan jeda komunikasi antar-layanan Google menjadi hambatan utama ketika beban transaksi meningkat. Selain itu, dokumentasi resmi Flutter [4] dan studi praktik *mocking* oleh Spadini dkk. [5] menekankan pentingnya memisahkan logika akses jaringan (`ApiService`) agar mekanisme *caching*, *timeout*, dan pemulihan galat (*fault tolerance*) di sisi klien dapat diuji secara deterministik.

### 2.4 Perbandingan dengan Penelitian Terdahulu
| Peneliti & Tahun | Fokus Kajian | Platform / Objek | Aspek Kinerja / Uji | Celah yang Dilengkapi Penelitian Ini |
| :--- | :--- | :--- | :--- | :--- |
| Constantine dkk. (2025) [1] | Sistem keuangan UMKM *real-time* | Google Apps Script & Google Sheets | Implementasi & fungsi laporan | Mengevaluasi kinerja latensi HTTP & *timeout* saat diakses klien mobile |
| Wijaya & Hikmawati (2025) [2] | Komparasi performa Google Apps Script vs *distributed framework* | Google Apps Script | Waktu pemrosesan variasi volume data | Mengukur fase *redirect 302*, *cold start*, & pola *sequential vs concurrent* dari klien Flutter |
| Wang dkk. (2018) [3] | Karakterisasi arsitektur & *cold start* platform *serverless* | AWS Lambda, Azure, Google Cloud Functions | *Cold start*, isolasi, & kontensi | Mengukur fenomena serupa pada lingkungan Google Apps Script + Google Sheets |
| Spadini dkk. (2017) [5] | Studi empiris praktik *mocking* | Proyek perangkat lunak | Isolasi dependensi jaringan | Memverifikasi reliabilitas lapisan *caching* & *timeout* klien hasil optimasi |

---

## 3. Metode Penelitian

### 3.1 Desain dan Lingkungan Pengujian
Penelitian ini menggunakan metode **evaluasi eksperimental kuantitatif** yang terdiri atas dua tahap utama: (1) **pengukuran kinerja langsung (*live benchmarking*)** terhadap *endpoint* produksi Google Apps Script Web App yang terhubung ke Google Sheets SIKAS Mobile; dan (2) **optimasi serta verifikasi keandalan sisi klien** pada aplikasi Flutter `sikas_josjis` (Dart SDK `^3.7.2`, pustaka `http: ^1.2.2`, `flutter_test`, dan `MockClient`).

* **Endpoint Backend Target:** Web App Google Apps Script (`.../exec`) yang terhubung ke Google Spreadsheet ID `11S2EJ79oNoaBytsZnR7b-wAQ7UcLBwVSIhVMttcZgLk` dengan tiga sheet utama: `data_krupuk`, `penjualan_kerupuk`, dan `belanja_bahan_baku`.
* **Alat Ukur Latensi:** `curl.exe` dengan opsi `-L` (mengikuti *HTTP 302 redirect*) dan pelacakan metrik `time_redirect`, `time_total`, `http_code`, dan `size_download`, serta `System.Diagnostics.Stopwatch` pada PowerShell untuk mencatat waktu *wall-clock* keseluruhan.

### 3.2 Skenario Pengujian Kinerja *Serverless Backend*
Untuk memperoleh gambaran kinerja yang komprehensif, dirancang empat skenario pengukuran langsung:
1. **Skenario 1 — *Cold Start* vs *Warm State* (5 Putaran Beruntun):** Mengirimkan 5 permintaan `GET ?action=read_krupuk` secara beruntun. Putaran ke-1 merepresentasikan kondisi *cold start* awal, sedangkan putaran ke-2 hingga ke-5 merepresentasikan kondisi *warm* (kontainer skrip telah aktif).
2. **Skenario 2 — Pemuatan 3 *Endpoint* Berurutan (*Sequential*):** Mengirimkan `read_krupuk`, `read_penjualan`, dan `read_bahan` satu per satu secara berurutan (mensimulasikan pola pemuatan dasbor setelah optimasi).
3. **Skenario 3 — Beban Paralel 3 *Endpoint* (*Concurrent Burst*):** Mengirimkan `read_krupuk`, `read_penjualan`, dan `read_bahan` secara bersamaan menggunakan proses paralel (mensimulasikan pola `Future.wait` sebelum optimasi).
4. **Skenario 4 — Operasi Tulis `POST` (`insert_krupuk` & `delete`):** Mengukur waktu respons `doPost` termasuk fase *HTTP 302 redirect* ke `script.googleusercontent.com` hingga data tercatat dan dibersihkan kembali.

### 3.3 Optimasi Arsitektur Sisi Klien & Verifikasi Reliabilitas
Berdasarkan temuan awal terjadinya `TimeoutException` pada batas 25 detik, diterapkan empat perbaikan arsitektur pada [`api_service.dart`](../aplikasi/lib/services/api_service.dart) dan [`home_dashboard_screen.dart`](../aplikasi/lib/screens/home_dashboard_screen.dart):
1. **Peningkatan Batas *Timeout*:** Menaikkan batas waktu permintaan dari 25 detik menjadi **50 detik** (`_requestTimeout`) dan **35 detik** untuk lanjutan *redirect* (`_redirectTimeout`) agar dapat menampung durasi *cold start*.
2. **Implementasi *In-Memory Cache* (TTL 3 Menit) & Invalidasi Selektif:** Menyimpan hasil bacaan `Krupuk`, `Penjualan`, dan `BahanBaku` di memori selama 3 menit serta mereset *cache* secara selektif ketika terjadi operasi `insert`, `update`, atau `delete`, atau saat pengguna menarik layar (*forceRefresh*).
3. **Pemuatan Sekuensial & `IndexedStack`:** Mengubah pemanggilan beranda dari `Future.wait` menjadi berurutan agar tidak menimbulkan lonjakan antrean pada Google Apps Script, serta mengganti transisi tab menggunakan `IndexedStack` agar perpindahan tab tidak memicu permintaan HTTP ulang.
4. **Perbaikan Penanganan *Redirect 302* pada `POST`:** Memperbaiki rentang status sukses menjadi `200..299` agar status `301`/`302`/`303` benar-benar mengeksekusi permintaan lanjutan ke header `location`.

Seluruh perilaku lapisan klien setelah optimasi diverifikasi melalui 31 kasus uji otomatis (`flutter test --no-pub --coverage`) menggunakan `MockClient` (`package:http/testing.dart`) [7] dan diukur *Line Coverage*-nya melalui [`lcov.info`](hasil_coverage/lcov.info).

---

## 4. Hasil dan Pembahasan

### 4.1 Kinerja *Cold Start* vs *Warm State* (`GET read_krupuk`)
Hasil eksekusi 5 putaran beruntun pada *endpoint* `read_krupuk` memperlihatkan perbedaan waktu respons yang sangat mencolok antara permintaan pertama dan permintaan berikutnya:

| Putaran | Kondisi Server | Waktu Redirect + Eksekusi (`time_redirect`) | Total Waktu cURL (`time_total`) | *Wall-Clock* (`Stopwatch`) | Proporsi Fase Redirect | Status HTTP |
| :---: | :--- | :---: | :---: | :---: | :---: | :---: |
| **Run 1** | ***Cold Start*** | **13,85 s** | **14,78 s** | **14.840 ms** | **93,7%** | `200 OK` |
| Run 2 | *Warm* | 2,79 s | 3,62 s | 3.662 ms | 77,1% | `200 OK` |
| Run 3 | *Warm* | 3,02 s | 3,59 s | 3.617 ms | 84,0% | `200 OK` |
| Run 4 | *Warm* | 2,60 s | 3,32 s | 3.347 ms | 78,2% | `200 OK` |
| Run 5 | *Warm* | 1,91 s | 2,54 s | 2.562 ms | 75,2% | `200 OK` |
| **Rata-rata *Warm* (Run 2–5)** | | **2,58 s** | **3,27 s** | **3.297 ms** | **78,9%** | **100% Sukses** |

Dari tabel di atas terlihat bahwa *cold start* membutuhkan waktu **14.840 ms**, yaitu **4,50× lebih lambat** dibandingkan rata-rata kondisi *warm* (**3.297 ms**) dan **5,79× lebih lambat** dibanding putaran tercepat (**2.562 ms**). Metrik `time_redirect` membuktikan bahwa **75,2% hingga 93,7%** dari total latensi habis pada fase inisialisasi skrip di Google Apps Script dan pengalihan *HTTP 302* ke `script.googleusercontent.com`, sedangkan proses pengunduhan *payload* JSON sendiri hanya memakan waktu sekitar **0,6–0,9 detik**. Temuan ini selaras dengan hasil Wang dkk. [3] mengenai dominasi biaya inisialisasi kontainer *cold start* pada platform *serverless*.

### 4.2 Perbandingan Pola Akses *Sequential* vs *Concurrent Burst* (3 *Endpoint*)
Pengujian terhadap tiga *endpoint* aplikasi (`read_krupuk`, `read_penjualan`, `read_bahan`) dalam kondisi *warm* menghasilkan perbandingan berikut:

| *Endpoint* | Latensi Sekuensial | Latensi Paralel (*Concurrent*) | Perubahan Latensi per *Endpoint* | Status HTTP |
| :--- | :---: | :---: | :---: | :---: |
| `read_krupuk` | 2.744 ms | 3.694 ms | **+34,6%** | `200 OK` |
| `read_penjualan` | 2.356 ms | 4.319 ms | **+83,3%** | `200 OK` |
| `read_bahan` | 2.290 ms | 2.537 ms | **+10,8%** | `200 OK` |
| **Rata-rata per Permintaan** | **2.463 ms** | **3.517 ms** | **+42,8%** | **100% Sukses** |
| **Total Waktu *Wall-Clock*** | **7.393 ms** | **5.340 ms** | **-27,8% (*wall*)** | — |

Meskipun total waktu *wall-clock* saat paralel terlihat lebih singkat (`5.340 ms` vs `7.393 ms`) ketika server sedang hangat, latensi rata-rata per permintaan meningkat sebesar **+42,8%**, dan pada `read_penjualan` melonjak hingga **+83,3%** akibat kontensi eksekusi di Google Apps Script. Apabila lonjakan kontensi ini bertepatan dengan fase *cold start* (~14,8 detik) dan jeda antrean jaringan (pada pengujian sebelumnya di awal proyek, pemanggilan paralel sempat menyebabkan antrean hingga > 25 detik), maka batas *timeout* 25 detik pada kode awal langsung terlampaui dan memicu kegagalan `TimeoutException` di antarmuka pengguna.

### 4.3 Kinerja Operasi Tulis `POST` dan Efektivitas *Caching* Sisi Klien
Pengukuran langsung pada operasi tulis `POST` menunjukkan waktu eksekusi yang relatif stabil pada kisaran 2,7–3,8 detik:

| Operasi `POST` | Aksi (`action`) | Waktu Redirect (`time_redirect`) | Total Waktu cURL | *Wall-Clock* | Respons Server |
| :--- | :--- | :---: | :---: | :---: | :--- |
| Tambah Data Katalog | `insert_krupuk` | 1,79 s | 2,65 s | **2.723 ms** | `"Berhasil menambah data kerupuk master"` |
| Hapus Data Katalog | `delete` (`data_krupuk`) | 2,89 s | 3,72 s | **3.764 ms** | `"Berhasil menghapus data dari data_krupuk"` |

Pada sisi klien Flutter, penerapan *in-memory cache* berdurasi 3 menit di `ApiService` serta `IndexedStack` di `HomeDashboardScreen` menghilangkan pemanggilan berulang saat pengguna berpindah antar tab (*Beranda*, *Penjualan*, *Belanja*, dan *Katalog*). Data yang sudah dimuat di Beranda langsung disajikan dari memori lokal (< 1 ms) alih-alih menunggu **2,3–3,6 detik** per perpindahan tab, dan hanya melakukan pemuatan ulang ke server apabila pengguna menekan tombol segarkan (*forceRefresh*) atau melakukan perubahan data (`insert`, `update`, `delete`).

### 4.4 Verifikasi Reliabilitas dan *Code Coverage* Lapisan Klien
Pengujian otomatis menggunakan `flutter test --no-pub --coverage` dan `MockClient` memverifikasi seluruh mekanisme mitigasi kinerja:
* ***Pass Rate* Keseluruhan:** **31 / 31 kasus uji lulus (100%)** — mencakup 12 uji integrasi `ApiService`, 7 uji `AppConfig`, 6 uji model JSON (`Krupuk`, `Penjualan`, `BahanBaku`), 5 uji *widget* layar antarmuka, dan 1 *smoke test*.
* ***Line Coverage* Modul Target Inti (`ApiService`, `AppConfig`, `Models`):** **225 / 225 baris (100,00%)**.
* ***Line Coverage* Keseluruhan Proyek (14 Berkas):** **1.161 / 1.290 baris (90,00%)** — rincian visual tersedia pada [`hasil_coverage/index.html`](hasil_coverage/index.html).
* **Temuan Perbaikan Logika:** Pengujian turut memperbaiki dua celah pada `ApiService`, yaitu blok *redirect 302* pada `_post` yang sebelumnya *unreachable* karena syarat `statusCode < 400`, serta metode `invalidateCache` yang sebelumnya menghapus seluruh *cache* secara bersamaan alih-alih selektif per tabel.

### 4.5 Pembahasan Implikasi Arsitektur untuk Aplikasi UMKM
Hasil evaluasi menunjukkan bahwa kombinasi Google Apps Script dan Google Sheets sangat layak digunakan sebagai *serverless backend* aplikasi kas UMKM (ketersediaan 100% pada seluruh skenario uji dan waktu tulis rata-rata ~3,2 detik), sebagaimana juga disimpulkan oleh Constantine dkk. [1] dan Wijaya & Hikmawati [2]. Namun, kelayakan tersebut **sangat bergantung pada optimasi sisi klien**: tanpa *caching*, *timeout* yang memadai (≥ 50 detik), serta pembatasan permintaan paralel saat inisialisasi layar, pengalaman pengguna akan terganggu oleh latensi *cold start* (14,8 detik) dan kegagalan `TimeoutException`.

---

## 5. Kesimpulan dan Saran

### 5.1 Kesimpulan
1. Kinerja *serverless backend* Google Apps Script dan Google Sheets pada aplikasi SIKAS Mobile menunjukkan latensi rata-rata kondisi *warm* sebesar **3.297 ms** (operasi baca `GET`) dan **2.723–3.764 ms** (operasi tulis `POST`), namun mengalami lonjakan latensi hingga **14.840 ms** (**4,50× lebih lambat**) pada kondisi *cold start*, dengan **75,2%–93,7%** waktu terserap pada fase eksekusi skrip dan *HTTP 302 redirect*.
2. Pemanggilan paralel 3 *endpoint* secara bersamaan (*concurrent burst*) meningkatkan rata-rata latensi per permintaan sebesar **+42,8%** (puncak **+83,3%** pada `read_penjualan`) akibat kontensi di server Google Apps Script, yang menjelaskan terjadinya kegagalan `TimeoutException` 25 detik sebelum optimasi dilakukan.
3. Optimasi sisi klien melalui peningkatan *timeout* (50 detik), pemuatan sekuensial, `IndexedStack`, *in-memory cache* 3 menit dengan invalidasi selektif, serta perbaikan penanganan *redirect 302* berhasil divalidasi dengan **31/31 kasus uji lulus (100% *Pass Rate*)** dan **100,00% *Line Coverage*** pada lapisan layanan/model (**90,00%** total proyek).

### 5.2 Saran
1. **Optimasi Sisi *Serverless Script*:** Menerapkan `CacheService` di dalam kode Google Apps Script (untuk menyimpan cache pembacaan JSON sheet) dan menggunakan operasi *batch* (`getValues()` / `setValues()`) agar fase eksekusi di server Google semakin singkat.
2. **Penerapan *Local Persistence* (Offline-First):** Menambahkan penyimpanan lokal persisten di perangkat (seperti `shared_preferences` atau `SQLite`/`Hive`) agar data kas tetap tampil instan bahkan saat aplikasi baru dibuka dalam kondisi *cold start*.
3. **Arah Riset Berikutnya:** Menguji skalabilitas Google Apps Script terhadap pertambahan jumlah baris transaksi ribuan hingga puluhan ribu data pada Google Sheets serta melakukan *load testing* multi-pengguna menggunakan Apache JMeter atau Locust.

---

## Daftar Pustaka
1. A. H. Constantine dkk., "Pengembangan Sistem Keuangan Menggunakan Google Appscript Studi Kasus Reyu Global Media Kediri," *JUSTIFY: Jurnal Sistem Informasi Ibrahimy*, vol. 4, no. 2, Jan. 2025.
2. S. A. Wijaya dan E. Hikmawati, "Comparative Performance Analysis of Data Processing Technologies: Google App Script and Distributed Frameworks for Varying Data Volumes," dalam *Proc. 2025 IEEE International Conference on Artificial Intelligence for Learning and Optimization (ICoAILO)*, 2025. DOI: 10.1109/ICoAILO66760.2025.11156004.
3. L. Wang, M. Li, Y. Zhang, T. Ristenpart, dan M. M. Swift, "Peeking Behind the Curtains of Serverless Platforms," dalam *Proc. 2018 USENIX Annual Technical Conference (USENIX ATC '18)*, Boston, MA, 2018.
4. Flutter Documentation, "Testing Flutter apps: An introduction to unit testing, widget testing & mocking dependencies," [Daring]. Tersedia: https://docs.flutter.dev/testing.
5. D. Spadini, M. Aniche, M. Bruntink, dan A. Bacchelli, "To Mock or Not To Mock? An Empirical Study on Mocking Practices," dalam *Proc. 2017 IEEE/ACM 14th International Conference on Mining Software Repositories (MSR)*, 2017, hlm. 402–412. DOI: 10.1109/MSR.2017.61.
6. M. K. Ayyubi dan A. H. Rismayana, "Aplikasi City Tour Berbasis Mobile di Kota Bandung (Studi Kasus Syahira Tours)," *Jurnal Nasional Komputasi dan Teknologi Informasi (JNKTI)*, vol. 7, no. 4, Agu. 2024.
7. Dart `http` Package, "MockClient class (`package:http/testing.dart`)," [Daring]. Tersedia: https://pub.dev/documentation/http/latest/testing/MockClient-class.html.
