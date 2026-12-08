import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../widgets/app_widgets.dart';
import '../widgets/motion.dart';
import '../widgets/segmented.dart';
import 'pool_mine_view.dart';
import 'pool_request_view.dart';

class PoolRentalScreen extends StatefulWidget {
  final Listenable refresh; // dibunyikan shell tiap tab ini dibuka
  const PoolRentalScreen({super.key, required this.refresh});

  @override
  State<PoolRentalScreen> createState() => _PoolRentalScreenState();
}

class _PoolRentalScreenState extends State<PoolRentalScreen> {
  int _tab = 0;
  int _gen = 0; // naik setiap "Pengajuan saya" perlu dimuat ulang

  @override
  void initState() {
    super.initState();
    widget.refresh.addListener(_onTick);
  }

  @override
  void dispose() {
    widget.refresh.removeListener(_onTick);
    super.dispose();
  }

  void _onTick() {
    if (mounted) setState(() => _gen++);
  }

  void _submitted() {
    setState(() {
      _tab = 1;
      _gen++;
    });
    showSnack(context, 'Pengajuan terkirim. Admin akan segera meninjaunya.');
  }

  @override
  Widget build(BuildContext context) {
    return PageBackground(
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: FadeSlideIn(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  decoration: BoxDecoration(
                    gradient: AppColors.hero,
                    borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                    boxShadow: AppColors.softShadow,
                  ),
                  child: Stack(
                    children: [
                      const Positioned.fill(child: Ripples()),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Sewa kolam',
                              style: TextStyle(
                                  fontSize: 22, letterSpacing: -0.2, fontWeight: FontWeight.w700, color: Colors.white)),
                          SizedBox(height: 4),
                          Text('Untuk acara atau kebutuhan pribadi, seluruh kolam per sesi.',
                              style: TextStyle(fontSize: 13, height: 1.4, color: Color(0xE6FFFFFF))),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Segmented(
                labels: const ['Ajukan sewa', 'Pengajuan saya'],
                index: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(begin: const Offset(0, 0.02), end: Offset.zero).animate(anim),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey(_tab == 0 ? 'request' : 'mine-$_gen'),
                  child: _tab == 0
                      ? PoolRequestView(onSubmitted: _submitted)
                      : PoolMineView(onRequest: () => setState(() => _tab = 0)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}