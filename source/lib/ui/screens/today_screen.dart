import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/prayer_times.dart';
import '../../core/theme.dart';
import '../../core/worship.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../dialogs.dart';
import '../widgets/common.dart';
import 'quran_reader_screen.dart';

/// The screen a person opens first: today's date, the five prayers, the
/// salawat counter, and today's Quran portion.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key, required this.store});

  final WardiStore store;

  @override
  Widget build(BuildContext context) {
    final data = store.data;
    final today = store.todayKey;
    final recorded = recordedCount(data, today);
    final streak = prayerStreak(data, store.today);
    final salawat = data.salawatOn(today);
    final target = data.salawatTarget;
    final khatma = khatmaStatus(data, store.today);
    final dark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                arabicDate(store.today),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 3),
              Text(
                recorded == allPrayers.length
                    ? 'يوم كامل، ربنا يبارك فيك.'
                    : 'فاضل ${allPrayers.length - recorded} صلوات النهاردة.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  Pill(
                    text: streak == 0 ? 'ابدأ سلسلة' : 'سلسلة $streak يوم',
                    color: streak == 0
                        ? (dark ? Palette.darkMuted : Palette.muted)
                        : Palette.gold,
                    icon: Icons.local_fire_department_outlined,
                  ),
                  Pill(
                    text: '$recorded/5 صلوات',
                    color: recorded == allPrayers.length
                        ? Palette.green
                        : Palette.brand,
                    icon: Icons.mosque_outlined,
                  ),
                  if (salawat >= target)
                    Pill(
                      text: 'ورد الصلاة على النبي خلص',
                      color: Palette.green,
                      icon: Icons.favorite_outline,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SectionLabel('مواقيت الصلاة'),
        Panel(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _nextPrayerText(store),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'حساب فلكي بدون نت · طريقة مصر · الشروق ${formatTime(store.prayerTimes.sunrise)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              DropdownButton<String>(
                value: cityByKey(data.cityKey).key,
                underline: const SizedBox.shrink(),
                items: [
                  for (final city in egyptCities)
                    DropdownMenuItem(value: city.key, child: Text(city.label)),
                ],
                onChanged: (value) {
                  if (value != null) store.setCity(value);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SectionLabel('صلوات النهاردة'),
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              for (var index = 0; index < allPrayers.length; index++) ...[
                if (index > 0) const Divider(),
                _PrayerRow(store: store, prayer: allPrayers[index], day: today),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SectionLabel('الصلاة على النبي'),
        Panel(
          child: Row(
            children: [
              ProgressRing(
                value: target == 0 ? 0 : salawat / target,
                size: 104,
                color: Palette.gold,
                track: dark ? Palette.darkLine : Palette.goldSoft,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$salawat',
                      style: const TextStyle(
                        fontFamily: 'PlexArabic',
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Palette.gold,
                      ),
                    ),
                    Text(
                      salawat > target ? 'الهدف $target ✓' : 'من $target',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      salawat > target
                          ? 'عدّيت هدفك بـ${salawat - target} — تقبّل الله'
                          : salawat == target
                          ? 'خلصت وردك النهاردة'
                          : 'فاضل ${target - salawat}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'عدّاد بسيط، مش لازم تسجّل كل مرة لوحدها.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final amount in const [1, 10, 25, 50, 100])
                          _QuickAdd(
                            label: '+$amount',
                            onTap: () => store.addSalawat(amount),
                          ),
                        _QuickAdd(
                          label: 'تراجع',
                          muted: true,
                          onTap: store.canUndoSalawat
                              ? () => store.undoSalawat()
                              : null,
                        ),
                        _QuickAdd(
                          label: '−1',
                          muted: true,
                          onTap: salawat == 0
                              ? null
                              : () => store.addSalawat(-1),
                        ),
                        _QuickAdd(
                          label: 'تصفير',
                          muted: true,
                          onTap: salawat == 0
                              ? null
                              : () => store.resetSalawat(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SectionLabel('ورد القرآن'),
        Panel(
          child: khatma.active
              ? _KhatmaToday(store: store, status: khatma)
              : _NoPlan(store: store),
        ),
      ],
    );
  }
}

String _nextPrayerText(WardiStore store) {
  final times = store.prayerTimes;
  for (final prayer in allPrayers) {
    final window = store.windowFor(prayer);
    if (window == PrayerWindow.current) {
      return '${prayer.label} دلوقتي · ${formatTime(times.startOf(prayer))}';
    }
    if (window == PrayerWindow.before) {
      return 'الصلاة الجاية ${prayer.label} · ${formatTime(times.startOf(prayer))}';
    }
  }
  return 'الفجر بكرة · ${formatTime(times.nextFajr)}';
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({
    required this.store,
    required this.prayer,
    required this.day,
  });

  final WardiStore store;
  final Prayer prayer;
  final String day;

  @override
  Widget build(BuildContext context) {
    final state = store.data.stateOn(day, prayer);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final times = store.prayerTimes;
    final window = store.windowFor(prayer);
    final inMosque = store.data.inMosque(day, prayer);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: state == PrayerState.onTime
                  ? Palette.greenSoft
                  : state == PrayerState.madeUp
                  ? Palette.amberSoft
                  : (dark ? Palette.darkLine : Palette.background),
              shape: BoxShape.circle,
            ),
            child: Icon(
              state == PrayerState.onTime
                  ? Icons.check
                  : state == PrayerState.madeUp
                  ? Icons.replay
                  : Icons.circle_outlined,
              size: 16,
              color: state == PrayerState.onTime
                  ? Palette.green
                  : state == PrayerState.madeUp
                  ? Palette.amber
                  : (dark ? Palette.darkMuted : Palette.muted),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  prayer.label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  '${formatTime(times.startOf(prayer))} · ${window == PrayerWindow.before
                      ? 'لسه ما جاش وقتها'
                      : window == PrayerWindow.current
                      ? 'وقتها دلوقتي'
                      : 'وقتها عدى'}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'صليتها في الجامع',
            onPressed: !inMosque && window == PrayerWindow.before
                ? null
                : () => store.toggleMosque(prayer),
            icon: Icon(
              Icons.mosque_outlined,
              size: 19,
              color: inMosque
                  ? Palette.brand
                  : (dark ? Palette.darkMuted : Palette.muted),
            ),
          ),
          StateChip(
            label: 'في وقتها',
            selected: state == PrayerState.onTime,
            color: Palette.green,
            soft: Palette.greenSoft,
            onTap: state == PrayerState.onTime || window == PrayerWindow.current
                ? () => store.toggleOnTime(prayer)
                : null,
          ),
          const SizedBox(width: 6),
          StateChip(
            label: 'قضاء',
            selected: state == PrayerState.madeUp,
            color: Palette.amber,
            soft: Palette.amberSoft,
            onTap: state == PrayerState.madeUp || window == PrayerWindow.after
                ? () => store.markMadeUp(prayer)
                : null,
          ),
        ],
      ),
    );
  }
}

class _QuickAdd extends StatelessWidget {
  const _QuickAdd({
    required this.label,
    required this.onTap,
    this.muted = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = muted
        ? (dark ? Palette.darkMuted : Palette.muted)
        : Palette.gold;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: muted
              ? (dark ? Palette.darkSurface : Palette.surface)
              : (dark
                    ? Palette.gold.withValues(alpha: 0.16)
                    : Palette.goldSoft),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: dark ? Palette.darkLine : Palette.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'PlexArabic',
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ),
    );
  }
}

class _KhatmaToday extends StatelessWidget {
  const _KhatmaToday({required this.store, required this.status});

  final WardiStore store;
  final KhatmaStatus status;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                status.done
                    ? 'خلصت الختمة، تقبّل الله.'
                    : status.started
                    ? status.todayWirdTitle
                    : 'الخطة بتبدأ ${shortDate(parseDayKey(store.data.planStartDay!))}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            if (status.behind)
              Pill(
                text: 'متأخر ${status.behindBy} صفحة',
                color: Palette.amber,
                icon: Icons.schedule,
              )
            else if (!status.done)
              Pill(
                text: 'على الخطة',
                color: Palette.green,
                icon: Icons.check_circle_outline,
              ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: status.percentFraction,
            minHeight: 8,
            backgroundColor: dark ? Palette.darkLine : Palette.line,
            valueColor: const AlwaysStoppedAnimation(Palette.brand),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'قرأت ${status.pagesRead} من ${status.totalPages} صفحة · فاضل ${status.remaining} · ${status.daysLeft} يوم',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (!status.done) ...[
          const SizedBox(height: 6),
          Text(
            wirdRange(status).doneToday
                ? 'ورد النهاردة كان ${wirdRange(status).label} وخلصته ✓'
                : 'ورد النهاردة ${wirdRange(status).label}، وفاضل عليك ${wirdRange(status).leftLabel}.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: status.done
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => QuranReaderScreen(
                            store: store,
                            initialPage: wirdRange(status).next,
                          ),
                        ),
                      ),
                icon: const Icon(Icons.menu_book_outlined, size: 18),
                label: const Text('اقرأ ورد النهاردة'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: status.portionLeftToday == 0
                    ? null
                    : () => store.addPages(status.portionLeftToday),
                child: Text(
                  status.portionLeftToday == 0
                      ? 'خلصت ورد النهاردة'
                      : 'خلصت ورد النهاردة (${status.portionLeftToday})',
                ),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () async {
                final pages = await showPagesDialog(
                  context,
                  title: 'زوّد صفحات',
                );
                if (pages != null) await store.addPages(pages);
              },
              child: const Text('+ صفحات'),
            ),
            if (store.canUndoPages) ...[
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => store.undoPages(),
                child: const Text('تراجع'),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _NoPlan extends StatelessWidget {
  const _NoPlan({required this.store});

  final WardiStore store;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('مفيش ختمة شغالة', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 2),
        Text(
          'حدّد كام يوم عايز تختم فيهم، والتطبيق يقسّملك الصفحات ويظبطلك الورد كل يوم.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            FilledButton(
              onPressed: () async {
                final plan = await showPlanDialog(context);
                if (plan != null) {
                  await store.startPlan(days: plan.days, pages: plan.pages);
                }
              },
              child: const Text('ابدأ ختمة'),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => QuranReaderScreen(store: store),
                ),
              ),
              icon: const Icon(Icons.menu_book_outlined, size: 18),
              label: const Text('افتح المصحف'),
            ),
          ],
        ),
      ],
    );
  }
}
