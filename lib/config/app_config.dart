import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppConfig {
  static const String _prefApiBaseUrl = 'cakrawala_api_base_url';

  /// Default URL backend PHP MySQLi:
  /// - Android Emulator menggunakan 10.0.2.2 untuk mengakses localhost PC.
  /// - Web / Desktop menggunakan localhost.
  static String get defaultApiBaseUrl {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2/marketing_ticketing';
    }
    return 'http://localhost/marketing_ticketing';
  }

  static String _currentBaseUrl = defaultApiBaseUrl;

  static String get apiBaseUrl => _currentBaseUrl;

  static String get adminDashboardUrl => '$_currentBaseUrl/admin/index.php';

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefApiBaseUrl);
    if (saved != null && saved.trim().isNotEmpty) {
      _currentBaseUrl = _normalize(saved);
    } else {
      _currentBaseUrl = defaultApiBaseUrl;
    }
  }

  static Future<void> setApiBaseUrl(String url) async {
    final normalized = _normalize(url);
    _currentBaseUrl = normalized;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefApiBaseUrl, normalized);
  }

  static String _normalize(String url) {
    var clean = url.trim();
    while (clean.endsWith('/')) {
      clean = clean.substring(0, clean.length - 1);
    }
    return clean;
  }
}
