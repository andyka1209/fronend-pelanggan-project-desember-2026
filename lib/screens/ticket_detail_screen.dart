import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_theme.dart';
import '../config/pool_info.dart';
import '../models/catalog_models.dart';
import '../services/api_service.dart';
import '../services/catalog_service.dart';
import '../services/order_service.dart';
import '../utils/cloudinary.dart';
import '../utils/format.dart';
import '../widgets/app_widgets.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/day_strip.dart';
import '../widgets/motion.dart';
import 'order_screen.dart';

// 14 hari ke depan yang masih dalam masa berlaku tiket.
List<DateTime> _validDays(TicketItem t) {
  final now = DateTime.now();
  var start = DateTime(now.year, now.month, now.day);
  final from = DateTime.tryParse(t.validFrom);
  final until = DateTime.tryParse(t.validUntil);
  if (from != null && from.isAfter(start)) {
    start = DateTime(from.year, from.month, from.day);
  }
  final out = <DateTime>[];
  for (var i = 0; i < 14; i++) {
    final d = start.add(Duration(days: i));
    if (until != null &&
        d.isAfter(DateTime(until.year, until.month, until.day))) {
      break;
    }
    out.add(d);
  }
  return out;
}

String _categoryName(List<CategoryItem>? list, String id) {
  if (list != null) {
    for (final c in list) {
      if (c.id == id) return c.name;
    }
  }
  return 'Tiket';
}

class TicketDetailScreen extends StatefulWidget {
  final TicketItem ticket;
  const TicketDetailScreen({super.key, required this.ticket});

  @override
  State<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends State<TicketDetailScreen> {
  final _scroll = ScrollController();
  late final Future<List<CategoryItem>> _cats = CatalogService.categories();
  late final List<DateTime> _days = _validDays(widget.ticket);
  // Dihitung ulang setiap kali layar ini dibangun ulang di atas layar pesanan.
  late Future<List<ScheduleItem>>? _preview = _loadPreview();

  Future<List<ScheduleItem>>? _loadPreview() => _days.isEmpty
      ? null
      : CatalogService.schedules(date: Fmt.ymd(_days.first));

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _book() async {
    if (_days.isEmpty) return;
    final result = await showModalBottomSheet<_BookingResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BookingSheet(ticket: widget.ticket, days: _days),
    );
    if (result == null || !mounted) return;
    // Pesanan sengaja ditumpuk di atas detail (bukan mengganti): tombol kembali
    // di layar pesanan bergantung pada halaman sebelumnya. Saat kembali, sisa
    // kuota sesi dimuat ulang karena sudah berkurang oleh pesanan tadi.
    await Navigator.of(context).push(
      smoothRoute<void>(
        OrderScreen(orderId: result.orderId, notice: result.notice),
      ),
    );
    if (!mounted) return;
    setState(() => _preview = _loadPreview());
  }

  void _openImage() {
    final url = widget.ticket.imageUrl;
    if (url == null) return;
    Navigator.of(context).push(smoothRoute<void>(_FullImage(url: url)));
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.ticket;
    final canBook = t.stock > 0 && _days.isNotEmpty;
    final label = canBook
        ? 'Pesan sekarang'
        : (t.stock <= 0 ? 'Tiket habis' : 'Tidak berlaku');

    final top = MediaQuery.of(context).padding.top;
    final heroHeight = 340 + top; // foto tetap menutup notch & status bar
    final sheetTop = 260 + top;
    final maxShift = math.max(0.0, heroHeight - sheetTop + 20);

    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: _FooterBar(
        price: t.price,
        label: label,
        onPressed: canBook ? _book : null,
      ),
      body: Stack(
        children: [
          // Foto di belakang, bergeser lebih lambat dari isi (efek kedalaman halus).
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: heroHeight,
            child: AnimatedBuilder(
              animation: _scroll,
              builder: (_, child) {
                final o = _scroll.hasClients
                    ? _scroll.offset.clamp(0.0, maxShift).toDouble()
                    : 0.0;
                return Transform.translate(
                  offset: Offset(0, -o * 0.35),
                  child: child,
                );
              },
              child: _hero(t),
            ),
          ),
          SingleChildScrollView(
            controller: _scroll,
            physics: const BouncingScrollPhysics(),
            child: Column(
              children: [
                SizedBox(height: sheetTop),
                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
                  child: _content(t),
                ),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  _RoundIcon(
                    icon: Icons.arrow_back_rounded,
                    semanticLabel: 'Kembali',
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const Spacer(),
                  if (t.imageUrl != null)
                    _RoundIcon(
                      icon: Icons.open_in_full_rounded,
                      semanticLabel: 'Lihat foto penuh',
                      onTap: _openImage,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero(TicketItem t) {
    final top = MediaQuery.of(context).padding.top;
    final fallback = Container(
      decoration: const BoxDecoration(gradient: AppColors.hero),
      child: Stack(
        children: [
          const Positioned.fill(child: Ripples()),
          Center(
            child: Padding(
              // Gambar tidak ikut tertutup panel putih yang menimpa bagian bawahnya.
              padding: EdgeInsets.only(top: top, bottom: 40),
              child: Icon(
                Icons.confirmation_number_rounded,
                size: 72,
                color: Colors.white.withValues(alpha: 0.3),
              ),
            ),
          ),
        ],
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        t.imageUrl != null
            ? Image.network(
                cld(t.imageUrl!, w: 1000, h: 800),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => fallback,
                loadingBuilder: (_, child, p) => p == null ? child : fallback,
              )
            : fallback,
        // Bayangan tipis di atas supaya tombol putih tetap terlihat di foto terang.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.center,
              colors: [Color(0x59000000), Color(0x00000000)],
            ),
          ),
        ),
      ],
    );
  }

  Widget _content(TicketItem t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FadeSlideIn(
          distance: 10,
          child: Row(
            children: [
              FutureBuilder<List<CategoryItem>>(
                future: _cats,
                builder: (_, s) =>
                    _TagChip(label: _categoryName(s.data, t.categoryId)),
              ),
              const Spacer(),
              _StockBadge(stock: t.stock),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FadeSlideIn(
          index: 1,
          distance: 10,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.name,
                style: const TextStyle(
                  fontSize: 21,
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                  color: AppColors.pool,
                ),
              ),
              if (PoolInfo.address.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        PoolInfo.address,
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.4,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),
        FadeSlideIn(
          index: 2,
          distance: 10,
          child: _Facilities(ticket: t, days: _days, preview: _preview),
        ),
        const SizedBox(height: 20),
        const FadeSlideIn(index: 3, distance: 10, child: _RuleChips()),
        if (t.description.isNotEmpty) ...[
          const SizedBox(height: 24),
          const Text(
            'Deskripsi',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t.description,
            style: const TextStyle(
              fontSize: 14,
              height: 1.55,
              color: AppColors.textSecondary,
            ),
          ),
        ],
        if (PoolInfo.hasContact) ...[
          const SizedBox(height: 24),
          const Text(
            'Kontak',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          const _ContactRow(),
        ],
      ],
    );
  }
}

class _RoundIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? semanticLabel;
  const _RoundIcon({
    required this.icon,
    required this.onTap,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.92,
      semanticLabel: semanticLabel,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.94),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 21, color: AppColors.ink),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String label;
  const _TagChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.pool,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.sell_outlined, size: 16, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _StockBadge extends StatelessWidget {
  final int stock;
  const _StockBadge({required this.stock});

  @override
  Widget build(BuildContext context) {
    final out = stock <= 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.local_activity_rounded,
          size: 18,
          color: out ? AppColors.danger : AppColors.pool,
        ),
        const SizedBox(width: 5),
        Text(
          out ? 'Habis' : '$stock',
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: out ? AppColors.danger : AppColors.ink,
          ),
        ),
        if (!out) ...[
          const SizedBox(width: 4),
          const Text(
            'tiket tersedia',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ],
      ],
    );
  }
}

// Daftar fasilitas dengan centang hijau + daftar sesi dengan ikon tetesan air.
class _Facilities extends StatelessWidget {
  final TicketItem ticket;
  final List<DateTime> days;
  final Future<List<ScheduleItem>>? preview;
  const _Facilities({
    required this.ticket,
    required this.days,
    required this.preview,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Fasilitas & ketentuan',
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 10),
        _CheckRow(
          'Berlaku',
          '${Fmt.dateDay(ticket.validFrom)} â€“ ${Fmt.dateDay(ticket.validUntil)}',
        ),
        _CheckRow('Harga', '${Fmt.rupiah(ticket.price)} per tiket'),
        if (days.isNotEmpty) ...[
          _CheckRow('Sesi tersedia', Fmt.dateDay(days.first)),
          FutureBuilder<List<ScheduleItem>>(
            future: preview,
            builder: (_, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.only(left: 26, top: 6),
                  child: Skeleton(height: 18, radius: 6),
                );
              }
              final list = snap.data ?? const <ScheduleItem>[];
              if (snap.hasError || list.isEmpty) {
                return const _DropRow(
                  name: 'Belum ada sesi di tanggal ini',
                  detail: '',
                );
              }
              return Column(
                children: [
                  for (final s in list.take(4))
                    _DropRow(
                      name: s.name,
                      detail:
                          '${Fmt.time(s.startTime)}â€“${Fmt.time(s.endTime)} Â· sisa ${s.available}',
                    ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

class _CheckRow extends StatelessWidget {
  final String label;
  final String value;
  const _CheckRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.done_all_rounded,
              size: 18,
              color: AppColors.success,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: AppColors.ink,
                ),
                children: [
                  TextSpan(text: '$label: '),
                  TextSpan(
                    text: value,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DropRow extends StatelessWidget {
  final String name;
  final String detail;
  const _DropRow({required this.name, required this.detail});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 26, top: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.water_drop_rounded,
              size: 15,
              color: AppColors.pool,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: AppColors.ink,
                ),
                children: [
                  TextSpan(
                    text: name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (detail.isNotEmpty) TextSpan(text: '  $detail'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RuleChips extends StatelessWidget {
  const _RuleChips();

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.key_rounded, 'Kode unik sekali pakai'),
      (Icons.event_available_rounded, 'Sesuai tanggal & sesi'),
      (Icons.payments_outlined, 'Bayar via Midtrans'),
    ];
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) => Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(items[i].$1, size: 17, color: AppColors.pool),
                const SizedBox(width: 7),
                Text(
                  items[i].$2,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow();

  Future<void> _open(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Widget _action(IconData icon, VoidCallback onTap) => Pressable(
    onTap: onTap,
    scale: 0.92,
    child: Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.line),
      ),
      child: Icon(icon, size: 20, color: AppColors.ink),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final name = PoolInfo.contactName.isEmpty
        ? PoolInfo.contactRole
        : PoolInfo.contactName;
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            gradient: AppColors.brand,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.pool_rounded, color: Colors.white, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              if (PoolInfo.contactName.isNotEmpty)
                Text(
                  PoolInfo.contactRole,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        _action(
          Icons.chat_bubble_outline_rounded,
          () => _open('https://wa.me/${PoolInfo.contactPhone}'),
        ),
        const SizedBox(width: 10),
        _action(
          Icons.call_outlined,
          () => _open('tel:+${PoolInfo.contactPhone}'),
        ),
      ],
    );
  }
}

class _FooterBar extends StatelessWidget {
  final double price;
  final String label;
  final VoidCallback? onPressed;
  const _FooterBar({
    required this.price,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Color(0x1A0B2542),
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Harga',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      Fmt.rupiah(price),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 3),
                      child: Text(
                        '/ tiket',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Spacer(),
            SizedBox(
              width: 180,
              child: GradientButton(label: label, onPressed: onPressed),
            ),
          ],
        ),
      ),
    );
  }
}

class _FullImage extends StatelessWidget {
  final String url;
  const _FullImage({required this.url});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: Center(
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  loadingBuilder: (_, child, p) => p == null
                      ? child
                      : const Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        ),
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white54,
                    size: 48,
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _RoundIcon(
                icon: Icons.close_rounded,
                onTap: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Lembar "Pilih jadwal": tanggal -> sesi -> jumlah -> bayar
// ---------------------------------------------------------------------------
class _BookingResult {
  final String orderId;
  final String? notice;
  const _BookingResult(this.orderId, this.notice);
}

class _BookingSheet extends StatefulWidget {
  final TicketItem ticket;
  final List<DateTime> days;
  const _BookingSheet({required this.ticket, required this.days});

  @override
  State<_BookingSheet> createState() => _BookingSheetState();
}

class _BookingSheetState extends State<_BookingSheet> {
  late DateTime _date = widget.days.first;
  late Future<List<ScheduleItem>> _sessions = CatalogService.schedules(
    date: Fmt.ymd(_date),
  );
  ScheduleItem? _session;
  int _qty = 1;
  bool _busy = false;
  String? _error;

  int get _maxQty {
    final s = _session;
    if (s == null) return 1;
    final m = [
      s.available,
      widget.ticket.stock,
      20,
    ].reduce((a, b) => a < b ? a : b);
    return m < 1 ? 1 : m;
  }

  void _pickDate(DateTime d) {
    setState(() {
      _date = d;
      _session = null;
      _qty = 1;
      _error = null;
      _sessions = CatalogService.schedules(date: Fmt.ymd(d));
    });
  }

  void _pickSession(ScheduleItem s) {
    setState(() {
      _session = s;
      // Tanpa sesi, _maxQty bernilai 1: hitung ulang setelah sesi dipilih.
      // Kalau kuota sisa di bawah jumlah yang tadi dipilih, turunkan.
      if (_qty > _maxQty) _qty = _maxQty;
      _error = null;
    });
  }

  Future<void> _openCalendar() async {
    final first = widget.days.first;
    final until = DateTime.tryParse(widget.ticket.validUntil);
    var last = until == null
        ? first.add(const Duration(days: 365))
        : DateTime(until.year, until.month, until.day);
    if (last.isBefore(first)) last = first;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: first,
      lastDate: last,
    );
    if (picked != null) _pickDate(picked);
  }

  Future<void> _pay() async {
    final s = _session;
    if (s == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });

    // 1) Buat pesanan (kuota ditahan). visitDate memakai offset zona backend.
    final String orderId;
    try {
      final order = await OrderService.create(
        ticketId: widget.ticket.id,
        scheduleId: s.id,
        // Tanggal sesi + jam mulai + offset zona backend (bukan DateTime.now()).
        visitDate: OrderService.visitDateIso(s.scheduleDate, s.startTime),
        quantity: _qty,
      );
      orderId = order.id;
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.displayMessage;
          _busy = false;
        });
      }
      return;
    }

    // 2) Token Midtrans lalu buka halaman bayar. Kalau gagal, pesanan tetap ada
    //    dan bisa dibayar ulang dari layar pesanan.
    String? notice;
    try {
      final tok = await OrderService.paymentToken(orderId);
      final url = tok.redirectUrl;
      final opened =
          url != null &&
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!opened) notice = 'Halaman pembayaran belum terbuka. Tekan Bayar sekarang untuk membukanya.';
    } on ApiException catch (e) {
      notice = e.displayMessage;
    } catch (_) {
      notice = 'Halaman pembayaran belum terbuka. Tekan Bayar sekarang untuk membukanya.';
    }

    if (!mounted) return;
    Navigator.of(context).pop(_BookingResult(orderId, notice));
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.ticket;
    final total = t.price * _qty;

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.6,
      maxChildSize: 0.95,
      expand: false,
      builder: (ctx, controller) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.line,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 8, 0),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Pilih jadwal',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _busy ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                children: [
                  Row(
                    children: [
                      const Expanded(child: SectionTitle('Tanggal')),
                      IconButton(
                        onPressed: _openCalendar,
                        tooltip: 'Pilih tanggal lain',
                        icon: const Icon(
                          Icons.calendar_month_rounded,
                          color: AppColors.pool,
                        ),
                      ),
                    ],
                  ),
                  DayStrip(
                    days: widget.days,
                    selected: _date,
                    onSelect: _pickDate,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    Fmt.dateDay(_date),
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const SectionTitle('Sesi'),
                  const SizedBox(height: 10),
                  FutureBuilder<List<ScheduleItem>>(
                    key: ValueKey(Fmt.ymd(_date)),
                    future: _sessions,
                    builder: (_, snap) {
                      if (snap.connectionState != ConnectionState.done) {
                        return const Column(
                          children: [
                            Skeleton(height: 72, radius: 16),
                            SizedBox(height: 10),
                            Skeleton(height: 72, radius: 16),
                          ],
                        );
                      }
                      if (snap.hasError) {
                        return const _SheetNote(
                          icon: Icons.wifi_off_rounded,
                          text: 'Gagal memuat sesi. Pilih tanggal lagi.',
                        );
                      }
                      final list = snap.data ?? const <ScheduleItem>[];
                      if (list.isEmpty) {
                        return const _SheetNote(
                          icon: Icons.info_outline_rounded,
                          text: 'Tidak ada sesi tersedia di tanggal ini.',
                        );
                      }
                      // Sesi yang sudah dipilih tetap bisa diganti tanggal lain,
                      // jadi daftar ini muncul lagi dengan sesi terpilih yang hilang.
                      final noPick = _session == null;
                      return Column(
                        children: [
                          for (var i = 0; i < list.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: FadeSlideIn(
                                key: ValueKey(list[i].id),
                                index: i,
                                distance: 10,
                                child: _SessionTile(
                                  s: list[i],
                                  selected: _session?.id == list[i].id,
                                  onTap: () => _pickSession(list[i]),
                                ),
                              ),
                            ),
                          if (noPick && list.every((s) => s.available <= 0))
                            const _SheetNote(
                              icon: Icons.air_rounded,
                              text: 'Semua sesi di tanggal ini sudah penuh.',
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  const SectionTitle('Jumlah tiket'),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _QtyStepper(
                        value: _qty,
                        max: _maxQty,
                        onChanged: (v) => setState(() => _qty = v),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          _session == null
                              ? 'Pilih sesi dulu.'
                              : 'Maksimal $_maxQty per pesanan.',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Kuota ditahan selama batas waktu pembayaran. Pesanan yang tidak dibayar dibatalkan otomatis.',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.line)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AuthError(_error),
                    Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Total',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              child: Text(
                                Fmt.rupiah(total),
                                key: ValueKey(total),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        SizedBox(
                          width: 180,
                          child: GradientButton(
                            label: 'Lanjut bayar',
                            loading: _busy,
                            onPressed: _session == null ? null : _pay,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetNote extends StatelessWidget {
  final IconData icon;
  final String text;
  const _SheetNote({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.foam,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.deep),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13, color: AppColors.deep),
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  final ScheduleItem s;
  final bool selected;
  final VoidCallback onTap;
  const _SessionTile({
    required this.s,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final full = s.available <= 0;
    return Opacity(
      opacity: full ? 0.5 : 1,
      child: Pressable(
        onTap: full ? null : onTap,
        scale: 0.985,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected ? AppColors.foam : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.pool : AppColors.line,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: AppColors.brand,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.schedule_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${Fmt.time(s.startTime)} â€“ ${Fmt.time(s.endTime)}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${s.available}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.pool,
                    ),
                  ),
                  const Text(
                    'sisa kuota',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 10),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                  key: ValueKey(selected),
                  color: selected ? AppColors.pool : AppColors.line,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QtyStepper extends StatelessWidget {
  final int value;
  final int max;
  final ValueChanged<int> onChanged;
  const _QtyStepper({
    required this.value,
    required this.max,
    required this.onChanged,
  });

  Widget _btn(
    IconData icon,
    bool enabled,
    VoidCallback onTap, {
    required String label,
  }) => Pressable(
    onTap: enabled ? onTap : null,
    scale: 0.9,
    semanticLabel: label,
    child: Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.foam,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.pool),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _btn(
          Icons.remove_rounded,
          value > 1,
          () => onChanged(value - 1),
          label: 'Kurangi jumlah',
        ),
        SizedBox(
          width: 52,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            child: Text(
              '$value',
              key: ValueKey(value),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
        ),
        _btn(
          Icons.add_rounded,
          value < max,
          () => onChanged(value + 1),
          label: 'Tambah jumlah',
        ),
      ],
    );
  }
}
