import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'token_store.dart';

// Error dari backend / jaringan. Layar cukup menampilkan `displayMessage`.
class ApiException implements Exception {
  final String code;
  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;

  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.fieldErrors = const {},
  });

  // Error kolom pertama (kalau ada) lebih jelas daripada pesan umum.
  String get displayMessage =>
      fieldErrors.isNotEmpty ? fieldErrors.values.first : message;

  @override
  String toString() => message;
}

// Satu-satunya tempat yang bicara langsung dengan backend.
class ApiService {
  // Diisi dari main.dart: dipanggil saat token ditolak server.
  static void Function()? onSessionExpired;

  // Token disimpan di penyimpanan terenkripsi, bukan shared_preferences.
  static Future<String?> getToken() => TokenStore.read(ApiConfig.tokenKey);

  static Future<void> saveToken(String token) =>
      TokenStore.write(ApiConfig.tokenKey, token);

  static Future<void> clearToken() => TokenStore.delete(ApiConfig.tokenKey);

  static Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send('GET', path, query: query);

  static Future<dynamic> post(String path, {Map<String, dynamic>? body}) =>
      _send('POST', path, body: body);

  static Future<dynamic> patch(String path, {Map<String, dynamic>? body}) =>
      _send('PATCH', path, body: body);

  // Alur: susun alamat -> pasang header (+token) -> kirim -> olah jawaban.
  static Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
  }) async {
    final uri = _buildUri(path, query);
    final headers = await _headers();
    final encoded = body == null ? null : jsonEncode(body);

    try {
      final http.Response res;
      if (method == 'POST') {
        res = await http
            .post(uri, headers: headers, body: encoded)
            .timeout(ApiConfig.timeout);
      } else if (method == 'PATCH') {
        res = await http
            .patch(uri, headers: headers, body: encoded)
            .timeout(ApiConfig.timeout);
      } else {
        res = await http.get(uri, headers: headers).timeout(ApiConfig.timeout);
      }
      return _handleResponse(res, path);
    } on TimeoutException {
      throw const ApiException(
        code: 'NETWORK_TIMEOUT',
        message: 'Connection timed out. Check your network and try again.',
      );
    } on http.ClientException {
      throw const ApiException(
        code: 'NETWORK_ERROR',
        message: 'Unable to connect to the server.',
      );
    }
  }

  // Parameter kosong/null dibuang agar tidak ikut terkirim.
  static Uri _buildUri(String path, Map<String, dynamic>? query) {
    final params = <String, String>{};
    query?.forEach((key, value) {
      if (value != null && value.toString().isNotEmpty) {
        params[key] = value.toString();
      }
    });
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    return params.isEmpty ? uri : uri.replace(queryParameters: params);
  }

  static Future<Map<String, String>> _headers() async {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    final token = await getToken();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  // Backend selalu membalas {success, message, data}.
  // Sukses -> kembalikan `data`. Gagal -> lempar ApiException.
  static dynamic _handleResponse(http.Response res, String path) {
    dynamic body;
    try {
      body = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      body = null;
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (body is Map<String, dynamic> && body.containsKey('data')) {
        return body['data'];
      }
      return body;
    }

    var code = 'UNKNOWN';
    var message = 'Something went wrong. Please try again.';
    var fieldErrors = <String, String>{};

    if (body is Map<String, dynamic>) {
      final error = body['error'];
      if (error is Map<String, dynamic>) {
        code = (error['code'] as String?) ?? code;
        fieldErrors = _readFieldErrors(error['details']);
      }
      message = (body['message'] as String?) ?? message;
    }
    message = _localMessages[code] ?? message;

    // Token dicabut / kedaluwarsa -> paksa kembali ke login.
    // Login & register dikecualikan: salah password bukan sesi berakhir.
    final isAuthForm = path == '/auth/login' || path == '/auth/register';
    if (_sessionCodes.contains(code) && !isAuthForm) {
      onSessionExpired?.call();
    }

    throw ApiException(
      code: code,
      message: message,
      statusCode: res.statusCode,
      fieldErrors: fieldErrors,
    );
  }

  // Dipakai unggah foto (multipart) yang tidak lewat _send.
  // Aturannya sama persis dengan _handleResponse.
  static dynamic parseResponse(http.Response res, String path) =>
      _handleResponse(res, path);

  // Detail validasi berbentuk [{path: 'email', message: '...'}].
  static Map<String, String> _readFieldErrors(dynamic details) {
    final result = <String, String>{};
    if (details is List) {
      for (final item in details) {
        if (item is Map<String, dynamic>) {
          final path = item['path'];
          final msg = item['message'];
          if (path is String && msg is String && !result.containsKey(path)) {
            result[path] = msg;
          }
        }
      }
    }
    return result;
  }

  static const _sessionCodes = ['TOKEN_REVOKED', 'UNAUTHORIZED'];

  // Sebagian pesan backend berbahasa Inggris -> kita ganti ke Indonesia.
  static const _localMessages = {
    'INVALID_CREDENTIALS': 'Incorrect email or password',
    'EMAIL_EXISTS': 'Email is already registered. Please sign in.',
    'ACCOUNT_INACTIVE': 'Account is inactive. Contact the pool manager.',
    'TOKEN_REVOKED': 'Session ended. Please sign in again.',
    'UNAUTHORIZED': 'Session ended. Please sign in again.',
    'FORBIDDEN': 'You do not have access to this action',
    'RATE_LIMITED': 'Too many attempts. Please try again later.',
    // Midtrans payment: clear messages for customers, technical details stay in the server.
    'MIDTRANS_CONFIG_MISSING':
        'Online payment is not configured on the server. Contact the pool manager.',
    'MIDTRANS_ERROR':
        'Failed to open the payment page. Please try again in a moment.',
  };
}
