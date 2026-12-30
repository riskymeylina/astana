import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'lan_discovery.dart';

/// Konfigurasi global aplikasi yang otomatis mendeteksi server backend tanpa
/// perlu mengubah IP secara manual di kode.
///
/// Mendukung:
/// 1. Flutter Web (otomatis mengikuti origin browser / host server)
/// 2. Android Emulator (`http://10.0.2.2:3000` atau `http://localhost:3000`)
/// 3. HP Fisik via USB (`adb reverse tcp:3000 tcp:3000` -> `http://localhost:3000`)
/// 4. HP Fisik / Laptop di Wi-Fi / Hotspot yang sama (auto-scan subnet LAN)
/// 5. Device beda jaringan internet (URL tunnel manual via menu Server atau `--dart-define`)
class AppConfig {
  AppConfig._();

  static const String _prefCustomServerUrlKey = 'custom_backend_server_url';
  static const String _prefCachedServerUrlKey = 'cached_backend_server_url';
  static const int _backendPort = 3000;
  static const String _buildServerUrl = String.fromEnvironment(
    'PUIMEY_API_BASE_URL',
    defaultValue: '',
  );
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '',
  );
  static const String googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue: '',
  );

  // Kandidat cepat yang selalu berlaku di semua perangkat tanpa hardcode IP LAN
  static const List<String> _fastCandidateUrls = [
    'http://localhost:3000',
    'http://10.0.2.2:3000',
  ];

  static String _serverBaseUrl = 'http://localhost:3000';
  static bool _isConnected = false;
  static Future<bool>? _ongoingRedetect;

  /// Inisialisasi konfigurasi. Dipanggil sekali di [main].
  static Future<void> initialize() async {
    await _detectAndApply(allowLanScan: true);
  }

  static Future<bool> _detectAndApply({required bool allowLanScan}) async {
    if (_buildServerUrl.trim().isNotEmpty) {
      _serverBaseUrl = _cleanUrl(_buildServerUrl);
      _isConnected = await testHealth(_serverBaseUrl);
      debugPrint(
        '[AppConfig] Menggunakan backend dari build: $_serverBaseUrl (aktif: $_isConnected)',
      );
      return _isConnected;
    }

    if (kIsWeb) {
      _serverBaseUrl = _resolveWebBaseUrl();
      _isConnected = await testHealth(_serverBaseUrl);
      debugPrint(
        '[AppConfig] Flutter Web mode: serverBaseUrl = $_serverBaseUrl (aktif: $_isConnected)',
      );
      return _isConnected;
    }

    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {}

    // 1. Cek URL manual (mis. URL tunnel) jika user pernah mengaturnya
    final customUrl = prefs?.getString(_prefCustomServerUrlKey)?.trim();
    if (customUrl != null && customUrl.isNotEmpty) {
      if (await testHealth(customUrl)) {
        _serverBaseUrl = _cleanUrl(customUrl);
        _isConnected = true;
        debugPrint('[AppConfig] Menggunakan Custom URL: $_serverBaseUrl');
        return true;
      }
    }

    // 2. Cek URL hasil auto-detect sebelumnya agar pembukaan aplikasi berikutnya instan
    final cachedUrl = prefs?.getString(_prefCachedServerUrlKey)?.trim();
    if (cachedUrl != null && cachedUrl.isNotEmpty) {
      if (await testHealth(cachedUrl)) {
        _serverBaseUrl = _cleanUrl(cachedUrl);
        _isConnected = true;
        debugPrint('[AppConfig] Menggunakan Cached URL: $_serverBaseUrl');
        return true;
      }
    }

    // 3. Cek paralel kandidat cepat (localhost untuk USB/Desktop & 10.0.2.2 untuk Emulator)
    final fastUrl = await _detectFastCandidateUrl();
    if (fastUrl != null) {
      _serverBaseUrl = _cleanUrl(fastUrl);
      _isConnected = true;
      await _saveCachedUrl(prefs, _serverBaseUrl);
      debugPrint('[AppConfig] Server cepat terdeteksi: $_serverBaseUrl');
      return true;
    }

    // 4. Scan subnet LAN secara otomatis untuk HP fisik / laptop lain di Wi-Fi / Hotspot yang sama
    if (allowLanScan) {
      final lanUrl = await discoverLanServerUrl(
        port: _backendPort,
        verifyHealth: testHealth,
      );
      if (lanUrl != null) {
        _serverBaseUrl = _cleanUrl(lanUrl);
        _isConnected = true;
        await _saveCachedUrl(prefs, _serverBaseUrl);
        debugPrint(
          '[AppConfig] Server LAN ditemukan otomatis: $_serverBaseUrl',
        );
        return true;
      }
    }

    // Fallback default jika backend belum dijalankan saat aplikasi dibuka
    _serverBaseUrl = 'http://localhost:3000';
    _isConnected = false;
    debugPrint(
      '[AppConfig] Belum ada server merespons, fallback ke $_serverBaseUrl',
    );
    return false;
  }

  static const String _productionHost = 'astana.surly.my.id';
  static const String _productionApiBaseUrl = 'https://api-astana.surly.my.id';

  static String _resolveWebBaseUrl() {
    final uri = Uri.base;
    if (uri.host.toLowerCase() == _productionHost) {
      return _productionApiBaseUrl;
    }
    if (uri.scheme == 'http' || uri.scheme == 'https') {
      final host = uri.host.isNotEmpty ? uri.host : 'localhost';
      // Jika web di-serve langsung oleh backend (port 3000) atau reverse proxy / tunnel HTTPS
      if (uri.port == _backendPort ||
          (uri.scheme == 'https' && !uri.hasPort) ||
          (uri.scheme == 'http' && !uri.hasPort)) {
        return _cleanUrl(uri.origin);
      }
      // Jika berjalan di Flutter Web dev server (port acak), arahkan ke port backend pada host yang sama
      return '${uri.scheme}://$host:$_backendPort';
    }
    return 'http://localhost:$_backendPort';
  }

  static Future<void> _saveCachedUrl(
    SharedPreferences? prefs,
    String url,
  ) async {
    try {
      await prefs?.setString(_prefCachedServerUrlKey, url);
    } catch (_) {}
  }

  /// Tes konektivitas /api/health dan pastikan respons JSON milik backend Astana
  static Future<bool> testHealth(String baseUrl) async {
    try {
      final cleaned = _cleanUrl(baseUrl);
      if (cleaned.isEmpty) return false;
      final uri = Uri.parse('$cleaned/api/health');
      final res = await http
          .get(
            uri,
            headers: kIsWeb ? null : const {'bypass-tunnel-reminder': '1'},
          )
          .timeout(const Duration(milliseconds: 1800));
      if (res.statusCode != 200) return false;
      final decoded = jsonDecode(res.body);
      return decoded is Map<String, dynamic> && decoded['message'] is String;
    } catch (_) {
      return false;
    }
  }

  /// Menemukan kandidat cepat pertama yang merespons 200 OK JSON valid
  static Future<String?> _detectFastCandidateUrl() async {
    final completer = Completer<String?>();
    int pending = _fastCandidateUrls.length;

    for (final url in _fastCandidateUrls) {
      testHealth(url)
          .then((isHealthy) {
            if (!completer.isCompleted) {
              if (isHealthy) {
                completer.complete(url);
              } else {
                pending--;
                if (pending <= 0) {
                  completer.complete(null);
                }
              }
            }
          })
          .catchError((_) {
            if (!completer.isCompleted) {
              pending--;
              if (pending <= 0) {
                completer.complete(null);
              }
            }
          });
    }

    return completer.future.timeout(
      const Duration(milliseconds: 2200),
      onTimeout: () => null,
    );
  }

  /// Deteksi ulang server jika belum terhubung atau koneksi terputus
  static Future<bool> redetect({bool force = false}) async {
    if (_ongoingRedetect != null) {
      return _ongoingRedetect!;
    }

    final future = () async {
      if (!force && await testHealth(_serverBaseUrl)) {
        _isConnected = true;
        return true;
      }
      return _detectAndApply(allowLanScan: true);
    }();

    _ongoingRedetect = future;
    try {
      return await future;
    } finally {
      _ongoingRedetect = null;
    }
  }

  /// Bersihkan slash di akhir URL
  static String _cleanUrl(String url) {
    var trimmed = url.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  /// Mengubah server URL secara manual (mis. URL tunnel untuk beda jaringan)
  static Future<bool> setCustomServerUrl(String newUrl) async {
    var normalized = _cleanUrl(newUrl);
    if (normalized.isNotEmpty &&
        !normalized.startsWith('http://') &&
        !normalized.startsWith('https://')) {
      normalized = 'http://$normalized';
    }
    _serverBaseUrl = normalized;
    _isConnected = await testHealth(_serverBaseUrl);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefCustomServerUrlKey, _serverBaseUrl);
      if (_isConnected) {
        await prefs.setString(_prefCachedServerUrlKey, _serverBaseUrl);
      }
    } catch (_) {}
    debugPrint(
      '[AppConfig] Server URL diubah ke: $_serverBaseUrl (aktif: $_isConnected)',
    );
    return _isConnected;
  }

  /// Menghapus URL manual dan kembali menggunakan deteksi otomatis
  static Future<bool> resetToAutoDetect() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefCustomServerUrlKey);
      await prefs.remove(_prefCachedServerUrlKey);
    } catch (_) {}
    return redetect(force: true);
  }

  static bool get isConnected => _isConnected;

  /// URL dasar server backend
  static String get serverBaseUrl => _serverBaseUrl;

  /// URL dasar API autentikasi, contoh: [serverBaseUrl]/api/auth
  static String get authApiBaseUrl => '$_serverBaseUrl/api/auth';

  /// URL dasar API umum, contoh: [serverBaseUrl]/api
  static String get apiBaseUrl => '$_serverBaseUrl/api';
}
