import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/theme.dart';
import '../../core/worship.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../widgets/common.dart';

/// A month at a glance: which days were complete, how the salawat went, and
/// how often each prayer was on time.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.store});

  final WardiStore store;

  @override
  Widget build(BuildContext context) {
    final data = store.data;
    final month = lastDays(data, store.today, count: 30);
    final week = lastDays(data, store.today, count: 7);
    final dark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
      children: [
        Row(
          children: [
            StatTile(
              value: '${completeDays(data)}',
              label: 'يوم كامل (إجمالي)',
              color: Palette.brand,
              icon: Icons.event_available_outlined,
            ),
            const SizedBox(width: 8),
            StatTile(
              value: '${totalOnTime(data)}',
              label: 'في وقتها (إجمالي)',
              color: Palette.green,
              icon: Icons.check_circle_outline,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            StatTile(
              value: '${totalMadeUp(data)}',
              label: 'قضاء (إجمالي)',
              color: Palette.amber,
              icon: Icons.replay,
            ),
            const SizedBox(width: 8),
            StatTile(
              value: '${totalSalawat(data)}',
              label: 'صلاة على النبي (إجمالي)',
              color: Palette.gold,
              icon: Icons.favorite_outline,
            ),
          ],
        ),
        const SizedBox(height: 16),
        const SectionLabel('آخر ٣٠ يوم'),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HeatGrid(days: month),
              const SizedBox(height: 10),
              Row(
                children: [
                  _Legend(
                    color: dark ? Palette.darkLine : Palette.line,
                    label: 'مفيش',
                  ),
                  const SizedBox(width: 12),
                  _Legend(
                    color: Palette.brand.withValues(alpha: 0.55),
                    label: 'بعض الصلوات',
                  ),
                  const SizedBox(width: 12),
                  _Legend(color: Palette.brand, label: 'يوم كامل'),
                  const SizedBox(width: 12),
                  _Legend(color: Colors.transparent, label: 'قبل أول استخدام'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SectionLabel('الصلاة على النبي — آخر ٧ أيام'),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BarStrip(
                values: [for (final day in week) day.salawat],
                inactive: {
                  for (var i = 0; i < week.length; i++)
                    if (week[i].beforeFirstUse) i,
                },
                labels: [for (final day in week) '${parseDayKey(day.day).day}'],
                color: Palette.gold,
                target: data.salawatTarget,
              ),
              const SizedBox(height: 8),
              Text(
                'الهدف اليومي ${data.salawatTarget}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SectionLabel('الالتزام بالصلوات — آخر ٣٠ يوم'),
        Panel(
          child: Column(
            children: [
              for (var index = 0; index < allPrayers.length; index++) ...[
                if (index > 0) const SizedBox(height: 10),
                _PrayerRate(
                  prayer: allPrayers[index],
                  rate: onTimeRate(data, store.today, allPrayers[index]),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _PrayerRate extends StatelessWidget {
  const _PrayerRate({required this.prayer, required this.rate});

  final Prayer prayer;
  final double rate;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = rate >= 0.8
        ? Palette.green
        : rate >= 0.5
        ? Palette.gold
        : Palette.amber;
    return Row(
      children: [
        SizedBox(
          width: 56,
          child: Text(
            prayer.label,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: rate,
              minHeight: 8,
              backgroundColor: dark ? Palette.darkLine : Palette.line,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 38,
          child: Text(
            '${(rate * 100).round()}%',
            textAlign: TextAlign.left,
            style: TextStyle(
              fontFamily: 'PlexArabic',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
