import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../models/catalog_models.dart';
import '../services/api_service.dart';
import '../services/catalog_service.dart';
import '../services/pool_service.dart';
import '../utils/format.dart';
import '../widgets/app_components.dart';
import '../widgets/app_widgets.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/day_strip.dart';
import '../widgets/kv_row.dart';
import '../widgets/motion.dart';

// Form pengajuan: tanggal -> sesi -> jumlah peserta -> catatan -> ajukan.
class PoolRequestView extends StatefulWidget {
  final VoidCallback onSubmitted;
  const PoolRequestView({super.key, required this.onSubmitted});

  @override
  State<PoolRequestView> createState() => _PoolRequestViewState();
}

class _PoolRequestViewState extends State<PoolRequestView> {
  late final List<DateTime> _days = _buildDays();
  late DateTime _date = _days.first;
  late Future<List<ScheduleItem>> _sessions = CatalogService.schedules(date: Fmt.ymd(_date));
  ScheduleItem? _session;
  int _count = 10;
  final _notes = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  List<DateTime> _buildDays() {
    final n = DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    return [for (var i = 0; i < 21; i++) today.add(Duration(days: i))];
  }

  int get _maxPeople {
    final c = _session?.capacity ?? 1;
    return c < 1 ? 1 : (c > 500 ? 500 : c);
  }

  void _pickDate(DateTime d) {
    setState(() {
      _date = d;
      _session = null;
      _error = null;
      _sessions = CatalogService.schedules(date: Fmt.ymd(d));
    });
  }

  void _pickSession(ScheduleItem s) {
    setState(() {
      _session = s;
      _error = null;
      if (_count > _maxPeople) _count = _maxPeople;
    });
  }

  Future<void> _openCalendar() async {
    final n = DateTime.now();
    final first = DateTime(n.year, n.month, n.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: first,
      lastDate: first.add(const Duration(days: 180)),
    );
    if (picked != null) _pickDate(picked);
  }

  Future<void> _submit() async {
    final s = _session;
    if (s == null || _busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await PoolService.request(scheduleId: s.id, participants: _count, notes: _notes.text);
      if (!mounted) return;
      widget.onSubmitted();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.displayMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _session;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, kNavSpace + 16),
      children: [
        const FadeSlideIn(child: _Flow()),
        const SizedBox(height: 22),
        FadeSlideIn(
          index: 1,
          child: Row(
            children: [
              const Expanded(child: SectionTitle('Pick a date')),
              IconButton(
                onPressed: _openCalendar,
                icon: const Icon(Icons.calendar_month_rounded, color: AppColors.pool),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        FadeSlideIn(index: 2, child: DayStrip(days: _days, selected: _date, onSelect: _pickDate)),
        const SizedBox(height: 8),
        Text(Fmt.dateLong(Fmt.ymd(_date)),
            style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
        const SizedBox(height: 22),
        const FadeSlideIn(index: 3, child: SectionTitle('Pick a session')),
        const SizedBox(height: 10),
        FutureBuilder<List<ScheduleItem>>(
          key: ValueKey(Fmt.ymd(_date)),
          future: _sessions,
          builder: (_, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Column(
                children: [
                  Skeleton(height: 84, radius: 22),
                  SizedBox(height: 10),
                  Skeleton(height: 84, radius: 22),
                ],
              );
            }
            if (snap.hasError) {
              return const InfoBanner(icon: Icons.wifi_off_rounded, text: 'Failed to load sessions. Pick a date again.');
            }
            final list = snap.data ?? const <ScheduleItem>[];
            if (list.isEmpty) {
              return const InfoBanner(
                  icon: Icons.info_outline_rounded, text: 'No sessions available on this date.');
            }
            return Column(
              children: [
                for (var i = 0; i < list.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: FadeSlideIn(
                      key: ValueKey(list[i].id),
                      index: i,
                      distance: 16,
                      child: _SlotTile(
                        s: list[i],
                        selected: s?.id == list[i].id,
                        onTap: () => _pickSession(list[i]),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: s == null
              ? const SizedBox(width: double.infinity)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 14),
                    const SectionTitle('Number of participants'),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _RoundBtn(Icons.remove_rounded, _count > 1, () => setState(() => _count--)),
                        Expanded(
                          child: Slider(
                            min: 1,
                            max: _maxPeople.toDouble(),
                            value: _count.toDouble().clamp(1, _maxPeople.toDouble()),
                            onChanged: (v) => setState(() => _count = v.round()),
                          ),
                        ),
                        _RoundBtn(Icons.add_rounded, _count < _maxPeople, () => setState(() => _count++)),
                      ],
                    ),
                    Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: Text('$_count people',
                            key: ValueKey(_count),
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const SectionTitle('Notes (optional)'),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _notes,
                      maxLines: 3,
                      maxLength: 500,
                      decoration: const InputDecoration(hintText: 'e.g. birthday party, office gathering…'),
                    ),
                    const SizedBox(height: 10),
                    SoftCard(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                      child: Column(
                        children: [
                          KvRow('Date', Fmt.dateLong(Fmt.ymd(_date))),
                          KvRow('Session', '${s.name} · ${Fmt.time(s.startTime)}–${Fmt.time(s.endTime)}'),
                          KvRow('Participants', '$_count people'),
                          const Divider(height: 18, color: AppColors.line),
                          KvRow('Rental price', Fmt.rupiah(s.rentalPrice), strong: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
        ),
        AuthError(_error),
        GradientButton(
          label: 'Request rental',
          icon: Icons.send_rounded,
          loading: _busy,
          onPressed: s == null ? null : _submit,
        ),
        const SizedBox(height: 10),
        const Text(
          'The request is reviewed by the admin first. Payment opens only after approval.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

// Alur tiga langkah + catatan harga.
class _Flow extends StatelessWidget {
  const _Flow();

  Widget _step(int n, String label) => Expanded(
        child: Column(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.foam,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.line),
              ),
              child: Text('$n',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.pool)),
            ),
            const SizedBox(height: 7),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11.5, height: 1.3, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
          ],
        ),
      );

  Widget _line() => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Container(width: 22, height: 2, color: AppColors.line),
      );

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [_step(1, 'Request session'), _line(), _step(2, 'Approved by admin'), _line(), _step(3, 'Pay')],
          ),
          const SizedBox(height: 12),
          const Text(
            'The rental price covers the whole pool per session, regardless of the number of participants.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _SlotTile extends StatelessWidget {
  final ScheduleItem s;
  final bool selected;
  final VoidCallback onTap;
  const _SlotTile({required this.s, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final reason = s.rentalPrice <= 0
        ? 'Not available for rental'
        : (s.booked > 0 ? 'Tickets already sold' : null);
    final ok = reason == null;
    return Opacity(
      opacity: ok ? 1 : 0.55,
      child: Pressable(
        onTap: ok ? onTap : null,
        scale: 0.98,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected ? AppColors.foam : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? AppColors.pool : AppColors.line, width: selected ? 1.6 : 1),
          ),
          child: Row(
            children: [
              Container(
                width: 62,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(gradient: AppColors.brand, borderRadius: BorderRadius.circular(16)),
                child: Column(
                  children: [
                    Text(Fmt.time(s.startTime),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
                    Icon(Icons.more_vert_rounded, size: 14, color: Colors.white.withValues(alpha: 0.8)),
                    Text(Fmt.time(s.endTime),
                        style: TextStyle(fontSize: 12.5, color: Colors.white.withValues(alpha: 0.9))),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.name,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.ink)),
                    const SizedBox(height: 3),
                    Text(ok ? 'Whole pool · capacity ${s.capacity}' : reason,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: ok ? FontWeight.w500 : FontWeight.w700,
                          color: ok ? AppColors.textSecondary : AppColors.danger,
                        )),
                    if (ok) ...[
                      const SizedBox(height: 4),
                      Text(Fmt.rupiah(s.rentalPrice),
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.pool)),
                    ],
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Icon(
                  ok ? (selected ? Icons.check_circle_rounded : Icons.circle_outlined) : Icons.lock_outline_rounded,
                  key: ValueKey('$ok-$selected'),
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

class _RoundBtn extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;
  const _RoundBtn(this.icon, this.enabled, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: enabled ? onTap : null,
      scale: 0.88,
      child: Opacity(
        opacity: enabled ? 1 : 0.4,
        child: Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(color: AppColors.foam, shape: BoxShape.circle),
          child: Icon(icon, color: AppColors.pool),
        ),
      ),
    );
  }
}