import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../services/notification_service.dart';
import '../widgets/motion.dart';
import 'home_screen.dart';
import 'my_tickets_screen.dart';
import 'pool_rental_screen.dart';
import 'profile_screen.dart';
import 'tickets_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _NavItem {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  const _NavItem(this.label, this.icon, this.selectedIcon);
}

class _MainShellState extends State<MainShell> {
  static const _items = [
    _NavItem('Beranda', Icons.home_outlined, Icons.home_rounded),
    _NavItem('Tiket', Icons.explore_outlined, Icons.explore_rounded),
    _NavItem('Sewa', Icons.pool_outlined, Icons.pool_rounded),
    _NavItem('Tiket Saya', Icons.local_activity_outlined, Icons.local_activity_rounded),
    _NavItem('Profil', Icons.person_outline_rounded, Icons.person_rounded),
  ];

  int _index = 0;
  // Tab dibangun saat pertama dibuka, lalu state-nya dipertahankan.
  final Set<int> _visited = {0};

  // Dibunyikan tiap tab dibuka supaya halaman itu memuat ulang.
  final _myTicketsTick = ValueNotifier<int>(0);
  final _poolTick = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    NotificationService.startPolling();
  }

  @override
  void dispose() {
    NotificationService.stopPolling();
    _myTicketsTick.dispose();
    _poolTick.dispose();
    super.dispose();
  }

  void _select(int i) {
    setState(() {
      _index = i;
      _visited.add(i);
    });
    if (i == 2) _poolTick.value++;
    if (i == 3) _myTicketsTick.value++;
  }

  Widget _page(int i) {
    switch (i) {
      case 0:
        return HomeScreen(onGoTab: _select);
      case 1:
        return const TicketsScreen();
      case 2:
        return PoolRentalScreen(refresh: _poolTick);
      case 3:
        return MyTicketsScreen(onGoTab: _select, refresh: _myTicketsTick);
      default:
        return ProfileScreen(onGoTab: _select);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true, // konten tampak di balik nav kaca
      body: Stack(
        children: [
          for (var i = 0; i < _items.length; i++)
            if (_visited.contains(i))
              Positioned.fill(
                key: ValueKey(i),
                child: IgnorePointer(
                  ignoring: i != _index,
                  child: TickerMode(
                    enabled: i == _index,
                    child: AnimatedOpacity(
                      opacity: i == _index ? 1 : 0,
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOut,
                      child: AnimatedScale(
                        scale: i == _index ? 1 : 0.985,
                        duration: const Duration(milliseconds: 320),
                        curve: Curves.easeOutCubic,
                        child: _page(i),
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              boxShadow: AppColors.softShadow,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (var i = 0; i < _items.length; i++)
                        _NavButton(item: _items[i], selected: i == _index, onTap: () => _select(i)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Yang aktif memanjang jadi pil biru berlabel; lainnya hanya ikon.
class _NavButton extends StatelessWidget {
  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;
  const _NavButton({required this.item, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : AppColors.textSecondary;
    return Pressable(
      onTap: onTap,
      scale: 0.9,
      semanticLabel: item.label,
      child: AnimatedSize(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          decoration: BoxDecoration(
            gradient: selected ? AppColors.action : null,
            borderRadius: BorderRadius.circular(22),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.pool.withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(selected ? item.selectedIcon : item.icon, size: 22, color: color),
              if (selected) ...[
                const SizedBox(width: 6),
                Text(item.label,
                    maxLines: 1,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}