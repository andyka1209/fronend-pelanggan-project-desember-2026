// lib/services/hero_image_service.dart
import 'api_service.dart';

// Foto kartu beranda. Sumbernya backend (GET /hero/images) sehingga admin bisa
// mengganti foto lewat env HERO_IMAGE_URLS tanpa merilis ulang aplikasi.
// Bila backend kosong/gagal, kembalikan daftar kosong: kartu memakai gradasi bawaan.
class HeroImageService {
  static Future<List<String>> fetch() async {
    final List<String> urls;
    try {
      final data = await ApiService.get('/hero/images');
      if (data is! Map<String, dynamic>) return const [];
      final raw = data['images'];
      urls = raw is List
          ? raw.whereType<String>().where((u) => u.startsWith('http')).toList()
          : <String>[];
    } catch (_) {
      return const [];
    }
    return urls;
  }
}
