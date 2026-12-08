import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../models/my_ticket.dart';
import '../services/api_service.dart';
import '../services/my_tickets_service.dart';
import '../widgets/app_widgets.dart';
import '../widgets/motion.dart';
import '../widgets/pill_chip.dart';
import '../widgets/ticket_pass.dart';
import 'order_screen.dart';
import 'ticket_pass_screen.dart';

class MyTicketsScreen extends StatefulWidget {
  final ValueChanged<int> onGoTab;
  final Listenable refresh; // dibunyikan shell tiap tab ini dibuka
  const MyTicketsScreen({super.key, required this.onGoTab, required this.refresh});

  @override
  State<MyTicketsScreen> createState() => _MyTicketsScreenState();
}

class _MyTicketsScreenState extends State<MyTicketsScreen> {
  static const _filters = <(String, String?)>[
    ('Aktif', 'paid'),
    ('Menunggu', 'pending'),
    ('Terpakai', 'used'),
    ('Kedaluwarsa', 'expired'),
    ('Dibatalkan', 'cancelled'),
    ('Semua', null),
  ];
  static const _limit = 10;

  final _scroll = ScrollController();
  final _items = <MyTicket>[];
  int _filter = 0, _page = 1, _req = 0;
  bool _loading = true, _loadingMore = false, _hasMore = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    widget.refresh.addListener(_onTick);
    _load(reset: true);
  }

  @override
  void dispose() {
    widget.refresh.removeListener(_onTick);
    _scroll.dispose();
    super.dispose();
  }

  void _onTick() => _load(reset: true, silent: true);

  // silent: muat ulang tanpa mengosongkan daftar yang sedang tampil.
  Future<void> _load({bool reset = false, bool silent = false}) async {
    final id = ++_req;
    if (reset) {
      _page = 1;
      _hasMore = true;
    }
    setState(() {
      if (reset) {
        if (!silent || _items.isEmpty) _loading = true;
        _error = null;
      } else {
        _loadingMore = true;
      }
    });
    try {
      final data = await MyTicketsService.list(status: _filters[_filter].$2, page: _page, limit: _limit);
      if (!mounted || id != _req) return;
      setState(() {
        if (reset) _items.clear();
        _items.addAll(data);
        _hasMore = data.length == _limit;
      });
    } on ApiException catch (e) {
      if (!mounted || id != _req) return;
      if (reset) {
        if (!silent || _items.isEmpty) {
          setState(() {
            _items.clear();
            _error = e.displayMessage;
          });
        }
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

  Future<void> _copy(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) showSnack(context, 'Kode tiket disalin');
  }

  Future<void> _open(MyTicket t, {bool order = false}) async {
    final goOrder = t.orderId != null && (order || t.isPending);
    final route = goOrder
        ? smoothRoute<void>(OrderScreen(orderId: t.orderId!))
        : smoothRoute<void>(TicketPassScreen(ticket: t));
    await Navigator.of(context).push(route);
    if (mounted) _load(reset: true, silent: true);
  }

  String get _emptyTitle {
    switch (_filters[_filter].$2) {
      case 'paid':
        return 'Belum ada tiket aktif';
      case 'pending':
        return 'Tidak ada pesanan menunggu bayar';
      case 'used':
        return 'Belum ada tiket yang dipakai';
      case 'expired':
        return 'Tidak ada tiket kedaluwarsa';
      case 'cancelled':
        return 'Tidak ada pesanan dibatalkan';
      default:
        return 'Belum ada riwayat';
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageBackground(
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: FadeSlideIn(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tiket Saya',
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.ink)),
                    SizedBox(height: 2),
                    Text('Kode tiket dan riwayat pesananmu.',
                        style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => Center(
                  child: PillChip(
                    label: _filters[i].$1,
                    selected: i == _filter,
                    onTap: () {
                      if (i == _filter) return;
                      setState(() => _filter = i);
                      _load(reset: true);
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        children: [
          for (var i = 0; i < 3; i++)
            const Padding(padding: EdgeInsets.only(bottom: 16), child: Skeleton(height: 250, radius: 24)),
        ],
      );
    }
    if (_error != null) {
      return StateMessage(
        icon: Icons.wifi_off_rounded,
        title: 'Gagal memuat tiket',
        message: _error,
        actionLabel: 'Coba lagi',
        onAction: () => _load(reset: true),
      );
    }
    if (_items.isEmpty) {
      final canBuy = _filters[_filter].$2 == 'paid' || _filters[_filter].$2 == null;
      return StateMessage(
        icon: Icons.local_activity_outlined,
        title: _emptyTitle,
        message: canBuy ? 'Beli tiket untuk mulai berenang.' : null,
        actionLabel: canBuy ? 'Beli tiket' : null,
        onAction: () => widget.onGoTab(1),
      );
    }
    return RefreshIndicator(
      color: AppColors.pool,
      onRefresh: () => _load(reset: true, silent: true),
      child: ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, kNavSpace + 16),
        itemCount: _items.length + (_loadingMore ? 1 : 0),
        itemBuilder: (_, i) {
          if (i >= _items.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.4)),
              ),
            );
          }
          final t = _items[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: FadeSlideIn(
              key: ValueKey('${t.code ?? t.bookingCode}-$i'),
              index: i % _limit,
              child: Pressable(
                scale: 0.98,
                onTap: () => _open(t),
                child: PassCard(
                  t: t,
                  onCopy: t.hasCode ? () => _copy(t.code!) : null,
                  onPay: t.isPending && t.orderId != null ? () => _open(t, order: true) : null,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}