import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../services/auth_service.dart';
import '../services/my_tickets_service.dart';
import '../services/notification_service.dart';
import '../widgets/app_components.dart';
import '../widgets/app_widgets.dart';
import '../widgets/motion.dart';
import '../widgets/sky.dart';
import '../widgets/user_avatar.dart';
import 'edit_profile_screen.dart';
import 'login_screen.dart';
import 'notifications_screen.dart';

// Tab terakhir: ringkasan akun, pintasan tiket & notifikasi, lalu logout.
class ProfileScreen extends StatefulWidget {
  final ValueChanged<int> onGoTab; // buka tab lain (1 = Tiket, 3 = Tiket Saya)
  const ProfileScreen({super.key, required this.onGoTab});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // null = belum dimuat / gagal; tidak menghalangi sisanya tampil.
  int? _activeTickets, _pendingTickets;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  Future<void> _loadCounts() async {
    final results = await Future.wait([
      MyTicketsService.count('paid'),
      MyTicketsService.count('pending'),
    ]);
    if (!mounted) return;
    setState(() {
      _activeTickets = results[0];
      _pendingTickets = results[1];
    });
  }

  Future<void> _refreshProfile() async {
    try {
      await AuthService.refreshProfile();
      if (mounted) setState(() {});
    } catch (_) {
      // Gagal memuat profil terbaru: tampilkan versi yang tersimpan.
    }
  }

  Future<void> _edit() async {
    await Navigator.of(context)
        .push(smoothRoute<void>(const EditProfileScreen()));
    if (mounted) _refreshProfile();
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context)
        .push(smoothRoute<void>(NotificationsScreen(onGoTab: widget.onGoTab)));
    NotificationService.refreshUnread();
  }

  Future<void> _logout() async {
    if (_busy) return;
    final yes = await confirmDialog(
      context,
      title: 'Sign out of your account?',
      message: 'You will need to sign in again to book and view tickets.',
      confirmLabel: 'Sign out',
      danger: true,
    );
    if (!yes || !mounted) return;
    setState(() => _busy = true);
    await AuthService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    final name = user?.name ?? 'Swimmer';

    return SkyBackground(
      child: RefreshIndicator(
        color: AppColors.pool,
        onRefresh: _refreshProfile,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, kNavSpace + 8),
          children: [
            FadeSlideIn(
              child: SoftCard(
                child: Row(
                  children: [
                    UserAvatar(
                      user: user,
                      size: 68,
                      borderWidth: 2.5,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user?.email ?? '-',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if ((user?.phone ?? '').isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              user!.phone!,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _edit,
                      icon: const Icon(
                        Icons.edit_rounded,
                        color: AppColors.pool,
                      ),
                      tooltip: 'Edit profile',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            FadeSlideIn(
              index: 1,
              child: Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'Active tickets',
                      value: _activeTickets,
                      icon: Icons.confirmation_number_rounded,
                      onTap: () => widget.onGoTab(3),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      label: 'Awaiting payment',
                      value: _pendingTickets,
                      icon: Icons.hourglass_bottom_rounded,
                      onTap: () => widget.onGoTab(3),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            FadeSlideIn(
              index: 2,
              child: SoftCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _MenuRow(
                      icon: Icons.local_activity_outlined,
                      label: 'My tickets',
                      onTap: () => widget.onGoTab(3),
                    ),
                    _MenuRow(
                      icon: Icons.pool_outlined,
                      label: 'Pool rental',
                      onTap: () => widget.onGoTab(2),
                    ),
                    _MenuRow(
                      icon: Icons.notifications_none_rounded,
                      label: 'Notifications',
                      badge: true,
                      onTap: _openNotifications,
                    ),
                    _MenuRow(
                      icon: Icons.edit_rounded,
                      label: 'Edit profile',
                      onTap: _edit,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            FadeSlideIn(
              index: 3,
              child: OutlinedButton.icon(
                onPressed: _busy ? null : _logout,
                icon: const Icon(Icons.logout_rounded, size: 20),
                label: Text(_busy ? 'Signing out…' : 'Sign out'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: AppColors.line),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// main.dart memasang NavigasiGate sebagai pintu login; sementara cukup pop semua
// layar supaya sesi diperiksa ulang.
class _StatCard extends StatelessWidget {
  final String label;
  // null = belum dimuat / gagal dimuat.
  final int? value;
  final IconData icon;
  final VoidCallback onTap;
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.pool),
          const SizedBox(height: 10),
          Text(
            value == null ? '–' : '$value',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool badge;
  final VoidCallback onTap;
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.foam,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 19, color: AppColors.pool),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ),
            if (badge)
              ValueListenableBuilder<int>(
                valueListenable: NotificationService.unread,
                builder: (_, n, __) => n == 0
                    ? const SizedBox.shrink()
                    : Container(
                        constraints: const BoxConstraints(minWidth: 20),
                        height: 20,
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.danger,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          n > 99 ? '99+' : '$n',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
              ),
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}


