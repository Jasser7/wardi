import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/theme.dart';
import '../../core/worship.dart';
import '../../data/store.dart';
import '../dialogs.dart';
import '../widgets/common.dart';
import 'quran_reader_screen.dart';

/// The khatma: where the plan stands, what is owed today, and the last week of
/// reading.
class QuranScreen extends StatelessWidget {
  const QuranScreen({super.key, required this.store});

  final WardiStore store;

  @override
  Widget build(BuildContext context) {
    final data = store.data;
    final status = khatmaStatus(data, store.today);
    final dark = Theme.of(context).brightness == Brightness.dark;

    if (!status.active) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const SizedBox(height: 40),
          EmptyState(
            icon: Icons.menu_book_outlined,
            title: 'مفيش ختمة شغالة',
            body: 'اختار عدد الأيام، والتطبيق يقسّم 604 صفحة عليهم ويحسبلك ورد كل يوم.',
          ),
          const SizedBox(height: 18),
          Center(
            child: Wrap(
              spacing: 8,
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
          ),
        ],
      );
    }

    final history = lastDays(data, store.today, count: 7);
    final recent = [
      for (final day in history.reversed)
        if (day.pages > 0) day,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ProgressRing(
                    value: status.percent / 100,
                    size: 92,
                    color: Palette.brand,
                    track: dark ? Palette.darkLine : Palette.brandSoft,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${status.percent}%',
                          style: const TextStyle(
                            fontFamily: 'PlexArabic',
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: Palette.brand,
                          ),
                        ),
                        Text(
                          'خلصت',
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
                          status.done
                              ? 'الختمة خلصت'
                              : 'ورد النهاردة ${status.portionLeftToday} صفحة',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${status.pagesRead} من ${status.totalPages} صفحة',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            Pill(
                              text: status.behind
                                  ? 'متأخر ${status.behindBy}'
                                  : 'على الخطة',
                              color: status.behind
                                  ? Palette.amber
                                  : Palette.green,
                              icon: status.behind
                                  ? Icons.schedule
                                  : Icons.check_circle_outline,
                            ),
                            Pill(
                              text: '${status.daysLeft} يوم فاضل',
                              color: Palette.brand,
                              icon: Icons.event_outlined,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: status.percent / 100,
                  minHeight: 8,
                  backgroundColor: dark ? Palette.darkLine : Palette.line,
                  valueColor: const AlwaysStoppedAnimation(Palette.brand),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SectionLabel('سجّل قراءة'),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!status.done) ...[
                Text(
                  wirdRange(status).doneToday
                      ? 'ورد النهاردة كان ${wirdRange(status).label} وخلصته ✓'
                      : 'ورد النهاردة ${wirdRange(status).label}، وفاضل عليك ${wirdRange(status).leftLabel}.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => QuranReaderScreen(
                          store: store,
                          initialPage: wirdRange(status).next,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.menu_book_outlined, size: 18),
                    label: const Text('اقرأ ورد النهاردة من المصحف'),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: status.portionLeftToday == 0
                          ? null
                          : () => store.addPages(status.portionLeftToday),
                      child: Text(
                        status.portionLeftToday == 0
                            ? 'ورد النهاردة خلص'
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
              const SizedBox(height: 10),
              Text(
                'قرأت النهاردة ${status.readToday} صفحة، والورد الأصلي ${status.perDay} صفحة في اليوم.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SectionLabel('آخر ٧ أيام'),
        Panel(
          child: BarStrip(
            values: [for (final day in history) day.pages],
            labels: [for (final day in history) '${parseDayKey(day.day).day}'],
            color: Palette.brand,
            target: status.perDay,
          ),
        ),
        const SizedBox(height: 16),
        const SectionLabel('تفاصيل الخطة'),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Line(
                label: 'البداية',
                value: arabicDate(parseDayKey(data.planStartDay!)),
              ),
              _Line(label: 'المدة', value: '${status.totalDays} يوم'),
              _Line(label: 'الصفحات', value: '${status.totalPages} صفحة'),
              _Line(label: 'الورد اليومي', value: '${status.perDay} صفحة'),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final plan = await showPlanDialog(
                          context,
                          initialDays: data.planDays,
                          initialPages: data.planPages,
                        );
                        if (plan != null) {
                          await store.startPlan(
                            days: plan.days,
                            pages: plan.pages,
                          );
                        }
                      },
                      child: const Text('خطة جديدة'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextButton(
                      onPressed: () async {
                        final ok = await showConfirm(
                          context,
                          title: 'إنهاء الختمة؟',
                          body: 'هتتشال الخطة وسجل الصفحات. الصلوات وعدّاد الصلاة على النبي مش هيتأثروا.',
                          confirmLabel: 'إنهاء',
                          destructive: true,
                        );
                        if (ok) await store.clearPlan();
                      },
                      child: const Text('إنهاء الخطة'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (recent.isNotEmpty) ...[
          const SizedBox(height: 16),
          const SectionLabel('آخر القراءات'),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                for (var index = 0; index < recent.length; index++) ...[
                  if (index > 0) const Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            arabicDate(parseDayKey(recent[index].day)),
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                        Text(
                          '${recent[index].pages} صفحة',
                          style: const TextStyle(
                            fontFamily: 'PlexArabic',
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: Palette.brand,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Text(value, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}
