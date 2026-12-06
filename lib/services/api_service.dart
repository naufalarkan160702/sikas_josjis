import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/krupuk_model.dart';
import '../models/penjualan_model.dart';
import '../models/bahan_model.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal({
    http.Client? client,
    Duration requestTimeout = const Duration(seconds: 50),
    Duration redirectTimeout = const Duration(seconds: 35),
  })  : _client = client ?? http.Client(),
        _requestTimeout = requestTimeout,
        _redirectTimeout = redirectTimeout;

  /// Konstruktor terpisah untuk keperluan Unit Testing / HTTP Mocking
  factory ApiService.withClient(
    http.Client client, {
    Duration requestTimeout = const Duration(seconds: 50),
    Duration redirectTimeout = const Duration(seconds: 35),
  }) {
    return ApiService._internal(
      client: client,
      requestTimeout: requestTimeout,
      redirectTimeout: redirectTimeout,
    );
  }

  http.Client _client;
  final Duration _requestTimeout;
  final Duration _redirectTimeout;

  /// Mengganti HTTP Client pada singleton (untuk Widget/Integration Testing)
  void setClientForTesting(http.Client client) {
    _client = client;
    invalidateCache();
  }

  // In-memory Cache
  List<Krupuk>? _cachedKrupuk;
  DateTime? _cachedKrupukTime;

  List<Penjualan>? _cachedPenjualan;
  DateTime? _cachedPenjualanTime;

  List<BahanBaku>? _cachedBahan;
  DateTime? _cachedBahanTime;

  // Durasi cache 3 menit untuk meminimalkan beban Google Apps Script
  static const Duration _cacheDuration = Duration(minutes: 3);

  void invalidateCache({bool? krupuk, bool? penjualan, bool? bahan}) {
    final invalidateAll = krupuk == null && penjualan == null && bahan == null;
    if (invalidateAll || krupuk == true) {
      _cachedKrupuk = null;
      _cachedKrupukTime = null;
    }
    if (invalidateAll || penjualan == true) {
      _cachedPenjualan = null;
      _cachedPenjualanTime = null;
    }
    if (invalidateAll || bahan == true) {
      _cachedBahan = null;
      _cachedBahanTime = null;
    }
  }

  String _getValidatedBaseUrl() {
    final baseUrl = AppConfig.webAppUrl.trim();
    if (baseUrl.isEmpty) {
      throw Exception(
          'URL Web App Google Apps Script belum disetting. Silakan buka menu Pengaturan (ikon gerigi).');
    }
    return baseUrl;
  }

  Never _handleRequestError(Object error, {required String timeoutMessage, required String fallbackPrefix}) {
    if (error.toString().contains('TimeoutException')) {
      throw Exception(timeoutMessage);
    }
    if (error is Exception) {
      throw error;
    }
    throw Exception('$fallbackPrefix: $error');
  }

  // Helper method untuk GET request dengan batas waktu yang lebih toleran (50 detik)
  Future<String> _get(String action) async {
    final baseUrl = _getValidatedBaseUrl();
    final uri = Uri.parse(baseUrl).replace(queryParameters: {'action': action});

    try {
      final response = await _client.get(uri).timeout(_requestTimeout);

      if (response.statusCode >= 200 && response.statusCode < 400) {
        return response.body;
      }
      throw Exception('Server mengembalikan kode status: ${response.statusCode}');
    } catch (e) {
      _handleRequestError(
        e,
        timeoutMessage:
            'Koneksi waktu habis (Timeout). Server Google Apps Script sedang warming up atau jaringan lambat. Silakan coba lagi.',
        fallbackPrefix: 'Gagal menghubungi server',
      );
    }
  }

  // Helper method untuk POST request (Cross-platform Android, iOS, Web, Desktop)
  Future<String> _post(Map<String, String> params) async {
    final baseUrl = _getValidatedBaseUrl();
    final uri = Uri.parse(baseUrl);

    try {
      final response = await _client
          .post(uri, body: params)
          .timeout(_requestTimeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return response.body;
      } else if (response.statusCode == 301 ||
          response.statusCode == 302 ||
          response.statusCode == 303) {
        final redirectUrl = response.headers['location'];
        if (redirectUrl != null && redirectUrl.isNotEmpty) {
          final redirResp = await _client
              .get(Uri.parse(redirectUrl))
              .timeout(_redirectTimeout);
          if (redirResp.statusCode >= 200 && redirResp.statusCode < 400) {
            return redirResp.body;
          }
          throw Exception('Server mengembalikan kode status: ${redirResp.statusCode}');
        }
        return response.body;
      }
      throw Exception('Server mengembalikan kode status: ${response.statusCode}');
    } catch (e) {
      _handleRequestError(
        e,
        timeoutMessage: 'Koneksi waktu habis saat menyimpan data. Silakan coba lagi.',
        fallbackPrefix: 'Gagal mengirim data ke server',
      );
    }
  }

  // ==========================================
  // 1. DATA MASTER KERUPUK (data_krupuk)
  // ==========================================
  Future<List<Krupuk>> fetchKrupuk({bool forceRefresh = false}) async {
    if (!forceRefresh &&
        _cachedKrupuk != null &&
        _cachedKrupukTime != null &&
        DateTime.now().difference(_cachedKrupukTime!) < _cacheDuration) {
      return _cachedKrupuk!;
    }

    final jsonString = await _get('read_krupuk');
    try {
      final decoded = jsonDecode(jsonString);
      if (decoded is List) {
        final list = decoded
            .map((item) => Krupuk.fromJson(item as Map<String, dynamic>))
            .toList();
        _cachedKrupuk = list;
        _cachedKrupukTime = DateTime.now();
        return list;
      }
      return [];
    } catch (e) {
      if (jsonString.contains('Action GET')) {
        throw Exception('Action read_krupuk tidak dikenali oleh Google Apps Script.');
      }
      throw Exception('Format data respon tidak valid: $jsonString');
    }
  }

  Future<String> insertKrupuk({
    required String namaKrupuk,
    required double harga,
    required String deskripsi,
  }) async {
    final params = {
      'action': 'insert_krupuk',
      'nama_krupuk': namaKrupuk,
      'harga': harga.toInt().toString(),
      'deskripsi': deskripsi,
    };
    final res = await _post(params);
    invalidateCache(krupuk: true);
    return res;
  }

  Future<String> updateKrupuk({
    required String idKrupuk,
    required String namaKrupuk,
    required double harga,
    required String deskripsi,
  }) async {
    final params = {
      'action': 'update_krupuk',
      'id_krupuk': idKrupuk,
      'nama_krupuk': namaKrupuk,
      'harga': harga.toInt().toString(),
      'deskripsi': deskripsi,
    };
    final res = await _post(params);
    invalidateCache(krupuk: true);
    return res;
  }

  // ==========================================
  // 2. KAS MASUK / PENJUALAN (penjualan_kerupuk)
  // ==========================================
  Future<List<Penjualan>> fetchPenjualan({bool forceRefresh = false}) async {
    if (!forceRefresh &&
        _cachedPenjualan != null &&
        _cachedPenjualanTime != null &&
        DateTime.now().difference(_cachedPenjualanTime!) < _cacheDuration) {
      return _cachedPenjualan!;
    }

    final jsonString = await _get('read_penjualan');
    try {
      final decoded = jsonDecode(jsonString);
      if (decoded is List) {
        final list = decoded
            .map((item) => Penjualan.fromJson(item as Map<String, dynamic>))
            .toList();
        _cachedPenjualan = list;
        _cachedPenjualanTime = DateTime.now();
        return list;
      }
      return [];
    } catch (e) {
      if (jsonString.contains('Action GET')) {
        throw Exception('Action read_penjualan tidak dikenali oleh Google Apps Script.');
      }
      throw Exception('Format data respon tidak valid: $jsonString');
    }
  }

  Future<String> insertPenjualan({
    required String idDataKrupuk,
    required int jumlahDijual,
    required double totalPenjualan,
  }) async {
    final params = {
      'action': 'insert_penjualan',
      'id_data_krupuk': idDataKrupuk,
      'jumlah_dijual': jumlahDijual.toString(),
      'total_penjualan': totalPenjualan.toInt().toString(),
    };
    final res = await _post(params);
    invalidateCache(penjualan: true);
    return res;
  }

  // ==========================================
  // 3. KAS KELUAR / BELANJA BAHAN (belanja_bahan_baku)
  // ==========================================
  Future<List<BahanBaku>> fetchBahan({bool forceRefresh = false}) async {
    if (!forceRefresh &&
        _cachedBahan != null &&
        _cachedBahanTime != null &&
        DateTime.now().difference(_cachedBahanTime!) < _cacheDuration) {
      return _cachedBahan!;
    }

    final jsonString = await _get('read_bahan');
    try {
      final decoded = jsonDecode(jsonString);
      if (decoded is List) {
        final list = decoded
            .map((item) => BahanBaku.fromJson(item as Map<String, dynamic>))
            .toList();
        _cachedBahan = list;
        _cachedBahanTime = DateTime.now();
        return list;
      }
      return [];
    } catch (e) {
      if (jsonString.contains('Action GET')) {
        throw Exception('Action read_bahan tidak dikenali oleh Google Apps Script.');
      }
      throw Exception('Format data respon tidak valid: $jsonString');
    }
  }

  Future<String> insertBahan({
    required String namaBahan,
    required String kuantitas,
    required double totalBiaya,
  }) async {
    final params = {
      'action': 'insert_bahan',
      'nama_bahan': namaBahan,
      'kuantitas': kuantitas,
      'total_biaya': totalBiaya.toInt().toString(),
    };
    final res = await _post(params);
    invalidateCache(bahan: true);
    return res;
  }

  // ==========================================
  // 4. LOGIKA DELETE (Dinamis untuk semua sheet)
  // ==========================================
  Future<String> deleteRecord({
    required String sheetName,
    required String id,
  }) async {
    final params = {
      'action': 'delete',
      'sheet_name': sheetName,
      'id': id,
    };
    final res = await _post(params);
    if (sheetName.contains('krupuk')) {
      invalidateCache(krupuk: true);
    } else if (sheetName.contains('penjualan')) {
      invalidateCache(penjualan: true);
    } else if (sheetName.contains('bahan')) {
      invalidateCache(bahan: true);
    } else {
      invalidateCache();
    }
    return res;
  }
}
