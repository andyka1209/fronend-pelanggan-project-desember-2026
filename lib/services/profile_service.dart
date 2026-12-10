// lib/services/profile_service.dart
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config/api_config.dart';
import 'api_service.dart';

// Unggah foto profil ke backend (Cloudinary) lalu simpan URL-nya ke profil.
class ProfileService {
  // Batas 2 MB sama dengan batas multer di backend.
  static const int maxBytes = 2 * 1024 * 1024;

  // Kirim file sebagai multipart field "image" ke /uploads/image?folder=avatars.
  static Future<String> uploadAvatar({
    required Uint8List bytes,
    required String filename,
    required String mimeType,
  }) async {
    if (bytes.isEmpty) {
      throw const ApiException(code: 'EMPTY_FILE', message: 'File foto kosong.');
    }
    if (bytes.length > maxBytes) {
      throw const ApiException(
        code: 'FILE_TOO_LARGE',
        message: 'Ukuran foto maksimal 2 MB.',
      );
    }

    final token = await ApiService.getToken();
    final uri = Uri.parse('${ApiConfig.baseUrl}/uploads/image?folder=avatars');
    final request = http.MultipartRequest('POST', uri)
      ..headers['Accept'] = 'application/json'
      ..fields['folder'] = 'avatars'
      ..files.add(http.MultipartFile.fromBytes(
        'image',
        bytes,
        filename: filename,
        contentType: MediaType.parse(mimeType),
      ));
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    final http.Response response;
    try {
      final streamed = await request.send().timeout(const Duration(seconds: 60));
      response = await http.Response.fromStream(streamed);
    } catch (_) {
      throw const ApiException(
        code: 'NETWORK_ERROR',
        message: 'Failed to upload photo. Check your connection and try again.',
      );
    }

    final data = ApiService.parseResponse(response, '/uploads/image');
    if (data is Map<String, dynamic>) {
      final url = data['url']?.toString() ?? '';
      if (url.isNotEmpty) return url;
    }
    throw const ApiException(
      code: 'UPLOAD_FAILED',
      message: 'The server did not return a photo URL.',
    );
  }
}
