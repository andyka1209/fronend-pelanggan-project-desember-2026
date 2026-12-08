import 'dart:async';

import 'package:flutter/foundation.dart' show ValueNotifier;

import '../models/app_notification.dart';
import '../utils/format.dart';
import 'api_service.dart';

class NotificationService {
  // Jumlah belum dibaca; didengarkan oleh lencana di bel Beranda & menu Profil.
  static final ValueNotifier<int> unread = ValueNotifier<int>(0);
  static Timer? _timer;

  static Future<void> refreshUnread() async {
    try {
      final data = await ApiService.get('/notifications/unread-count');
      unread.value = data is Map<String, dynamic> ? toInt(data['unread']) : 0;
    } catch (_) {
      // gagal sesaat tidak perlu mengganggu pengguna
    }
  }

  static void startPolling() {
    _timer?.cancel();
    refreshUnread();
    _timer = Timer.periodic(const Duration(seconds: 45), (_) => refreshUnread());
  }

  static void stopPolling() {
    _timer?.cancel();
    _timer = null;
    unread.value = 0;
  }

  // Mengembalikan (daftar, jumlah belum dibaca).
  static Future<(List<AppNotification>, int)> list({int page = 1, int limit = 20}) async {
    final data = await ApiService.get('/notifications', query: {'page': page, 'limit': limit});
    final map = data is Map<String, dynamic> ? data : <String, dynamic>{};
    final raw = map['items'];
    final items = raw is List
        ? raw.whereType<Map<String, dynamic>>().map(AppNotification.fromJson).toList()
        : <AppNotification>[];
    return (items, toInt(map['unread']));
  }

  static Future<void> markRead(String id) async {
    await ApiService.post('/notifications/$id/read', body: {});
  }

  static Future<void> markAllRead() async {
    await ApiService.post('/notifications/read-all', body: {});
  }
}