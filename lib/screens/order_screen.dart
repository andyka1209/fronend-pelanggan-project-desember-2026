import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_theme.dart';
import '../models/order_models.dart';
import '../services/api_service.dart';
import '../services/order_service.dart';
import '../utils/format.dart';
import '../widgets/app_widgets.dart';
import '../widgets/kv_row.dart';
import '../widgets/motion.dart';

// Status pesanan dikonfirmasi lewat webhook Midtrans, jadi layar ini
// memeriksa ulang berkala dan setiap aplikasi kembali dibuka.
class OrderScreen extends StatefulWidget {
  final String orderId;
  // Alasan dari layar sebelumnya kalau halaman bayar belum terbuka.
  final String? notice;

  const OrderScreen({super.key, required this.orderId, this.notice});

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> with WidgetsBindingObserver {
  static const _pollEvery = Duration(seconds: 4);

  Timer? _timer;
  late final AppLifecycleListener _lifecycle;
  OrderModel? _order;
  String? _error;
  bool _loading = true;
  bool _opening = false;

  bool get _pending => _order == null || _order!.isPending;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Aplikasi kembali dibuka (mis. setelah dari aplikasi bank) -> cek status.
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _load();
    _startPolling();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  bool _busy = false;

  // Pembaruan diam-diam: tidak menampilkan layar memuat, tidak melempar snack
  // berulang saat jaringan putus selama polling.
  Future<void> _refresh() async {
    if (_busy) return;
    _busy = true;
    try {
      final order = await OrderService.get(widget.orderId);
      if (!mounted) return;
      setState(() {
        _order = order;
        _error = null;
        _loading = false;
      });
      if (!order.isPending) _timer?.cancel();
    } on ApiException catch (e) {
      if (mounted && _order == null) setState(() => _error = e.displayMessage);
    } catch (_) {
      // Diamkan; percobaan berikutnya akan mencoba lagi.
    } finally {
      _busy = false;
      if (mounted) setState(() {});
    }
  }

  // silent: perbarui tanpa menampilkan layar memuat penuh.
  Future<void> _load({bool silent = false}) async {
    setState(() {
      if (!silent || _order == null) _loading = true;
      _error = null;
    });
    try {
      final order = await OrderService.get(widget.orderId);
      if (!mounted) return;
      setState(() {
        _order = order;
        _loading = false;
      });
      if (!order.isPending) _timer?.cancel();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.displayMessage;
        _loading = false;
      });
    }
  }

  void _startPolling() {
    _timer?.cancel();
    _timer = Timer.periodic(_pollEvery, (_) {
      final o = _order;
      if (o == null || o.isPending || (o.isPaid && !o.isRental && o.tickets.isEmpty)) _load(silent: true);
    });
  }

  // Buka halaman bayar Midtrans. Di Chrome popup bisa diblokir, jadi tombol
  // ini yang dipakai ulang; di HP tidak ada masalah.
  Future<void> _payNow() async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final tok = await OrderService.paymentToken(widget.orderId);
      final url = tok.redirectUrl;
      final opened =
          url != null &&
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!mounted) return;
      if (!opened) {
        showSnack(
          context,
          'Halaman pembayaran belum terbuka. Coba lagi.',
          error: true,
        );
      }
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.displayMessage, error: true);
    } catch (_) {
      if (mounted) {
        showSnack(
          context,
          'Halaman pembayaran belum terbuka. Coba lagi.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.mist,
      appBar: AppBar(
        title: const Text('Pesanan'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          tooltip: 'Kembali',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(top: false, child: _body()),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.6,
          color: AppColors.pool,
        ),
      );
    }
    final order = _order;
    if (order == null) {
      return StateMessage(
        icon: Icons.receipt_long_rounded,
        title: 'Pesanan tidak dapat dimuat',
        message: _error,
        actionLabel: 'Coba lagi',
        onAction: _load,
      );
    }

    return RefreshIndicator(
      color: AppColors.pool,
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        children: [
          FadeSlideIn(
            child: _StatusCard(order: order, notice: widget.notice),
          ),
          const SizedBox(height: 16),
          FadeSlideIn(
            index: 1,
            child: SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  KvRow('Kode pesanan', order.orderCode),
                  KvRow('Tiket', order.itemName),
                  if (order.visitDate.isNotEmpty)
                    KvRow(order.isRental ? 'Tanggal sewa' : 'Kunjungan', Fmt.dateLong(order.visitDate)),
                  if (order.isRental && order.startTime.isNotEmpty)
                    KvRow('Jam', '${Fmt.time(order.startTime)} – ${Fmt.time(order.endTime)}'),
                  if (!order.isRental) KvRow('Jumlah', '${order.quantity} × ${Fmt.rupiah(order.unitPrice)}'),
                  if (order.unitPrice > 0 && !order.isRental)
                    KvRow('Harga satuan', Fmt.rupiah(order.unitPrice)),
                  const Divider(height: 20, color: AppColors.line),
                  KvRow('Total', Fmt.rupiah(order.totalAmount), strong: true),
                  if (order.expiresAt != null && order.isPending)
                    KvRow('Batas bayar', Fmt.dateTime(order.expiresAt)),
                  if (order.payment != null)
                    KvRow('Pembayaran', order.payment!.methodLabel),
                ],
              ),
            ),
          ),
          if (order.isPaid && !order.isRental) ...[
            const SizedBox(height: 16),
            FadeSlideIn(
              index: 2,
              child: SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionTitle('Kode tiket'),
                    const SizedBox(height: 10),
                    for (final t in order.tickets)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.confirmation_number_rounded,
                              size: 18,
                              color: AppColors.pool,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                t.code,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                            StatusChip(t.status),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
          if (_pending) ...[
            const SizedBox(height: 18),
            FadeSlideIn(
              index: 3,
              child: GradientButton(
                label: 'Bayar sekarang',
                icon: Icons.payments_rounded,
                loading: _opening,
                onPressed: _payNow,
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: _refresh,
              child: const Text('Periksa status'),
            ),
          ],
          const SizedBox(height: 12),
          const Text(
            'Status diperbarui otomatis setiap 4 detik dan saat aplikasi dibuka kembali. '
            'Pembayaran dikonfirmasi melalui webhook Midtrans, jadi bisa perlu beberapa saat.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.45,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final OrderModel order;
  final String? notice;
  const _StatusCard({required this.order, this.notice});

  @override
  Widget build(BuildContext context) {
    final pending = order.isPending;
    final paid = order.isPaid;
    final icon = paid
        ? Icons.check_circle_rounded
        : pending
        ? Icons.hourglass_bottom_rounded
        : Icons.info_rounded;
    final message = paid
        ? (order.isRental ? 'Sewa kolam kamu sudah terkonfirmasi.' : 'Tunjukkan kode tiket di pintu masuk.')
        : pending
        ? 'Menunggu pembayaran. Kuota ditahan sampai batas waktu.'
        : 'Pesanan ${statusLabel(order.status).toLowerCase()}.';

    return SoftCard(
      gradient: paid ? null : AppColors.brand,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: paid ? AppColors.success : Colors.white,
                size: 26,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  statusLabel(order.status),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: paid ? AppColors.ink : Colors.white,
                  ),
                ),
              ),
              if (pending)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: paid
                  ? AppColors.textSecondary
                  : Colors.white.withValues(alpha: 0.92),
            ),
          ),
          if (notice != null && notice!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.open_in_browser_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      notice!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
