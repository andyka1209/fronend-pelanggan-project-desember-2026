import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../models/catalog_models.dart';
import '../services/api_service.dart';
import '../services/catalog_service.dart';
import '../utils/cloudinary.dart';
import '../utils/format.dart';
import '../widgets/app_components.dart';
import '../widgets/app_widgets.dart';
import '../widgets/motion.dart';
import 'ticket_detail_screen.dart';

class _Filters {
  final String? categoryId;
  final double? min;
  final double? max;
  const _Filters({this.categoryId, this.min, this.max});

  int get count => (categoryId != null ? 1 : 0) + (min != null || max != null ? 1 : 0);
}

class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key});

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  static const _sorts = [
    ('Newest', '-createdAt'),
    ('Cheapest', 'price'),
    ('Most expensive', '-price'),
    ('A–Z', 'name'),
  ];
  static const _limit = 12;

  final _search = TextEditingController();
  final _scroll = ScrollController();
  final _items = <TicketItem>[];
  final _today = Fmt.ymd(DateTime.now());
  Timer? _debounce;
  List<CategoryItem> _cats = const [];
  _Filters _filters = const _Filters();
  int _sort = 0, _page = 1, _req = 0;
  bool _loading = true, _loadingMore = false, _hasMore = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    CatalogService.categories().then((c) {
      if (mounted) setState(() => _cats = c);
    }).catchError((_) {});
    _load(reset: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // `_req` menandai permintaan terbaru: hasil permintaan lama diabaikan.
  Future<void> _load({bool reset = false}) async {
    final id = ++_req;
    if (reset) {
      _page = 1;
      _hasMore = true;
    }
    setState(() {
      if (reset) {
        _loading = true;
        _error = null;
      } else {
        _loadingMore = true;
      }
    });
    try {
      final data = await CatalogService.tickets(
        search: _search.text.trim(),
        categoryId: _filters.categoryId,
        minPrice: _filters.min,
        maxPrice: _filters.max,
        sort: _sorts[_sort].$2,
        validOn: _today,
        page: _page,
        limit: _limit,
      );
      if (!mounted || id != _req) return;
      setState(() {
        if (reset) _items.clear();
        _items.addAll(data);
        _hasMore = data.length == _limit;
      });
    } on ApiException catch (e) {
      if (!mounted || id != _req) return;
      if (reset) {
        setState(() {
          _items.clear();
          _error = e.displayMessage;
        });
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

  Future<void> _openFilters() async {
    final result = await showModalBottomSheet<_Filters>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FilterSheet(cats: _cats, initial: _filters),
    );
    if (result == null) return;
    setState(() => _filters = result);
    _load(reset: true);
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
                    Text('Buy Tickets',
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.ink)),
                    SizedBox(height: 2),
                    Text('Choose a ticket, date, and visit session.',
                        style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: _SearchBar(
                      controller: _search,
                      onChanged: (_) {
                        _debounce?.cancel();
                        _debounce = Timer(const Duration(milliseconds: 450), () => _load(reset: true));
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  _FilterButton(count: _filters.count, onTap: _openFilters),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _sorts.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => Center(
                  child: _ChoiceChip(
                    label: _sorts[i].$1,
                    selected: i == _sort,
                    onTap: () {
                      if (i == _sort) return;
                      setState(() => _sort = i);
                      _load(reset: true);
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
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
          for (var i = 0; i < 5; i++)
            const Padding(padding: EdgeInsets.only(bottom: 14), child: Skeleton(height: 116, radius: 24)),
        ],
      );
    }
    if (_error != null) {
      return StateMessage(
        icon: Icons.wifi_off_rounded,
        title: 'Failed to load tickets',
        message: _error,
        actionLabel: 'Try again',
        onAction: () => _load(reset: true),
      );
    }
    if (_items.isEmpty) {
      return StateMessage(
        icon: Icons.search_off_rounded,
        title: 'No tickets found',
        message: 'Try changing the keyword or filter.',
        actionLabel: _filters.count > 0 ? 'Reset filter' : null,
        onAction: () {
          setState(() => _filters = const _Filters());
          _load(reset: true);
        },
      );
    }
    return RefreshIndicator(
      color: AppColors.pool,
      onRefresh: () => _load(reset: true),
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
            padding: const EdgeInsets.only(bottom: 14),
            child: FadeSlideIn(
              key: ValueKey(t.id),
              index: i % _limit,
              child: _TicketRow(
                ticket: t,
                onTap: () => Navigator.of(context).push(smoothRoute(TicketDetailScreen(ticket: t))),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  const _SearchBar({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.only(left: 14, right: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
        boxShadow: AppColors.softShadow,
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Search tickets…',
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, v, __) => AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: v.text.isEmpty
                  ? const SizedBox(key: ValueKey('e'), width: 8)
                  : IconButton(
                      key: const ValueKey('c'),
                      icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textSecondary),
                      onPressed: () {
                        controller.clear();
                        onChanged('');
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const _FilterButton({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.92,
      semanticLabel: 'Filter',
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.line),
              boxShadow: AppColors.softShadow,
            ),
            child: const Icon(Icons.tune_rounded, color: AppColors.pool),
          ),
          if (count > 0)
            Positioned(
              right: 8,
              top: 8,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: AppColors.pool,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// Tanpa `alignment` supaya tetap pas di Wrap maupun ListView horizontal.
class _ChoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ChoiceChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.93,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.deep : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? AppColors.deep : AppColors.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.ink,
                )),
            if (selected) ...[
              const SizedBox(width: 6),
              const Icon(Icons.check_circle_rounded, size: 15, color: Colors.white),
            ],
          ],
        ),
      ),
    );
  }
}

class _TicketRow extends StatelessWidget {
  final TicketItem ticket;
  final VoidCallback onTap;
  const _TicketRow({required this.ticket, required this.onTap});

  Widget _placeholder() => Container(
        decoration: const BoxDecoration(gradient: AppColors.hero),
        child: Stack(
          children: [
            const Positioned.fill(child: Ripples()),
            Center(
              child: Icon(Icons.confirmation_number_rounded,
                  color: Colors.white.withValues(alpha: 0.32), size: 28),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final soldOut = ticket.stock <= 0;
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.line),
          boxShadow: const [
            BoxShadow(color: Color(0x120B2542), blurRadius: 16, offset: Offset(0, 6)),
            BoxShadow(color: Color(0x080B2542), blurRadius: 3, offset: Offset(0, 1)),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                width: 92,
                height: 92,
                child: ticket.imageUrl != null
                    ? Image.network(
                        cld(ticket.imageUrl!, w: 240, h: 240),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _placeholder(),
                        loadingBuilder: (_, child, p) => p == null ? child : _placeholder(),
                      )
                    : _placeholder(),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ticket.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.ink)),
                  if (ticket.description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(ticket.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(Fmt.rupiah(ticket.price),
                          style: kNumeric.copyWith(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          soldOut ? 'Sold out' : 'until ${Fmt.dateLong(ticket.validUntil)}',
                          textAlign: TextAlign.right,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: soldOut ? FontWeight.w800 : FontWeight.w500,
                            color: soldOut ? AppColors.danger : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  final List<CategoryItem> cats;
  final _Filters initial;
  const _FilterSheet({required this.cats, required this.initial});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String? _cat = widget.initial.categoryId;
  late final _min = TextEditingController(text: widget.initial.min?.round().toString() ?? '');
  late final _max = TextEditingController(text: widget.initial.max?.round().toString() ?? '');

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _apply() {
    var lo = double.tryParse(_min.text.trim());
    var hi = double.tryParse(_max.text.trim());
    if (lo != null && hi != null && hi < lo) {
      final t = lo;
      lo = hi;
      hi = t;
    }
    Navigator.pop(context, _Filters(categoryId: _cat, min: lo, max: hi));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(22, 12, 22, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Filter',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink)),
              const SizedBox(height: 18),
              const Text('Category', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ChoiceChip(label: 'All', selected: _cat == null, onTap: () => setState(() => _cat = null)),
                  for (final c in widget.cats)
                    _ChoiceChip(label: c.name, selected: _cat == c.id, onTap: () => setState(() => _cat = c.id)),
                ],
              ),
              const SizedBox(height: 20),
              const Text('Price range', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _min,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Min price', prefixText: 'Rp '),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _max,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Max price', prefixText: 'Rp '),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, const _Filters()),
                    child: const Text('Reset'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: GradientButton(label: 'Apply', onPressed: _apply)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}