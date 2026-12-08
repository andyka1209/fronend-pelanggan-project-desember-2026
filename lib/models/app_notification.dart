import '../utils/format.dart';

class AppNotification {
  final String id, type, title, body, referenceId;
  final Map<String, dynamic> data;
  DateTime? readAt; // diubah lokal saat ditandai dibaca
  final DateTime createdAt;

  AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.referenceId,
    required this.data,
    required this.readAt,
    required this.createdAt,
  });

  bool get unread => readAt == null;

  factory AppNotification.fromJson(Map<String, dynamic> j) {
    final d = j['data'];
    return AppNotification(
      id: str(j['id']),
      type: str(j['type'], 'system'),
      title: str(j['title']),
      body: str(j['body']),
      referenceId: str(j['referenceId']),
      data: d is Map ? Map<String, dynamic>.from(d) : const <String, dynamic>{},
      readAt: DateTime.tryParse(str(j['readAt']))?.toLocal(),
      createdAt: DateTime.tryParse(str(j['createdAt']))?.toLocal() ?? DateTime.now(),
    );
  }
}

String timeAgo(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'Baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  if (diff.inDays < 7) return '${diff.inDays} hari lalu';
  return Fmt.dateLong(d.toIso8601String());
}