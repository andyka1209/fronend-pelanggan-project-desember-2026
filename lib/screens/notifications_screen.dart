import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../models/app_notification.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../widgets/app_widgets.dart';
import '../widgets/motion.dart';
import '../widgets/top_bar.dart';
import 'order_screen.dart';

class NotificationsScreen extends StatefulWidget {
  final ValueChanged<int> onGoTab;
  const NotificationsScreen({super.key, required this.onGoTab});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const _limit = 20;
  final _scroll = ScrollController();
  final _items = <AppNotification>[];
  int _page = 1, _req = 0;
  bool _loading = true, _loadingMore = false, _hasMore = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load(reset: true);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool reset = false}) async {
    final id = ++_req;
    if (reset) {
      _page = 1;
      _hasMore = true;
    }
    setState(() {
      if (reset) {
        _loading = true;
        _error = null;
      } else {
        _loadingMore = true;
      }
    });
    try {
      final (data, unread) = await NotificationService.list(page: _page, limit: _limit);
      if (!mounted || id != _req) return;
      NotificationService.unread.value = unread;
      setState(() {
        if (reset) _items.clear();
        _items.addAll(data);
        _hasMore = data.length == _limit;
      });
    } on ApiException catch (e) {
      if (!mounted || id != _req) return;
      if (reset) {
        setState(() {
          _items.clear();
          _error = e.displayMessage;
        });
      } else {
        _page--;
        showSnack(context, e.displayMessage, error: true);
      }
    } finally {
      if (mounted && id == _req) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final p = _scroll.position;
    if (p.pixels > p.maxScrollExtent - 320 && _hasMore && !_loading && !_loadingMore) {
      _page++;
      _load();
    }
  }

  Future<void> _markAll() async {
    if (!_items.any((n) => n.unread)) return;
    try {
      await NotificationService.markAllRead();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.displayMessage, error: true);
      return;
    }
    if (!mounted) return;
    final now = DateTime.now();
    setState(() {
      for (final n in _items) {
        n.readAt ??= now;
      }
    });
    NotificationService.unread.value = 0;
  }

  Future<void> _tap(AppNotification n) async {
    if (n.unread) {
      setState(() => n.readAt = DateTime.now());
      final cur = NotificationService.unread.value;
      NotificationService.unread.value = cur > 0 ? cur - 1 : 0;
      NotificationService.markRead(n.id).catchError((_) {}); // sudah dibaca di tempat lain: abaikan
    }
    final orderId = n.data['orderId']?.toString() ?? '';
    if (orderId.isNotEmpty) {
      await Navigator.of(context).push(smoothRoute<void>(OrderScreen(orderId: orderId)));
      return;
    }
    final go = widget.onGoTab;
    if (n.type == 'pool_booking') {
      Navigator.of(context).pop();
      go(2);
    } else if (n.type == 'ticket') {
      Navigator.of(context).pop();
      go(3);
    }
  }

  String _group(DateTime d) {
    final n = DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final diff = today.difference(DateTime(d.year, d.month, d.day)).inDays;
    if (diff <= 0) return 'Hari ini';
    if (diff == 1) return 'Kemarin';
    return 'Sebelumnya';
  }

  // Daftar bercampur: String = judul grup, AppNotification = item.
  List<Object> _entries() {
    final out = <Object>[];
    String? last;
    for (final n in _items) {
      final g = _group(n.createdAt);
      if (g != last) {
        out.add(g);
        last = g;
      }
      out.add(n);
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.mist,
      body: PageBackground(
        child: SafeArea(
          child: Column(
            children: [
              PageTopBar(
                title: 'Notifikasi',
                trailing: ValueListenableBuilder<int>(
                  valueListenable: NotificationService.unread,
                  builder: (_, n, __) => AnimatedOpacity(
                    duration: const Duration(milliseconds: 250),
                    opacity: n > 0 ? 1 : 0,
                    child: TextButton(onPressed: n > 0 ? _markAll : null, child: const Text('Tandai semua')),
                  ),
                ),
              ),
              Expanded(child: _body()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        children: [
          for (var i = 0; i < 5; i++)
            const Padding(padding: EdgeInsets.only(bottom: 12), child: Skeleton(height: 86, radius: 22)),
        ],
      );
    }
    if (_error != null) {
      return StateMessage(
        icon: Icons.wifi_off_rounded,
        title: 'Gagal memuat notifikasi',
        message: _error,
        actionLabel: 'Coba lagi',
        onAction: () => _load(reset: true),
      );
    }
    if (_items.isEmpty) {
      return const StateMessage(
        icon: Icons.notifications_none_rounded,
        title: 'Belum ada notifikasi',
        message: 'Kabar pesanan, pembayaran, dan sewa kolam akan muncul di sini.',
      );
    }
    final entries = _entries();
    return RefreshIndicator(
      color: AppColors.pool,
      onRefresh: () => _load(reset: true),
      child: ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
        itemCount: entries.length + (_loadingMore ? 1 : 0),
        itemBuilder: (_, i) {
          if (i >= entries.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.4)),
              ),
            );
          }
          final e = entries[i];
          if (e is String) {
            return Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 10),
              child: Text(e,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 0.3, color: AppColors.textSecondary)),
            );
          }
          final n = e as AppNotification;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FadeSlideIn(
              key: ValueKey(n.id),
              index: i % 8,
              distance: 16,
              child: _NotifTile(n: n, onTap: () => _tap(n)),
            ),
          );
        },
      ),
    );
  }
}

class _NotifTile extends StatelessWidget {
  final AppNotification n;
  final VoidCallback onTap;
  const _NotifTile({required this.n, required this.onTap});

  (IconData, Color, Color) get _style {
    switch (n.type) {
      case 'order':
        return (Icons.receipt_long_rounded, AppColors.pool, AppColors.foam);
      case 'payment':
        return (Icons.payments_rounded, AppColors.success, AppColors.successSoft);
      case 'ticket':
        return (Icons.local_activity_rounded, AppColors.deep, AppColors.foam);
      case 'pool_booking':
        return (Icons.pool_rounded, AppColors.pool, AppColors.foam);
      default:
        return (Icons.notifications_rounded, AppColors.neutral, AppColors.neutralSoft);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (icon, fg, bg) = _style;
    return Pressable(
      onTap: onTap,
      scale: 0.98,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: n.unread ? Colors.white : Colors.white.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: n.unread ? AppColors.pool.withValues(alpha: 0.35) : AppColors.line),
          boxShadow: n.unread ? AppColors.softShadow : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: fg, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(n.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: n.unread ? FontWeight.w800 : FontWeight.w600,
                              color: AppColors.ink,
                            )),
                      ),
                      const SizedBox(width: 8),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: n.unread
                            ? Container(
                                key: const ValueKey('dot'),
                                width: 9,
                                height: 9,
                                decoration: const BoxDecoration(color: AppColors.pool, shape: BoxShape.circle),
                              )
                            : const SizedBox(key: ValueKey('none'), width: 9),
                      ),
                    ],
                  ),
                  if (n.body.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(n.body,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.textSecondary)),
                  ],
                  const SizedBox(height: 6),
                  Text(timeAgo(n.createdAt),
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}