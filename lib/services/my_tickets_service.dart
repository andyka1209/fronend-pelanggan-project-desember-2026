import '../models/my_ticket.dart';
import '../utils/format.dart';
import 'api_service.dart';

class MyTicketsService {
  // Jumlah tiket per status; null bila tidak bisa dihitung.
  static Future<int?> count(String status) async {
    try {
      final data = await ApiService.get('/tickets/my', query: {'status': status, 'limit': 50});
      if (data is! Map<String, dynamic>) return null;
      final pg = data['pagination'];
      final total = data['total'] ?? (pg is Map ? pg['total'] : null);
      if (total != null) return toInt(total);
      final items = data['items'];
      return items is List ? items.length : null;
    } on ApiException {
      return null;
    }
  }

  // status: pending | paid | used | expired | cancelled | null (semua)
  static Future<List<MyTicket>> list({String? status, int page = 1, int limit = 10}) async {
    final data = await ApiService.get('/tickets/my', query: {
      'status': status,
      'page': page,
      'limit': limit,
    });
    final list = data is Map<String, dynamic> ? data['items'] : null;
    return list is List
        ? list.whereType<Map<String, dynamic>>().map(MyTicket.fromJson).toList()
        : <MyTicket>[];
  }
}