import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../models/my_ticket.dart';
import '../utils/format.dart';
import 'app_widgets.dart';

String ticketStatusLabel(String s) {
  switch (s) {
    case 'paid':
      return 'Aktif';
    case 'pending':
      return 'Menunggu bayar';
    case 'used':
      return 'Sudah dipakai';
    case 'expired':
      return 'Kedaluwarsa';
    case 'cancelled':
      return 'Dibatalkan';
    default:
      return s;
  }
}

class TicketStatusChip extends StatelessWidget {
  final String status;
  const TicketStatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.statusSoft(status),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        ticketStatusLabel(status),
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.statusColor(status)),
      ),
    );
  }
}

// Kartu tiket bergaya boarding pass: bagian atas berwarna (nama, tanggal, sesi),
// garis sobekan dengan dua takik, bagian bawah berisi kode unik.
class PassCard extends StatelessWidget {
  final MyTicket t;
  final bool large;
  final VoidCallback? onCopy;
  final VoidCallback? onPay;
  const PassCard({super.key, required this.t, this.large = false, this.onCopy, this.onPay});

  Gradient _gradient() {
    switch (t.status) {
      case 'paid':
        return AppColors.hero;
      case 'pending':
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFB45309), Color(0xFFF59E0B)],
        );
      case 'used':
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF334155), Color(0xFF64748B)],
        );
      default:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF64748B), Color(0xFF94A3B8)],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final topH = large ? 150.0 : 128.0;
    return PhysicalShape(
      clipper: _NotchClipper(topH + 0.75),
      color: Colors.white,
      elevation: 6,
      shadowColor: const Color(0x550B4F8A),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: topH,
            decoration: BoxDecoration(gradient: _gradient()),
            child: Stack(
              children: [
                const Positioned.fill(child: Ripples()),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              t.ticketName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: large ? 20 : 17,
                                height: 1.2,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          TicketStatusChip(t.status),
                        ],
                      ),
                      const Spacer(),
                      _MetaLine(icon: Icons.event_rounded, text: t.dateLabel),
                      if (t.sessionLabel.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        _MetaLine(icon: Icons.schedule_rounded, text: t.sessionLabel),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 18), child: _Dashes()),
          Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 18), child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (t.hasCode) {
      final code = FittedBox(
        fit: BoxFit.scaleDown,
        alignment: large ? Alignment.center : Alignment.centerLeft,
        child: Text(
          t.code!,
          style: TextStyle(
            fontSize: large ? 28 : 20,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.6,
            color: AppColors.navy,
          ),
        ),
      );
      final foot = t.status == 'used' && t.usedAt.isNotEmpty
          ? 'Dipakai pada ${Fmt.dateTime(t.usedAt)}'
          : 'No. pesanan ${t.orderCode}';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('KODE TIKET',
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          if (large)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
              decoration: BoxDecoration(color: AppColors.foam, borderRadius: BorderRadius.circular(16)),
              child: code,
            )
          else
            Row(
              children: [
                Expanded(child: code),
                IconButton(
                  onPressed: onCopy,
                  icon: const Icon(Icons.copy_rounded, size: 20, color: AppColors.pool),
                ),
              ],
            ),
          if (large && onCopy != null) ...[
            const SizedBox(height: 12),
            GradientButton(label: 'Salin kode', icon: Icons.copy_rounded, onPressed: onCopy),
          ],
          const SizedBox(height: 8),
          Text(foot, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ],
      );
    }

    if (t.isPending) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.hourglass_bottom_rounded, size: 18, color: AppColors.warning),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Menunggu pembayaran',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.ink)),
              ),
              if (t.totalAmount != null)
                Text(Fmt.rupiah(t.totalAmount),
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.pool)),
            ],
          ),
          if (t.expiresAt != null) ...[
            const SizedBox(height: 4),
            Text('Bayar sebelum ${Fmt.dateTime(t.expiresAt!.toIso8601String())}',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
          if (onPay != null) ...[
            const SizedBox(height: 14),
            GradientButton(label: 'Lanjut bayar', onPressed: onPay),
          ],
        ],
      );
    }

    return Text(
      t.status == 'expired'
          ? 'Tiket ini sudah kedaluwarsa dan tidak bisa dipakai.'
          : 'Tiket ini dibatalkan dan tidak bisa dipakai.',
      style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.textSecondary),
    );
  }
}

class _MetaLine extends StatelessWidget {
  final IconData icon;
  final String text;
  const _MetaLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.white.withValues(alpha: 0.85)),
        const SizedBox(width: 6),
        Flexible(
          child: Text(text,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.95))),
        ),
      ],
    );
  }
}

class _Dashes extends StatelessWidget {
  const _Dashes();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, c) {
        final n = (c.maxWidth / 12).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(n, (_) => Container(width: 6, height: 1.5, color: AppColors.line)),
        );
      },
    );
  }
}

// Bentuk kartu: persegi membulat dengan dua takik setengah lingkaran di sisi kiri-kanan.
class _NotchClipper extends CustomClipper<Path> {
  final double notchY;
  const _NotchClipper(this.notchY);

  @override
  Path getClip(Size size) {
    final card = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(24)));
    final holes = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, notchY), radius: 12))
      ..addOval(Rect.fromCircle(center: Offset(size.width, notchY), radius: 12));
    return Path.combine(PathOperation.difference, card, holes);
  }

  @override
  bool shouldReclip(_NotchClipper old) => old.notchY != notchY;
}