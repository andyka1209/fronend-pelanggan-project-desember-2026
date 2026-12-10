import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../models/my_ticket.dart';
import '../widgets/app_widgets.dart';
import '../widgets/motion.dart';
import '../widgets/sky.dart';
import '../widgets/ticket_pass.dart';
import 'order_screen.dart';

// Tiket digital layar penuh: kode besar yang mudah dibaca petugas.
class TicketPassScreen extends StatelessWidget {
  final MyTicket ticket;
  const TicketPassScreen({super.key, required this.ticket});

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: ticket.code!));
    if (context.mounted) showSnack(context, 'Ticket code copied');
  }

  void _openOrder(BuildContext context) {
    Navigator.of(context).push(smoothRoute(OrderScreen(orderId: ticket.orderId!)));
  }

  @override
  Widget build(BuildContext context) {
    final t = ticket;
    final hint = t.status == 'paid'
        ? 'Show this code to the staff at the entrance. The code works once only, on the date and session above.'
        : t.status == 'used'
            ? 'This ticket has already been used and cannot be used again.'
            : null;

    return Scaffold(
      backgroundColor: AppColors.mist,
      body: SkyBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 20, 4),
                child: Row(
                  children: [
                    Pressable(
                      scale: 0.9,
                      semanticLabel: 'Back',
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: AppColors.softShadow,
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: AppColors.ink),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text('Digital ticket',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ink)),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FadeSlideIn(
                        child: PassCard(
                          t: t,
                          large: true,
                          onCopy: t.hasCode ? () => _copy(context) : null,
                          onPay: t.isPending && t.orderId != null ? () => _openOrder(context) : null,
                        ),
                      ),
                      if (hint != null) ...[
                        const SizedBox(height: 18),
                        FadeSlideIn(
                          index: 2,
                          child: Text(hint,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.textSecondary)),
                        ),
                      ],
                      if (t.orderId != null && !t.isPending) ...[
                        const SizedBox(height: 8),
                        FadeSlideIn(
                          index: 3,
                          child: Center(
                            child: TextButton.icon(
                              onPressed: () => _openOrder(context),
                              icon: const Icon(Icons.receipt_long_rounded, size: 18),
                              label: const Text('View receipt'),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}