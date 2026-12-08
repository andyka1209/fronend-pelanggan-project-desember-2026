import '../models/pool_booking.dart';
import 'api_service.dart';

// Pengajuan sewa kolam milik pelanggan (backend: /pool-bookings).
class PoolService {
  static List<PoolBooking> _items(dynamic data) {
    final list = data is Map<String, dynamic> ? data['items'] : null;
    return list is List
        ? list.whereType<Map<String, dynamic>>().map(PoolBooking.fromJson).toList()
        : <PoolBooking>[];
  }

  // Pengajuan menahan kuota sampai ditolak atau batas waktu habis.
  static Future<void> request({
    required String scheduleId,
    required int participants,
    String? notes,
  }) async {
    await ApiService.post('/pool-bookings', body: {
      'scheduleId': scheduleId,
      'participantCount': participants,
      'notes': notes,
    });
  }

  // Hanya pengajuan yang masih menunggu persetujuan yang bisa dibatalkan.
  static Future<void> cancel(String id) async {
    await ApiService.post('/pool-bookings/$id/cancel', body: {});
  }

  static Future<List<PoolBooking>> list({int page = 1, int limit = 20}) async {
    final data = await ApiService.get('/pool-bookings', query: {
      'page': page,
      'limit': limit,
    });
    return _items(data);
  }
}