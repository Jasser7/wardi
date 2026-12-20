import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/theme.dart';
import '../../core/worship.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../widgets/common.dart';

/// Prayers that passed without being recorded. Each one can be marked as made
/// up (قضاء) from here, which is how the debt goes down.
class QadaScreen extends StatelessWidget {
  const QadaScreen({super.key, required this.store});

  final WardiStore store;

  @override
  Widget build(BuildContext context) {
    final data = store.data;
    final days = missedDays(data, store.today);
    final debt = days.fold(0, (total, day) => total + day.count);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
      children: [
        Panel(
          color: debt == 0
              ? null
              : (Theme.of(context).brightness == Brightness.dark
                    ? Palette.amber.withValues(alpha: 0.12)
                    : Palette.amberSoft),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: Palette.amber,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  debt == 0 ? Icons.check : Icons.history,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      debt == 0 ? 'مفيش قضاء عليك' : 'فاضل $debt صلاة قضاء',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: debt == 0 ? null : Palette.amber),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      debt == 0
                          ? 'كل صلاة فاتت عليك سجّلتها. كمّل كده.'
                          : 'دوس على الصلاة لما تقضيها وهيطلع من القائمة.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (days.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 40),
            child: EmptyState(
              icon: Icons.done_all,
              title: 'السجل نضيف',
              body: 'مفيش أيام فيها صلوات ناقصة من أول ما بدأت تستخدم التطبيق.',
            ),
          )
        else ...[
          SectionLabel('أيام فيها صلوات ناقصة (${days.length})'),
          for (final day in days.take(30)) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            arabicDate(parseDayKey(day.day)),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        Pill(text: '${day.count} ناقصة', color: Palette.amber),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final prayer in day.missing)
                          _QadaChip(
                            prayer: prayer,
                            onTap: () => store.markMadeUp(prayer, day: day.day),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (days.length > 30)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'باقي ${days.length - 30} يوم أقدم مش ظاهرين هنا.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ],
    );
  }
}

class _QadaChip extends StatelessWidget {
  const _QadaChip({required this.prayer, required this.onTap});

  final Prayer prayer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: dark ? Palette.darkSurface : Palette.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: dark ? Palette.darkLine : Palette.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              prayer.label,
              style: const TextStyle(
                fontFamily: 'PlexArabic',
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.replay, size: 13, color: Palette.amber),
          ],
        ),
      ),
    );
  }
}
