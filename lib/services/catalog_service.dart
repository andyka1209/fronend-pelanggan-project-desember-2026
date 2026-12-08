import '../models/catalog_models.dart';
import 'api_service.dart';

class CatalogService {
  // Semua list backend berbentuk { items: [...], pagination: {...} }.
  static List<Map<String, dynamic>> _items(dynamic data) {
    final list = data is Map<String, dynamic> ? data['items'] : null;
    return list is List ? list.whereType<Map<String, dynamic>>().toList() : <Map<String, dynamic>>[];
  }

  static Future<List<CategoryItem>> categories() async {
    final data = await ApiService.get('/catalog/categories',
        query: {'type': 'ticket', 'sort': 'name', 'limit': 20});
    return _items(data).map(CategoryItem.fromJson).toList();
  }

  // sort yang diizinkan backend: name, price, createdAt (awali '-' untuk menurun).
  static Future<List<TicketItem>> tickets({
    String? search,
    String? categoryId,
    double? minPrice,
    double? maxPrice,
    String sort = '-createdAt',
    String? validOn, // YYYY-MM-DD: hanya tiket yang berlaku pada tanggal itu
    int page = 1,
    int limit = 10,
  }) async {
    final data = await ApiService.get('/catalog/tickets', query: {
      'search': search,
      'categoryId': categoryId,
      'minPrice': minPrice,
      'maxPrice': maxPrice,
      'sort': sort,
      'validOn': validOn,
      'page': page,
      'limit': limit,
    });
    return _items(data).map(TicketItem.fromJson).toList();
  }

  // Sesi yang masih punya sisa kuota pada tanggal tertentu.
  static Future<List<ScheduleItem>> schedules({String? date, int limit = 20}) async {
    final data = await ApiService.get('/catalog/schedules', query: {
      'date': date,
      'available': 'true',
      'sort': 'startTime',
      'limit': limit,
    });
    return _items(data).map(ScheduleItem.fromJson).toList();
  }
}