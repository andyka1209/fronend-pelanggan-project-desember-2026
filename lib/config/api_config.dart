// lib/config/api_config.dart
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class ApiConfig {
  // Base URL bisa diganti tanpa mengubah kode:
  //   flutter run -d chrome --dart-define=API_BASE_URL=https://api.swimease.id/api
  //   flutter build web --release --dart-define=API_BASE_URL=https://api.swimease.id/api
  // Bila tidak diisi: lokal (localhost:5000) untuk web/desktop, 10.0.2.2 (HP emulator Android).
  static const String _override = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    // 10.0.2.2 = localhost komputer saat dilihat dari emulator Android.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5000/api';
    }
    return 'http://localhost:5000/api';
  }

  // Port Flutter Web Customer
  static const int webPort = 5501;

  // Timeout request API
  static const Duration timeout = Duration(seconds: 20);

  // Key penyimpanan token login
  static const String tokenKey = 'customer_access_token';

  // Zona waktu backend (APP_TIMEZONE, default Asia/Jakarta = +07:00).
  static const String utcOffset = '+07:00';
}
