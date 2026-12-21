import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/hijri.dart';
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
      // Bottom padding clears the navigation bar, so the last card never sits
      // under it when the list is scrolled all the way down.
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 48),
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                arabicDate(store.today),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 2),
              Text(
                hijriLabel(store.today),
                style: Theme.of(context).textTheme.bodySmall,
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The city sits on its own line with a pin, so it no longer
              // floats loose at the far end of the card.
              Row(
                children: [
                  Icon(
                    Icons.place_outlined,
                    size: 16,
                    color: dark ? Palette.darkMuted : Palette.muted,
                  ),
                  const SizedBox(width: 4),
                  DropdownButton<String>(
                    value: cityByKey(data.cityKey).key,
                    isDense: true,
                    iconSize: 18,
                    padding: EdgeInsets.zero,
                    underline: const SizedBox.shrink(),
                    style: TextStyle(
                      fontFamily: 'PlexArabic',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: dark ? Palette.darkMuted : Palette.muted,
                    ),
                    items: [
                      for (final city in egyptCities)
                        DropdownMenuItem(
                          value: city.key,
                          child: Text(city.label),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) store.setCity(value);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _nextPrayerText(store),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 2),
              Text(
                'الشروق ${formatTime(store.prayerTimes.sunrise)} · طريقة مصر',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 1),
              Text(
                'حساب فلكي بدون نت',
                style: TextStyle(
                  fontFamily: 'PlexArabic',
                  fontSize: 10,
                  color: dark ? Palette.darkMuted : Palette.muted,
                ),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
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
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: Palette.gold,
                          ),
                        ),
                        // The target is written once, in the line beside the
                        // ring, so the same number never sits in two places.
                        if (salawat > target)
                          Text(
                            'الهدف $target ✓',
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
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // The buttons take the card's whole width, in two even rows of
              // four: the additions on top, then the big addition beside the
              // three that take the count back. Nothing sits alone on a row.
              Row(
                children: [
                  for (final amount in const [1, 10, 25, 50]) ...[
                    if (amount != 1) const SizedBox(width: 6),
                    Expanded(
                      child: _QuickAdd(
                        label: '+$amount',
                        onTap: () => store.addSalawat(amount),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: _QuickAdd(
                      label: '+100',
                      onTap: () => store.addSalawat(100),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _QuickAdd(
                      label: '−1',
                      muted: true,
                      onTap: salawat == 0
                          ? null
                          : () => store.addSalawat(-1),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _QuickAdd(
                      label: 'تراجع',
                      muted: true,
                      onTap: store.canUndoSalawat
                          ? () => store.undoSalawat()
                          : null,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _QuickAdd(
                      label: 'تصفير',
                      muted: true,
                      onTap: salawat == 0
                          ? null
                          : () => store.resetSalawat(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SectionLabel('ورد القرآن'),
        Panel(
          key: const Key('khatma-card'),
          padding: khatma.active
              ? const EdgeInsets.all(14)
              : const EdgeInsets.fromLTRB(14, 10, 14, 10),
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
    final muted = dark ? Palette.darkMuted : Palette.muted;
    // Nothing can be recorded for a prayer whose time has not come yet: its
    // buttons stay visible but clearly out of reach.
    final locked = window == PrayerWindow.before;
    final hint = locked
        ? 'لسه ما جاش وقتها'
        : window == PrayerWindow.current
        ? 'وقتها دلوقتي'
        : 'وقتها عدى';
    // Tapping something out of reach says why, in a line that stays long
    // enough to read on a phone, instead of a tooltip or a dead tap.
    void explain(String message) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
        );
    }

    final lockedLine =
        'لسه ما جاش وقت ${prayer.label} — يبدأ ${formatTime(times.startOf(prayer))}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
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
                  size: 15,
                  color: state == PrayerState.onTime
                      ? Palette.green
                      : state == PrayerState.madeUp
                      ? Palette.amber
                      : muted,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  prayer.label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(
                formatTime(times.startOf(prayer)),
                style: TextStyle(
                  fontFamily: 'PlexArabic',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _MosqueChip(
                selected: inMosque,
                onTap: !inMosque && locked
                    ? () => explain(lockedLine)
                    : () => store.toggleMosque(prayer),
              ),
              const SizedBox(width: 6),
              StateChip(
                label: 'في وقتها',
                selected: state == PrayerState.onTime,
                color: Palette.green,
                soft: Palette.greenSoft,
                locked: locked && state != PrayerState.onTime,
                onTap:
                    state == PrayerState.onTime ||
                        window == PrayerWindow.current
                    ? () => store.toggleOnTime(prayer)
                    : locked
                    ? () => explain(lockedLine)
                    : null,
              ),
              const SizedBox(width: 6),
              StateChip(
                label: 'قضاء',
                selected: state == PrayerState.madeUp,
                color: Palette.amber,
                soft: Palette.amberSoft,
                locked: locked && state != PrayerState.madeUp,
                onTap: state == PrayerState.madeUp || window == PrayerWindow.after
                    ? () => store.markMadeUp(prayer)
                    : locked
                    ? () => explain(lockedLine)
                    : window == PrayerWindow.current
                    ? () => explain(
                        'القضاء بعد ما يعدي وقت ${prayer.label}',
                      )
                    : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hint,
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The mosque mark, with its name written next to the icon so the meaning is
/// on screen instead of waiting in a tooltip a phone never shows.
class _MosqueChip extends StatelessWidget {
  const _MosqueChip({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final idle = dark ? Palette.darkMuted : Palette.muted;
    return Semantics(
      button: true,
      selected: selected,
      label: 'صليتها في الجامع',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? Palette.brandSoft
                : (dark ? Palette.darkSurface : Palette.surface),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? Palette.brand
                  : (dark ? Palette.darkLine : Palette.line),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.mosque_outlined,
                size: 13,
                color: selected ? Palette.brand : idle,
              ),
              const SizedBox(width: 4),
              Text(
                'جامع',
                style: TextStyle(
                  fontFamily: 'PlexArabic',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: selected ? Palette.brand : idle,
                ),
              ),
            ],
          ),
        ),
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
    // The label itself says what the button does, so the meaning is on screen
    // rather than hidden behind a tooltip a phone never shows.
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      child: Opacity(
        opacity: onTap == null ? 0.45 : 1,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            alignment: Alignment.center,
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
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'PlexArabic',
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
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

/// A plan that has not started yet takes one slim line: it says what the
/// feature does and offers the one button that turns it on, without taking the
/// biggest card on the screen while it is empty.
class _NoPlan extends StatelessWidget {
  const _NoPlan({required this.store});

  final WardiStore store;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Icon(
          Icons.menu_book_outlined,
          size: 18,
          color: dark ? Palette.darkMuted : Palette.muted,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'مفيش ختمة شغالة',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text(
                'حدّد كام يوم عايز تختم فيهم.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // A small, quiet button: the card is a single line, so the button that
        // starts the plan should not shout louder than the card itself.
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 32),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
            textStyle: const TextStyle(
              fontFamily: 'PlexArabic',
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
            ),
          ),
          onPressed: () async {
            final plan = await showPlanDialog(context);
            if (plan != null) {
              await store.startPlan(days: plan.days, pages: plan.pages);
            }
          },
          child: const Text('ابدأ ختمة'),
        ),
      ],
    );
  }
}
