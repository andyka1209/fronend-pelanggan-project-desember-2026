import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../models/order_models.dart';
import '../models/pool_booking.dart';
import '../services/api_service.dart';
import '../services/order_service.dart';
import '../services/pool_service.dart';
import '../utils/format.dart';
import '../widgets/app_components.dart';
import '../widgets/app_widgets.dart';
import '../widgets/kv_row.dart';
import '../widgets/motion.dart';
import 'order_screen.dart';

// Daftar pengajuan sewa + aksi sesuai status (batal / bayar / lihat struk).
class PoolMineView extends StatefulWidget {
  final VoidCallback onRequest;
  const PoolMineView({super.key, required this.onRequest});

  @override
  State<PoolMineView> createState() => _PoolMineViewState();
}

class _PoolMineViewState extends State<PoolMineView> {
  List<PoolBooking> _items = const [];
  bool _loading = true;
  String? _error;
  int _gen = 0; // kartu dibangun ulang setiap data dimuat ulang

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final data = await PoolService.list();
      if (!mounted) return;
      setState(() {
        _items = data;
        _error = null;
        _gen++;
      });
    } on ApiException catch (e) {
      if (mounted && (!silent || _items.isEmpty)) setState(() => _error = e.displayMessage);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        children: [
          for (var i = 0; i < 2; i++)
            const Padding(padding: EdgeInsets.only(bottom: 14), child: Skeleton(height: 230, radius: 24)),
        ],
      );
    }
    if (_error != null) {
      return StateMessage(
        icon: Icons.wifi_off_rounded,
        title: 'Failed to load requests',
        message: _error,
        actionLabel: 'Try again',
        onAction: _load,
      );
    }
    if (_items.isEmpty) {
      return StateMessage(
        icon: Icons.pool_rounded,
        title: 'No requests yet',
        message: 'Request a pool rental for events or private use.',
        actionLabel: 'Request rental',
        onAction: widget.onRequest,
      );
    }
    return RefreshIndicator(
      color: AppColors.pool,
      onRefresh: () => _load(silent: true),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, kNavSpace + 16),
        itemCount: _items.length,
        itemBuilder: (_, i) {
          final b = _items[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: FadeSlideIn(
              key: ValueKey(b.id),
              index: i,
              child: _BookingCard(
                key: ValueKey('${b.id}-$_gen'),
                b: b,
                onChanged: () => _load(silent: true),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BookingCard extends StatefulWidget {
  final PoolBooking b;
  final Future<void> Function() onChanged;
  const _BookingCard({super.key, required this.b, required this.onChanged});

  @override
  State<_BookingCard> createState() => _BookingCardState();
}

class _BookingCardState extends State<_BookingCard> {
  Future<OrderModel>? _order; // hanya untuk pengajuan yang sudah disetujui
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final b = widget.b;
    if (b.status == 'approved' && b.orderId != null) _order = OrderService.get(b.orderId!);
  }

  Future<void> _openOrder() async {
    await Navigator.of(context).push(smoothRoute<void>(OrderScreen(orderId: widget.b.orderId!)));
    if (mounted) await widget.onChanged();
  }

  Future<void> _cancel() async {
    final approved = widget.b.status == 'approved';
    final yes = await confirmDialog(
      context,
      title: 'Cancel this request?',
      message: approved
          ? 'The unpaid invoice will also be cancelled and the session released.'
          : 'This request will be cancelled.',
      confirmLabel: 'Yes, cancel',
      cancelLabel: 'Back',
      danger: true,
    );
    if (!yes || _busy) return;
    setState(() => _busy = true);
    try {
      await PoolService.cancel(widget.b.id);
      if (mounted) showSnack(context, 'Request cancelled');
      if (mounted) await widget.onChanged();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.displayMessage, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.b;
    return SoftCard(
      padding: const EdgeInsets.all(18),
      child: FutureBuilder<OrderModel>(
        future: _order,
        builder: (_, snap) {
          final order = snap.data;
          var chip = b.status;
          if (b.status == 'approved' && order != null) {
            if (order.isPending) chip = 'pending';
            if (order.isPaid) chip = 'paid';
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(gradient: AppColors.brand, borderRadius: BorderRadius.circular(14)),
                    child: const Icon(Icons.pool_rounded, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Pool rental',
                            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.ink)),
                        Text(Fmt.dateLong(b.bookingDate),
                            style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  StatusChip(chip),
                ],
              ),
              const SizedBox(height: 10),
              if (b.scheduleName.isNotEmpty) KvRow('Session', b.scheduleName),
              KvRow('Time', b.timeRange),
              KvRow('Participants', '${b.participants} people'),
              if (b.notes.isNotEmpty) KvRow('Notes', b.notes),
              KvRow('Request no.', b.requestCode),
              const Divider(height: 18, color: AppColors.line),
              KvRow('Rental price', Fmt.rupiah(b.price), strong: true),
              const SizedBox(height: 10),
              _footer(b, order, snap),
            ],
          );
        },
      ),
    );
  }

  Widget _cancelLink() => Center(
        child: TextButton(
          onPressed: _busy ? null : _cancel,
          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          child: const Text('Cancel request'),
        ),
      );

  Widget _footer(PoolBooking b, OrderModel? order, AsyncSnapshot<OrderModel> snap) {
    switch (b.status) {
      case 'requested':
        return Column(
          children: [
            const InfoBanner(
              tone: BannerTone.info,
              icon: Icons.hourglass_bottom_rounded,
              text: 'The admin is reviewing your request. You will be notified once a decision is made.',
            ),
            _cancelLink(),
          ],
        );
      case 'approved':
        if (b.orderId == null) {
          return const InfoBanner(
              tone: BannerTone.info, icon: Icons.info_outline_rounded, text: 'Approved. Preparing the invoice.');
        }
        if (snap.connectionState != ConnectionState.done) return const Skeleton(height: 52, radius: 16);
        if (snap.hasError || order == null) {
          return Column(
            children: [
              const InfoBanner(
                  tone: BannerTone.warning, icon: Icons.wifi_off_rounded, text: 'Payment status could not be loaded.'),
              TextButton(onPressed: _openOrder, child: const Text('Open order')),
            ],
          );
        }
        if (order.isPaid) {
          return Column(
            children: [
              const InfoBanner(
                  tone: BannerTone.success, icon: Icons.check_circle_rounded, text: 'Paid. Your pool rental is confirmed.'),
              TextButton.icon(
                onPressed: _openOrder,
                icon: const Icon(Icons.receipt_long_rounded, size: 18),
                label: const Text('View receipt'),
              ),
            ],
          );
        }
        if (order.isPending) {
          final until = order.expiresAt == null ? '' : ' Pay before ${Fmt.dateTime(order.expiresAt!.toIso8601String())}.';
          return Column(
            children: [
              InfoBanner(tone: BannerTone.warning, icon: Icons.payments_rounded, text: 'Request approved.$until'),
              const SizedBox(height: 12),
              GradientButton(label: 'Pay now', onPressed: _openOrder),
              _cancelLink(),
            ],
          );
        }
        return const InfoBanner(
            tone: BannerTone.neutral, icon: Icons.info_outline_rounded, text: 'Invoice expired or cancelled.');
      case 'rejected':
        return InfoBanner(
          tone: BannerTone.danger,
          icon: Icons.cancel_rounded,
          text: b.rejectionReason.isEmpty ? 'Request rejected.' : 'Rejected: ${b.rejectionReason}',
        );
      case 'completed':
        return const InfoBanner(tone: BannerTone.success, icon: Icons.check_circle_rounded, text: 'Rental completed.');
      default:
        return const InfoBanner(
            tone: BannerTone.neutral, icon: Icons.info_outline_rounded, text: 'This request was cancelled.');
    }
  }
}