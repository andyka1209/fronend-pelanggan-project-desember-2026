import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../models/catalog_models.dart';
import '../services/auth_service.dart';
import '../services/catalog_service.dart';
import '../services/hero_image_service.dart';
import '../services/notification_service.dart';
import '../utils/format.dart';
import '../widgets/app_components.dart';
import '../widgets/app_widgets.dart';
import '../widgets/hero_carousel.dart';
import '../widgets/motion.dart';
import '../widgets/sky.dart';
import '../widgets/user_avatar.dart';
import 'notifications_screen.dart';
import 'ticket_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  // Pindah tab dari Beranda (1 = Tiket, 2 = Sewa).
  final ValueChanged<int> onGoTab;
  const HomeScreen({super.key, required this.onGoTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Label chip -> parameter sort backend.
  static const _chips = [
    ('All', '-createdAt'),
    ('Cheapest', 'price'),
    ('Most expensive', '-price'),
    ('A–Z', 'name'),
  ];

  late String _today = Fmt.ymd(DateTime.now());
  late Future<List<String>> _hero = HeroImageService.fetch();
  late Future<List<CategoryItem>> _cats = CatalogService.categories();
  late Future<int> _sessions = _loadSessionCount();
  late Future<List<TicketItem>> _tickets = _loadTickets();
  int _chip = 0;

  Future<List<TicketItem>> _loadTickets() =>
      CatalogService.tickets(sort: _chips[_chip].$2, validOn: _today, limit: 10);

  // Jumlah sesi hari ini. Kalau hari ini kosong (kolam tutup), tampilkan
  // sesi terdekat yang masih buka agar kartu Beranda tidak terlihat mati.
  Future<int> _loadSessionCount() async {
    final today = await CatalogService.schedules(date: _today);
    if (today.isNotEmpty) return today.length;
    final upcoming = await CatalogService.schedules(limit: 20);
    return upcoming.length;
  }

  void _selectChip(int i) {
    if (i == _chip) return;
    setState(() {
      _chip = i;
      _tickets = _loadTickets();
    });
  }

  Future<void> _quiet(Future<dynamic> f) async {
    try {
      await f;
    } catch (_) {}
  }

  Future<void> _refresh() async {
    setState(() {
      _today = Fmt.ymd(DateTime.now());
      _hero = HeroImageService.fetch();
      _cats = CatalogService.categories();
      _sessions = _loadSessionCount();
      _tickets = _loadTickets();
    });
    await Future.wait<void>([_quiet(_hero), _quiet(_cats), _quiet(_sessions), _quiet(_tickets)]);
  }

  void _retryTickets() => setState(() => _tickets = _loadTickets());

  @override
  Widget build(BuildContext context) {
    final name = AuthService.currentUser?.name ?? 'Perenang';

    return SkyBackground(
      child: RefreshIndicator(
        color: AppColors.pool,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.only(bottom: kNavSpace + 8),
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: FadeSlideIn(
                  child: _TopBar(
                    name: name,
                    onProfile: () => widget.onGoTab(4),
                    onBell: () async {
                      await Navigator.of(context).push(
                        smoothRoute<void>(NotificationsScreen(onGoTab: widget.onGoTab)),
                      );
                      NotificationService.refreshUnread();
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: FadeSlideIn(
                index: 1,
                child: FutureBuilder<List<String>>(
                  future: _hero,
                  builder: (_, heroSnap) => HeroCarousel(
                    images: heroSnap.data ?? const [],
                    overlay: _HeroOverlay(
                      sessions: _sessions,
                      chips: [for (final c in _chips) c.$1],
                      selected: _chip,
                      onChip: _selectChip,
                      // TODO Batch 2: buka tab Tiket dengan kolom cari terfokus
                      onSearch: () => widget.onGoTab(1),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 26),
            _Categories(future: _cats, onTap: () => widget.onGoTab(1)),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: FadeSlideIn(
                index: 3,
                child: SectionHeader(
                  'Ticket picks',
                  actionLabel: 'View all',
                  onAction: () => widget.onGoTab(1),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                child: FutureBuilder<List<TicketItem>>(
                  key: ValueKey('tickets-$_chip-${_tickets.hashCode}'),
                  future: _tickets,
                  builder: (_, snap) {
                    if (snap.connectionState != ConnectionState.done) return const _TicketSkeleton();
                    if (snap.hasError) {
                      return _InlineError(
                        message: snap.error is Exception ? snap.error.toString() : 'Failed to load tickets.',
                        onRetry: _retryTickets,
                      );
                    }
                    final items = snap.data ?? const <TicketItem>[];
                    if (items.isEmpty) {
                      return const _InlineEmpty('No tickets are available today.');
                    }
                    return _TicketGrid(
                      items: items,
                      onTap: (t) => Navigator.of(context).push(smoothRoute(TicketDetailScreen(ticket: t))),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bar atas: avatar + sapaan + bel
// ---------------------------------------------------------------------------
class _TopBar extends StatelessWidget {
  final String name;
  final VoidCallback onProfile;
  final VoidCallback onBell;
  const _TopBar({required this.name, required this.onProfile, required this.onBell});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Avatar bisa diketuk: langsung ke tab Profil (tidak perlu lewat nav).
        Pressable(
          onTap: onProfile,
          scale: 0.92,
          semanticLabel: 'Open profile',
          child: UserAvatar(user: AuthService.currentUser, size: 46),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onProfile,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Hello,',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
              ],
            ),
          ),
        ),
        Pressable(
          onTap: onBell,
          scale: 0.9,
          semanticLabel: 'Notifications',
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: AppColors.softShadow,
                ),
                child: const Icon(Icons.notifications_none_rounded, color: AppColors.ink),
              ),
              Positioned(
                right: -3,
                top: -3,
                child: ValueListenableBuilder<int>(
                  valueListenable: NotificationService.unread,
                  builder: (_, n, __) => AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                    child: n == 0
                        ? const SizedBox(key: ValueKey(0))
                        : Container(
                            key: ValueKey(n),
                            constraints: const BoxConstraints(minWidth: 20),
                            height: 20,
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.danger,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: Text(n > 99 ? '99+' : '$n',
                                style: const TextStyle(
                                    fontSize: 10.5, fontWeight: FontWeight.w800, color: Colors.white)),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Isi kartu foto: jumlah sesi hari ini, search bar, chip sortir
// ---------------------------------------------------------------------------
class _HeroOverlay extends StatelessWidget {
  final Future<int> sessions;
  final List<String> chips;
  final int selected;
  final ValueChanged<int> onChip;
  final VoidCallback onSearch;

  const _HeroOverlay({
    required this.sessions,
    required this.chips,
    required this.selected,
    required this.onChip,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: FutureBuilder<int>(
                  future: sessions,
                  builder: (_, s) {
                    final n = s.data;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(Fmt.dateLong(Fmt.ymd(DateTime.now())),
                            style: TextStyle(fontSize: 12.5, color: Colors.white.withValues(alpha: 0.85))),
                        const SizedBox(height: 6),
                        Text(
                            n == null
                                ? (s.hasError ? '—' : '…')
                                : '$n',
                            style: const TextStyle(
                                fontSize: 44, height: 1, letterSpacing: -1, fontWeight: FontWeight.w700, color: Colors.white)),
                        const SizedBox(height: 4),
                        Text(n == null ? (s.hasError ? 'Failed to load sessions' : 'Loading sessions…') : 'sessions today',
                            style: TextStyle(fontSize: 13.5, letterSpacing: 0.2, color: Colors.white.withValues(alpha: 0.92))),
                      ],
                    );
                  },
                ),
              ),
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
                ),
                child: const Icon(Icons.pool_rounded, color: Colors.white, size: 22),
              ),
            ],
          ),
          const Spacer(),
          Pressable(
            onTap: onSearch,
            scale: 0.98,
            child: Container(
              height: 54,
              padding: const EdgeInsets.only(left: 16, right: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded, color: AppColors.textSecondary),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('Search tickets or sessions…',
                        style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                  ),
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.foam,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(Icons.tune_rounded, size: 19, color: AppColors.pool),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Beri ruang sisi supaya chip terakhir tidak ter potong tepi kartu.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                clipBehavior: Clip.none,
                itemCount: chips.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => _Chip(label: chips[i], selected: i == selected, onTap: () => onChip(i)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.92,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.deep : Colors.white.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: selected ? 0.0 : 0.35)),
        ),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
              if (selected) ...[
                const SizedBox(width: 6),
                const Icon(Icons.check_circle_rounded, size: 15, color: Colors.white),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kategori: kartu bertumpuk miring (kosong, nama dari backend)
// ---------------------------------------------------------------------------
class _Categories extends StatelessWidget {
  final Future<List<CategoryItem>> future;
  final VoidCallback onTap;
  const _Categories({required this.future, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<CategoryItem>>(
      future: future,
      builder: (_, snap) {
        final loading = snap.connectionState != ConnectionState.done;
        final items = snap.data ?? const <CategoryItem>[];
        if (!loading && items.isEmpty) return const SizedBox.shrink(); // kosong/gagal: sembunyikan
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Expanded(child: SectionTitle('Browse categories')),
                ],
              ),
            ),
            SizedBox(
              height: 142,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                clipBehavior: Clip.none,
                itemCount: loading ? 4 : items.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (_, i) => loading
                    ? const Skeleton(width: 92, height: 120, radius: 22)
                    : FadeSlideIn(
                        key: ValueKey(items[i].id),
                        index: i,
                        child: _StackedCategory(item: items[i], onTap: onTap),
                      ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StackedCategory extends StatelessWidget {
  final CategoryItem item;
  final VoidCallback onTap;
  const _StackedCategory({required this.item, required this.onTap});

  Widget _layer({required double angle, required double dx, required List<Color> colors, bool front = false}) {
    return Transform.translate(
      offset: Offset(dx, front ? 0 : -2),
      child: Transform.rotate(
        angle: angle,
        child: Container(
          width: 62,
          height: 82,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white, width: front ? 3 : 2),
            boxShadow: front
                ? const [BoxShadow(color: Color(0x260B2542), blurRadius: 12, offset: Offset(0, 5))]
                : const [BoxShadow(color: Color(0x140B2542), blurRadius: 6, offset: Offset(0, 2))],
          ),
          child: front
              ? Center(child: Icon(Icons.pool_rounded, color: Colors.white.withValues(alpha: 0.92), size: 26))
              : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: SizedBox(
        width: 92,
        child: Column(
          children: [
            SizedBox(
              width: 92,
              height: 104,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  _layer(angle: -0.22, dx: -13, colors: const [Color(0xFF9DD6F2), Color(0xFF6FBEE6)]),
                  _layer(angle: 0.20, dx: 13, colors: const [AppColors.aqua, AppColors.pool]),
                  _layer(angle: 0, dx: 0, colors: const [AppColors.pool, AppColors.deep], front: true),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kartu tiket dua kolom
// ---------------------------------------------------------------------------
class _TicketGrid extends StatelessWidget {
  final List<TicketItem> items;
  final ValueChanged<TicketItem> onTap;
  const _TicketGrid({required this.items, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < items.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: FadeSlideIn(
                    key: ValueKey(items[i].id),
                    index: i,
                    child: _TicketCard(ticket: items[i], onTap: () => onTap(items[i])),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: i + 1 < items.length
                      ? FadeSlideIn(
                          key: ValueKey(items[i + 1].id),
                          index: i + 1,
                          child: _TicketCard(ticket: items[i + 1], onTap: () => onTap(items[i + 1])),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _TicketCard extends StatelessWidget {
  final TicketItem ticket;
  final VoidCallback onTap;
  const _TicketCard({required this.ticket, required this.onTap});

  Widget _fallback() => Container(
        decoration: const BoxDecoration(gradient: AppColors.hero),
        child: Stack(
          children: [
            const Positioned.fill(child: Ripples()),
            Center(
              child: Icon(Icons.confirmation_number_rounded,
                  size: 46, color: Colors.white.withValues(alpha: 0.28)),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final soldOut = ticket.stock <= 0;
    return Pressable(
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: 0.78,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(color: Color(0x140B2542), blurRadius: 18, offset: Offset(0, 8)),
              BoxShadow(color: Color(0x0A0B2542), blurRadius: 4, offset: Offset(0, 1)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ticket.imageUrl != null
                    ? Image.network(
                        ticket.imageUrl!,
                        fit: BoxFit.cover,
                        cacheWidth: 700,
                        errorBuilder: (_, __, ___) => _fallback(),
                        loadingBuilder: (_, child, p) => p == null ? child : _fallback(),
                      )
                    : _fallback(),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0xCC0A2540)],
                      stops: [0.45, 1],
                    ),
                  ),
                ),
                if (soldOut)
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.dangerSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text('Habis',
                          style: TextStyle(
                              fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.danger)),
                    ),
                  ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(ticket.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 14.5,
                              height: 1.25,
                              letterSpacing: -0.1,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                      const SizedBox(height: 6),
                      // Harga ditanam di atas gradasi tanpa kotak, jadi tidak
                      // pernah terpotong walau judul dua baris.
                      Row(
                        children: [
                          Text(Fmt.rupiah(ticket.price),
                              style: kNumeric.copyWith(
                                  fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                          const Spacer(),
                          Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                            ),
                            child: const Icon(Icons.arrow_forward_rounded, size: 14, color: Colors.white),
                          ),
                        ],
                      ),
                    ],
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

class _TicketSkeleton extends StatelessWidget {
  const _TicketSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget row() => const Padding(
          padding: EdgeInsets.only(bottom: 14),
          child: Row(
            children: [
              Expanded(child: Skeleton(height: 190, radius: 26)),
              SizedBox(width: 14),
              Expanded(child: Skeleton(height: 190, radius: 26)),
            ],
          ),
        );
    return Column(children: [row(), row()]);
  }
}

class _InlineError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _InlineError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded, color: AppColors.danger),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ),
          TextButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}

class _InlineEmpty extends StatelessWidget {
  final String text;
  const _InlineEmpty(this.text);

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: Row(
        children: [
          const Icon(Icons.inbox_outlined, color: AppColors.pool),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
        ],
      ),
    );
  }
}
