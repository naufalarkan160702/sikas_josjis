# EVALUASI KINERJA SERVERLESS BACKEND BERBASIS GOOGLE APPS SCRIPT DAN GOOGLE SHEETS PADA APLIKASI PENCATATAN KEUANGAN UMKM

`[Nama Penulis Pertama]`¹˒*, `[Nama Penulis Kedua / Pembimbing]`²  
¹⁾ Program Studi `[Nama Program Studi]`, `[Nama Universitas / Institusi]`, `[Alamat Institusi]`  
²⁾ Program Studi `[Nama Program Studi]`, `[Nama Universitas / Institusi]`, `[Alamat Institusi]`  

---

## ARTICLE INFO

**Keywords:**  
Caching Flutter  
Evaluasi Kinerja  
Google Apps Script  
Google Sheets  
Serverless Backend  

*\* Corresponding author: `[email.penulis@institusi.ac.id]`*  

**Article history:**  
Received: `xxx, xxx`  
Revised: `xxx, xxx`  
Accepted: `xxx, xxx`  
Available online: `xxx, xxx`  

---

## ABSTRACT
Pemanfaatan Google Apps Script dan Google Sheets sebagai *serverless backend* menawarkan solusi berbiaya nol infrastruktur bagi aplikasi pencatatan keuangan Usaha Mikro, Kecil, dan Menengah (UMKM). Namun, arsitektur ini memiliki karakteristik kinerja unik—seperti *cold start*, latensi fase pengalihan *Hypertext Transfer Protocol* (HTTP) 302 *redirect*, dan antrean eksekusi konkuren—yang berpotensi menimbulkan `TimeoutException` pada aplikasi klien. Penelitian ini mengevaluasi kinerja *serverless backend* Google Apps Script pada aplikasi SIKAS Mobile berbasis Flutter melalui pengukuran waktu respons langsung terhadap operasi baca (`doGet`) dan tulis (`doPost`), perbandingan pola pemanggilan berurutan (*sequential*) versus paralel (*concurrent burst*), serta implementasi optimasi sisi klien berupa penyesuaian batas *timeout*, *in-memory caching* berdurasi 3 menit, pemuatan berurutan, dan `IndexedStack`. Hasil pengukuran menunjukkan bahwa fase *cold start* mencapai **14.840 ms** (dengan **93,7%** waktu terserap pada fase eksekusi dan pengalihan HTTP 302), atau **4,50 kali lebih lambat** dibanding rata-rata kondisi hangat (*warm*) sebesar **3.297 ms**. Pada beban 3 *endpoint* sekaligus, pemanggilan paralel menaikkan latensi rata-rata per permintaan sebesar **+42,8%** (dari **2.463 ms** menjadi **3.517 ms**) akibat kontensi kontainer peladen. Operasi tulis `POST` `insert_krupuk` dan `delete` mencatat latensi **2.723 ms** dan **3.764 ms** dengan status berhasil 100%. Penerapan strategi *caching*, *sequential loading*, dan perbaikan penanganan pengalihan HTTP 302 diverifikasi melalui 31 kasus uji otomatis dengan capaian **100% *Pass Rate*** serta ***Line Coverage* 100,00%** pada modul layanan inti (**90,00%** total proyek).

---

## 1. Pendahuluan

### *1.1 Latar Belakang*
Digitalisasi pencatatan arus kas pada Usaha Mikro, Kecil, dan Menengah (UMKM)—seperti produsen dan penjual kerupuk—memerlukan sistem pencatatan yang ringkas, mudah diaudit, serta tidak membebani pelaku usaha dengan biaya sewa peladen (*server*) maupun administrasi basis data konvensional. Pembukuan secara manual di atas kertas memiliki risiko tinggi terhadap kesalahan perhitungan, kehilangan nota transaksi, serta keterlambatan penyusunan rekapitulasi laba-rugi harian. Untuk menjawab permasalahan tersebut, dikembangkan aplikasi mobile lintas platform **SIKAS Mobile** (`sikas_josjis`) menggunakan kerangka kerja **Flutter** yang terintegrasi dengan **Google Sheets** sebagai penyimpanan data dan **Google Apps Script** (*Google Apps Script Web App*) sebagai *serverless backend* melalui fungsi `doGet(e)` dan `doPost(e)`. Melalui arsitektur ini, pencatatan transaksi penjualan (kas masuk), pembelian bahan baku (kas keluar), serta pengelolaan katalog produk tersimpan secara otomatis di Google Spreadsheet yang familier bagi pemilik usaha.

Walaupun ekonomis dan cepat dideploy tanpa penyediaan infrastruktur khusus, penggunaan Google Apps Script sebagai *backend* aplikasi mobile menghadirkan tantangan kinerja yang nyata. Pada pengujian awal penggunaan aplikasi SIKAS Mobile di peramban web (*browser*), layar daftar transaksi kerap gagal memuat data dan menampilkan pesan galat `TimeoutException after 0:00:25.000000: Future not completed` meskipun data masukan sebenarnya telah tercatat di Google Sheets. Fenomena tersebut berkaitan erat dengan perilaku lingkungan *serverless* Google Apps Script, yakni: (1) lonjakan latensi pada fase *cold start* ketika skrip lama tidak diakses; (2) mekanisme pengalihan *Hypertext Transfer Protocol* (HTTP) kode status 302 (*redirect*) menuju domain `script.googleusercontent.com` pada pemanggilan Web App; dan (3) pembatasan antrean eksekusi paralel ketika antarmuka beranda mengirimkan beberapa permintaan secara bersamaan melalui `Future.wait`.

### *1.2 Celah dan Kebaruan Penelitian*
Sejumlah penelitian terdahulu telah membahas pembangunan sistem keuangan UMKM berbasis Google Apps Script [1] serta pembandingan performa pemrosesan data Google Apps Script dengan kerangka kerja terdistribusi [2]. Meskipun demikian, kajian tersebut umumnya menilai Google Apps Script dari sisi otomatisasi internal spreadsheet atau pemrosesan volume data secara luring/batch, dan belum banyak yang mengevaluasi secara empiris perilaku latensi *end-to-end*—termasuk dekomposisi durasi fase HTTP 302 *redirect*, perbandingan kondisi *cold start* versus *warm*, serta dampak *concurrent burst*—ketika Google Apps Script berfungsi sebagai *Application Programming Interface* (API) *backend* bagi aplikasi mobile Flutter.

Kebaruan (*novelty*) penelitian ini dirumuskan dalam tiga poin utama:
1. Pengukuran empiris latensi langsung (*live benchmark*) pada *serverless backend* Google Apps Script–Google Sheets dengan memisahkan waktu fase eksekusi/pengalihan (`time_redirect`) dan waktu pengunduhan konten pada skenario *cold start*, *warm state*, pemuatan sekuensial, *concurrent burst*, serta operasi tulis `POST` (`insert` dan `delete`).
2. Analisis akar penyebab `TimeoutException` pada arsitektur Flutter–Google Apps Script beserta implementasi solusi optimasi di sisi klien (*in-memory caching* selektif berdurasi 3 menit, *sequential loading*, penyesuaian batas *timeout*, penggunaan `IndexedStack`, dan perbaikan blok penanganan pengalihan HTTP 302).
3. Verifikasi keandalan lapisan klien hasil optimasi menggunakan 31 skenario pengujian otomatis (`flutter_test` dan `MockClient`) disertai pengukuran cakupan baris kode (*Line Coverage*).

### *1.3 Rumusan dan Tujuan Penelitian*
Berdasarkan latar belakang di atas, penelitian ini menjawab tiga pertanyaan: (1) bagaimana karakteristik kinerja latensi *serverless backend* Google Apps Script dan Google Sheets pada kondisi *cold start*, *warm*, pemanggilan sekuensial, pemanggilan konkuren (*concurrent burst*), serta operasi tulis `POST`; (2) mengapa pola akses simultan di Flutter memicu `TimeoutException` dan bagaimana efektivitas strategi optimasi sisi klien dalam menanggulanginya; serta (3) sejauh mana keandalan (*Pass Rate*) dan *Line Coverage* modul klien setelah optimasi diterapkan. Tujuan penelitian ini adalah mengevaluasi kinerja Google Apps Script secara kuantitatif, merumuskan arsitektur mitigasi latensi sisi klien, dan memverifikasi keandalannya secara otomatis.

---

## 2. Tinjauan Pustaka

### *2.1 Google Apps Script dan Google Sheets untuk Sistem Keuangan UMKM*
Google Sheets dan Google Apps Script menawarkan pendekatan *low-cost serverless* bagi UMKM karena meniadakan biaya berlangganan peladen maupun pengelolaan *Structured Query Language* (SQL). Constantine dkk. [1] membuktikan bahwa pemanfaatan Google Apps Script dan Google Sheets efektif mempercepat pencatatan transaksi serta penyusunan laporan keuangan *real-time* pada skala usaha kecil dan menengah. Dalam pola integrasi aplikasi mobile lintas platform berbasis Flutter [6], Google Apps Script berperan sebagai *middleware* API bergaya *Representational State Transfer* (REST) yang menerjemahkan permintaan HTTP `GET` dan `POST` menjadi operasi baca/tulis pada baris spreadsheet.

### *2.2 Karakteristik Kinerja Serverless: Cold Start dan Kontensi*
Pada platform *serverless* atau *Function-as-a-Service* (FaaS), penyedia layanan tidak mempertahankan instans kontainer tetap aktif apabila tidak ada lalu lintas permintaan. Studi pengukuran berskala besar oleh Wang dkk. [3] mengungkap bahwa fase *cold start*—ketika platform harus menyediakan lingkungan eksekusi baru—menimbulkan lonjakan latensi signifikan dibandingkan kondisi *warm*, serta memperlihatkan adanya penurunan performa akibat berbagi sumber daya atau kontensi ketika beberapa fungsi dieksekusi bersamaan. Karakteristik ini serupa dengan perilaku Google Apps Script pada akun Google standar yang memproses permintaan dengan batas konkurensi ketat, sehingga rentan menimbulkan antrean saat menerima lonjakan permintaan paralel.

### *2.3 Evaluasi Kinerja Google Apps Script sebagai Pemroses Data*
Wijaya dan Hikmawati [2] melakukan analisis komparatif performa Google Apps Script terhadap kerangka kerja pemrosesan terdistribusi pada berbagai variasi volume data. Hasil penelitiannya menunjukkan bahwa meskipun Google Apps Script memadai sebagai solusi *serverless* berbiaya rendah untuk skala kecil hingga menengah, keterbatasan *throughput* dan jeda komunikasi antar-layanan Google menjadi hambatan utama ketika beban transaksi meningkat. Selain itu, dokumentasi resmi pengujian Flutter [4] dan studi empiris praktik *mocking* oleh Spadini dkk. [5] menegaskan pentingnya isolasi logika akses jaringan agar mekanisme *caching*, penanganan *timeout*, dan toleransi kesalahan (*fault tolerance*) di sisi klien dapat diuji secara deterministik. Ringkasan perbandingan penelitian terdahulu disajikan pada **Table I**.

**Table I. Perbandingan dengan Penelitian Terdahulu**
| Peneliti & Tahun | Fokus Kajian | Platform / Objek | Aspek Kinerja / Uji | Celah yang Dilengkapi Penelitian Ini |
| :--- | :--- | :--- | :--- | :--- |
| Constantine dkk. (2025) [1] | Sistem keuangan UMKM *real-time* | Google Apps Script & Google Sheets | Implementasi & fungsi laporan | Evaluasi latensi HTTP & *timeout* saat diakses klien mobile |
| Wijaya & Hikmawati (2025) [2] | Komparasi performa Google Apps Script vs *distributed framework* | Google Apps Script | Waktu pemrosesan variasi volume data | Mengukur fase *redirect* 302, *cold start*, & pola *sequential vs concurrent* |
| Wang dkk. (2018) [3] | Karakterisasi arsitektur & *cold start* platform *serverless* | AWS Lambda, Azure, GCF | *Cold start*, isolasi, & kontensi | Mengukur fenomena serupa pada lingkungan Google Apps Script + Sheets |
| Spadini dkk. (2017) [5] | Studi empiris praktik *mocking* | Proyek perangkat lunak | Isolasi dependensi jaringan | Verifikasi reliabilitas lapisan *caching* & *timeout* klien hasil optimasi |

---

## 3. Metode Penelitian

### *3.1 Desain dan Lingkungan Pengujian*
Penelitian ini menggunakan metode **evaluasi eksperimental kuantitatif** yang dibagi menjadi dua tahap utama: (1) **pengukuran kinerja langsung (*live benchmarking*)** terhadap *endpoint* produksi Google Apps Script Web App yang terhubung ke Google Sheets SIKAS Mobile; dan (2) **optimasi serta verifikasi keandalan sisi klien** pada aplikasi Flutter `sikas_josjis` menggunakan *Software Development Kit* (SDK) Dart `^3.7.2`, pustaka `http: ^1.2.2`, `flutter_test`, dan `MockClient` [7].

Spesifikasi objek dan instrumen pengukuran adalah sebagai berikut:
* **Endpoint Backend Target:** Google Apps Script Web App (`.../exec`) yang terhubung ke Google Spreadsheet ID `11S2EJ79oNoaBytsZnR7b-wAQ7UcLBwVSIhVMttcZgLk` dengan tiga sheet utama: `data_krupuk`, `penjualan_kerupuk`, dan `belanja_bahan_baku`.
* **Instrumen Pengukuran Latensi:** Utilitas baris perintah `curl.exe` dengan flag `-L` (mengikuti pengalihan HTTP 302) untuk mencatat metrik `time_redirect`, `time_total`, `http_code`, dan `size_download`, serta `System.Diagnostics.Stopwatch` pada Windows PowerShell untuk mencatat waktu *wall-clock* dari awal hingga selesai.

Alur komunikasi antara klien Flutter dan *serverless backend* Google Apps Script melalui fase pengalihan HTTP 302 diilustrasikan pada **Fig. 1**.

> `Fig. 1.  Arsitektur komunikasi Flutter–Google Apps Script yang menunjukkan mekanisme HTTP 302 redirect ke script.googleusercontent.com serta lapisan in-memory cache sisi klien.`

### *3.2 Skenario Pengujian Kinerja Serverless Backend*
Empat skenario pengujian langsung dirancang untuk mengamati perilaku peladen dalam kondisi nyata:
1. **Skenario 1 — *Cold Start* vs *Warm State* (5 Putaran Beruntun):** Mengirimkan 5 permintaan `GET ?action=read_krupuk` secara berurutan. Putaran ke-1 merepresentasikan kondisi *cold start* awal, sedangkan putaran ke-2 sampai ke-5 merepresentasikan kondisi *warm*.
2. **Skenario 2 — Pemuatan 3 *Endpoint* Berurutan (*Sequential*):** Mengirimkan permintaan `read_krupuk`, `read_penjualan`, dan `read_bahan` satu per satu secara berurutan (pola setelah optimasi).
3. **Skenario 3 — Beban Paralel 3 *Endpoint* (*Concurrent Burst*):** Mengirimkan `read_krupuk`, `read_penjualan`, dan `read_bahan` secara bersamaan menggunakan pekerjaan paralel (mensimulasikan pola `Future.wait` sebelum optimasi).
4. **Skenario 4 — Operasi Tulis `POST` (`insert_krupuk` & `delete`):** Mengukur waktu respons `doPost` termasuk fase pengalihan HTTP 302 hingga data uji berhasil ditambahkan dan dihapus kembali dari spreadsheet.

### *3.3 Optimasi Arsitektur Sisi Klien dan Metrik Evaluasi*
Untuk menanggulangi kegagalan `TimeoutException` pada batas 25 s, diterapkan empat perbaikan pada [`api_service.dart`](../aplikasi/lib/services/api_service.dart) dan [`home_dashboard_screen.dart`](../aplikasi/lib/screens/home_dashboard_screen.dart): (1) meningkatkan batas tunggu menjadi **50 s** (`_requestTimeout`) dan **35 s** untuk lanjutan pengalihan (`_redirectTimeout`); (2) menerapkan *in-memory cache* dengan *Time-to-Live* (TTL) 3 menit dan invalidasi selektif per tabel; (3) mengubah pemuatan beranda menjadi sekuensial serta mengganti navigasi tab dengan `IndexedStack` agar perpindahan tab tidak memicu permintaan jaringan berulang; dan (4) memperbaiki rentang keberhasilan metode `_post` menjadi `200..299` sehingga status `301`, `302`, dan `303` benar-benar mengeksekusi permintaan lanjutan ke header `location`.

Verifikasi reliabilitas lapisan klien dilakukan melalui `flutter test --no-pub --coverage` dengan `MockClient` [7] dan dihitung menggunakan persamaan *(1)* dan *(2)*:

$$\text{Pass Rate} = \frac{\text{Jumlah Kasus Uji Lulus}}{\text{Total Kasus Uji}} \times 100\% \qquad (1)$$

$$\text{Line Coverage} = \frac{\text{Lines Hit (LH)}}{\text{Lines Found (LF)}} \times 100\% \qquad (2)$$

dengan *LH* adalah jumlah baris kode tereksekusi dan *LF* adalah total baris kode yang dapat dieksekusi pada berkas [`lcov.info`](hasil_coverage/lcov.info).

---

## 4. Hasil dan Pembahasan

### *4.1 Kinerja Cold Start vs Warm State (`GET read_krupuk`)*
Hasil eksekusi 5 putaran beruntun pada *endpoint* `read_krupuk` ditunjukkan pada **Table II**.

**Table II. Hasil Pengukuran *Cold Start* vs *Warm State* (`GET read_krupuk`)**
| Putaran | Kondisi Peladen | Waktu Redirect + Eksekusi (`time_redirect`) | Total Waktu cURL (`time_total`) | *Wall-Clock* (`Stopwatch`) | Proporsi Fase Redirect | Status HTTP |
| :---: | :--- | :---: | :---: | :---: | :---: | :---: |
| **Run 1** | ***Cold Start*** | **13,85 s** | **14,78 s** | **14.840 ms** | **93,7%** | `200 OK` |
| Run 2 | *Warm* | 2,79 s | 3,62 s | 3.662 ms | 77,1% | `200 OK` |
| Run 3 | *Warm* | 3,02 s | 3,59 s | 3.617 ms | 84,0% | `200 OK` |
| Run 4 | *Warm* | 2,60 s | 3,32 s | 3.347 ms | 78,2% | `200 OK` |
| Run 5 | *Warm* | 1,91 s | 2,54 s | 2.562 ms | 75,2% | `200 OK` |
| **Rata-rata *Warm* (Run 2-5)** | | **2,58 s** | **3,27 s** | **3.297 ms** | **78,9%** | **100% Sukses** |

Berdasarkan **Table II**, fase *cold start* membutuhkan waktu **14.840 ms**, atau **4,50 kali lebih lambat** dibandingkan rata-rata kondisi *warm* (**3.297 ms**) dan **5,79 kali lebih lambat** dibandingkan putaran tercepat (**2.562 ms**). Lebih jauh lagi, nilai `time_redirect` membuktikan bahwa **75,2% hingga 93,7%** total waktu respons dihabiskan pada proses inisialisasi runtime Google Apps Script dan pengalihan HTTP 302 menuju `script.googleusercontent.com`, sedangkan pengunduhan *payload* JSON hanya memerlukan sekitar **0,6 to 0,9 s**. Temuan empiris ini selaras dengan penelitian Wang dkk. [3] mengenai dominasi biaya inisialisasi kontainer *cold start* pada platform *serverless*.

> `Fig. 2.  Perbandingan waktu respons aktual (wall-clock) serverless backend Google Apps Script pada skenario cold start, kondisi warm, akses sekuensial, akses paralel, dan operasi tulis POST.`

### *4.2 Perbandingan Pola Akses Sequential vs Concurrent Burst (3 Endpoint)*
Perbandingan pengujian tiga *endpoint* aplikasi (`read_krupuk`, `read_penjualan`, dan `read_bahan`) dalam kondisi *warm* disajikan pada **Table III**.

**Table III. Perbandingan Pola Akses *Sequential* vs *Concurrent Burst* (3 *Endpoint*)**
| *Endpoint* | Latensi Sekuensial (ms) | Latensi Paralel (ms) | Perubahan Latensi per *Endpoint* | Status HTTP |
| :--- | :---: | :---: | :---: | :---: |
| `read_krupuk` | 2.744 | 3.694 | **+34,6%** | `200 OK` |
| `read_penjualan` | 2.356 | 4.319 | **+83,3%** | `200 OK` |
| `read_bahan` | 2.290 | 2.537 | **+10,8%** | `200 OK` |
| **Rata-rata per Permintaan** | **2.463** | **3.517** | **+42,8%** | **100% Sukses** |
| **Total Waktu *Wall-Clock*** | **7.393** | **5.340** | **-27,8% (*wall*)** | — |

Walaupun total waktu *wall-clock* pada mode paralel tampak lebih cepat (`5.340 ms` vs `7.393 ms`) ketika kontainer skrip sudah aktif (*warm*), **Table III** memperlihatkan bahwa latensi rata-rata per permintaan meningkat sebesar **+42,8%**, bahkan melonjak hingga **+83,3%** pada `read_penjualan` akibat kontensi eksekusi di Google Apps Script. Apabila lonjakan kontensi tersebut terjadi bertepatan dengan fase *cold start* (~14,8 s) dan fluktuasi jaringan—sebagaimana teramati pada awal pengembangan saat antrean paralel melewati 25 s—maka batas *timeout* 25 s pada implementasi awal akan langsung terlampaui dan memunculkan `TimeoutException` di layar pengguna.

### *4.3 Kinerja Operasi Tulis `POST` dan Efektivitas Caching Sisi Klien*
Hasil pengukuran langsung untuk operasi tulis `POST` (`doPost` disertai pengalihan HTTP 302) dirangkum pada **Table IV**.

**Table IV. Hasil Pengukuran Kinerja Operasi Tulis `POST` Google Apps Script**
| Operasi `POST` | Aksi (`action`) | Waktu Redirect (`time_redirect`) | Total Waktu cURL | *Wall-Clock* | Respons Peladen |
| :--- | :--- | :---: | :---: | :---: | :--- |
| Tambah Data Katalog | `insert_krupuk` | 1,79 s | 2,65 s | **2.723 ms** | `"Berhasil menambah data kerupuk master"` |
| Hapus Data Katalog | `delete` (`data_krupuk`) | 2,89 s | 3,72 s | **3.764 ms** | `"Berhasil menghapus data dari data_krupuk"` |

Dari **Table IV**, operasi tambah (`2.723 ms`) dan hapus (`3.764 ms`) berjalan stabil dengan seluruh data uji berhasil dibersihkan kembali tanpa sisa. Di sisi klien Flutter, penerapan *in-memory cache* berdurasi 3 menit pada `ApiService` serta `IndexedStack` pada `HomeDashboardScreen` mengeliminasi pemanggilan jaringan berulang saat pengguna berpindah tab (*Beranda*, *Penjualan*, *Belanja*, dan *Katalog*). Data yang telah diambil di Beranda langsung disajikan dari memori lokal dalam waktu di bawah **1 ms**, menggantikan jeda tunggu **2,3 to 3,6 s** per perpindahan tab.

### *4.4 Verifikasi Reliabilitas dan Code Coverage Lapisan Klien*
Pengujian otomatis menggunakan `flutter test --no-pub --coverage` dan `MockClient` dijalankan untuk memvalidasi seluruh mekanisme mitigasi kinerja serta fungsionalitas layar antarmuka. Rincian capaian pengujian otomatis disajikan pada **Table V** dan **Fig. 3** (serta visualisasi baris di [`hasil_coverage/index.html`](hasil_coverage/index.html)).

> `Fig. 3.  Grafik capaian Line Coverage lapisan layanan inti dan keseluruhan proyek sebelum dan sesudah penambahan Widget Testing.`

**Table V. Rekapitulasi Kasus Uji Otomatis dan *Line Coverage* Modul Klien**
| Kategori / Berkas Kode Sumber | Kasus Uji | *Pass Rate* | *Lines Hit* (`LH`) | *Lines Found* (`LF`) | *Line Coverage* |
| :--- | :---: | :---: | :---: | :---: | :---: |
| `lib/config/app_config.dart` | 7 | 100% | 39 | 39 | **100,00%** |
| `lib/services/api_service.dart` | 12 | 100% | 137 | 137 | **100,00%** |
| `lib/models/bahan_model.dart` | 2 | 100% | 15 | 15 | **100,00%** |
| `lib/models/krupuk_model.dart` | 2 | 100% | 19 | 19 | **100,00%** |
| `lib/models/penjualan_model.dart` | 2 | 100% | 15 | 15 | **100,00%** |
| **Subtotal Modul Inti (5 Berkas)** | **25** | **100%** | **225** | **225** | **100,00%** |
| Lapisan Layar UI & `main.dart` (9 Berkas) | 6 *(5 layar + 1 smoke)* | 100% | 936 | 1.065 | **87,89%** |
| **Total Keseluruhan Proyek (14 Berkas)** | **31** | **100%** | **1.161** | **1.290** | **90,00%** |

Proses pengujian otomatis tersebut juga berhasil mengidentifikasi dan memperbaiki dua cacat logika pada `ApiService`: (1) blok pengalihan HTTP 302 pada metode `_post` yang sebelumnya tidak pernah tereksekusi (*unreachable code*) akibat syarat `statusCode < 400`, serta status galat `>= 400` yang belum melempar `Exception`; dan (2) metode `invalidateCache` yang sebelumnya menghapus ketiga *cache* sekaligus alih-alih selektif per sheet.

### *4.5 Pembahasan Implikasi Arsitektur bagi Aplikasi Keuangan UMKM*
Berdasarkan hasil pengukuran **Table II** hingga **Table V**, arsitektur *serverless* Google Apps Script dan Google Sheets terbukti layak secara fungsional dan ekonomis untuk aplikasi pencatatan keuangan UMKM (tingkat keberhasilan 100% dan waktu tulis rata-rata ~3,2 s), sejalan dengan temuan Constantine dkk. [1] serta Wijaya dan Hikmawati [2]. Namun, keandalan di tangan pengguna sangat bergantung pada mitigasi di sisi klien: tanpa *in-memory caching*, batas *timeout* ≥ 50 s, dan pembatasan permintaan paralel saat inisialisasi layar, pengalaman pengguna akan terganggu oleh lonjakan latensi *cold start* (14,8 s) dan kegagalan `TimeoutException`.

---

## 5. Kesimpulan
Evaluasi kinerja *serverless backend* Google Apps Script dan Google Sheets pada aplikasi SIKAS Mobile menunjukkan bahwa kondisi *warm* memiliki latensi baca rata-rata **3.297 ms** dan latensi tulis **2.723–3.764 ms**, namun fase *cold start* melonjak hingga **14.840 ms** (**4,50 kali lebih lambat**) dengan **75,2%–93,7%** total waktu terserap pada fase eksekusi skrip dan pengalihan HTTP 302. Selain itu, pola akses paralel 3 *endpoint* secara bersamaan menaikkan latensi rata-rata per permintaan sebesar **+42,8%** (puncak **+83,3%**) akibat kontensi kontainer Google Apps Script, yang menjadi pemicu `TimeoutException` 25 s sebelum optimasi. Penerapan optimasi sisi klien berupa *timeout* 50 s, pemuatan sekuensial, `IndexedStack`, *in-memory cache* 3 menit dengan invalidasi selektif, serta perbaikan penanganan pengalihan HTTP 302 berhasil divalidasi dengan **31/31 kasus uji lulus (100% *Pass Rate*)** dan **100,00% *Line Coverage*** pada lapisan layanan inti (**90,00%** total proyek).

Untuk pengembangan lanjutan, disarankan menerapkan `CacheService` dan operasi *batch* (`getValues()`/`setValues()`) di dalam skrip Google Apps Script, menambahkan penyimpanan lokal persisten (*offline-first* seperti SQLite/Hive) di Flutter agar aplikasi langsung menampilkan data saat *cold start*, serta melakukan *load testing* multi-pengguna terhadap pertumbuhan ribuan baris data pada Google Sheets.

---

## *CRediT authorship contribution statement*
**`[Nama Penulis Pertama]`:** Conceptualisation, Methodology, Software, Validation, Formal analysis, Investigation, Writing – original draft. **`[Nama Penulis Kedua / Pembimbing]`:** Supervision, Methodology, Writing – review & editing, Validation.

## *Declaration of competing interest*
Para penulis menyatakan tidak memiliki kepentingan finansial maupun hubungan pribadi yang dapat memengaruhi hasil penelitian yang dilaporkan dalam artikel ini.

## *Acknowledgments*
Penulis menyampaikan terima kasih kepada Program Studi `[Nama Program Studi]`, `[Nama Universitas / Institusi]` atas dukungan lingkungan pengembangan dan pengujian dalam penyusunan karya ilmiah ini.

## *Data availability*
Seluruh kode sumber aplikasi Flutter, skrip pengujian unit dan *widget*, serta laporan cakupan kode (`lcov.info`) tersedia di dalam repositori proyek (`aplikasi/` dan `penelitian/hasil_coverage/`), dan data pengujian tambahan tersedia dari penulis korespondensi berdasarkan permintaan yang wajar.

## *Declaration of generative AI and AI-assisted technologies in the writing process*
Selama penyusunan naskah dan pembuatan skrip pengujian otomatis, penulis memanfaatkan teknologi kecerdasan buatan generatif untuk membantu penyusunan skrip uji, eksekusi pengukuran latensi, serta penyuntingan kejelasan penulisan. Seluruh hasil pengujian, angka pengukuran, dan isi naskah telah ditinjau, diverifikasi, dan dipertanggungjawabkan sepenuhnya oleh penulis.

---

## References
[1] A. H. Constantine *et al.*, “Pengembangan Sistem Keuangan Menggunakan Google Appscript Studi Kasus Reyu Global Media Kediri,” *JUSTIFY: Jurnal Sistem Informasi Ibrahimy*, vol. 4, no. 2, Jan. 2025.  
[2] S. A. Wijaya and E. Hikmawati, “Comparative performance analysis of data processing technologies: Google App Script and distributed frameworks for varying data volumes,” in *Proc. 2025 IEEE Int. Conf. Artif. Intell. Learn. Optim. (ICoAILO)*, 2025. DOI: 10.1109/ICoAILO66760.2025.11156004.  
[3] L. Wang, M. Li, Y. Zhang, T. Ristenpart, and M. M. Swift, “Peeking behind the curtains of serverless platforms,” in *Proc. 2018 USENIX Annu. Tech. Conf. (USENIX ATC ’18)*, Boston, MA, 2018.  
[4] Flutter Documentation, “Testing Flutter apps: An introduction to unit testing, widget testing & mocking dependencies,” [Online]. Available: https://docs.flutter.dev/testing  
[5] D. Spadini, M. Aniche, M. Bruntink, and A. Bacchelli, “To mock or not to mock? An empirical study on mocking practices,” in *Proc. 2017 IEEE/ACM 14th Int. Conf. Mining Softw. Repositories (MSR)*, 2017, pp. 402–412. DOI: 10.1109/MSR.2017.61.  
[6] M. K. Ayyubi and A. H. Rismayana, “Aplikasi city tour berbasis mobile di Kota Bandung (Studi kasus Syahira Tours),” *Jurnal Nasional Komputasi dan Teknologi Informasi (JNKTI)*, vol. 7, no. 4, Aug. 2024.  
[7] Dart `http` Package, “MockClient class (`package:http/testing.dart`),” [Online]. Available: https://pub.dev/documentation/http/latest/testing/MockClient-class.html  
