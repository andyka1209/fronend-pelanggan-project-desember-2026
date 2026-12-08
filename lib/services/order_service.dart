import '../config/api_config.dart';
import '../models/order_models.dart';
import 'api_service.dart';

class OrderService {
  static Map<String, dynamic> _map(dynamic d) => d is Map<String, dynamic> ? d : <String, dynamic>{};

  // Membuat pesanan + menahan kuota. Respons: { order, payment, booking }.
  static Future<OrderModel> create({
    required String ticketId,
    required String scheduleId,
    required String visitDate, // ISO-8601 DENGAN offset, mis. 2026-12-07T06:00:00+07:00
    required int quantity,
  }) async {
    final data = await ApiService.post('/orders', body: {
      'itemKind': 'ticket',
      'itemId': ticketId,
      'scheduleId': scheduleId,
      'visitDate': visitDate,
      'quantity': quantity,
    });
    return OrderModel.fromJson(_map(_map(data)['order']));
  }

  // Tanggal kunjungan = tanggal sesi + jam mulai + offset zona backend.
  // Jangan pakai DateTime.now(): backend menentukan hari kunjungan di Asia/Jakarta.
  static String visitDateIso(String scheduleDate, String startTime) {
    final jam = startTime.length >= 5 ? startTime.substring(0, 5) : startTime;
    return '${scheduleDate}T$jam:00${ApiConfig.utcOffset}';
  }

  // Token Snap Midtrans; kalau token lama masih berlaku, backend memakainya lagi.
  static Future<PaymentToken> paymentToken(String orderId) async {
    final data = await ApiService.post('/orders/$orderId/payment-token');
    return PaymentToken.fromJson(_map(data));
  }

  // Detail pesanan + tiket terbit + struk.
  static Future<OrderModel> get(String orderId) async {
    final data = await ApiService.get('/orders/$orderId');
    return OrderModel.fromJson(_map(data));
  }

  static Future<void> cancel(String orderId) async {
    await ApiService.post('/orders/$orderId/cancel', body: {});
  }
}