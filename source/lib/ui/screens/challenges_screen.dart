import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../core/worship.dart';
import '../../data/store.dart';
import '../widgets/common.dart';

class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key, required this.store});
  final WardiStore store;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
      children: [
        Text(
          'ثبات صغير كل يوم يبني عادة كبيرة.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 14),
        for (final kind in ChallengeKind.values) ...[
          _ChallengeCard(store: store, kind: kind),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({required this.store, required this.kind});
  final WardiStore store;
  final ChallengeKind kind;

  @override
  Widget build(BuildContext context) {
    final status = challengeStatus(store.data, kind, store.today);
    final icon = kind == ChallengeKind.fajr
        ? Icons.dark_mode_outlined
        : Icons.mosque_outlined;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Palette.brand, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  kind.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (status.badge > 0)
                Pill(
                  text: 'شارة ${status.badge} يوم',
                  color: Palette.gold,
                  icon: Icons.trending_up,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(kind.body, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: status.successDays / 30,
            minHeight: 9,
            borderRadius: BorderRadius.circular(8),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Pill(
                text: '${status.successDays}/30 يوم ناجح',
                color: Palette.brand,
                icon: Icons.check_circle_outline,
              ),
              Pill(
                text: 'سلسلة ${status.streak} يوم',
                color: Palette.gold,
                icon: Icons.local_fire_department_outlined,
              ),
              Pill(
                text: !status.started
                    ? 'لسه ما بدأش'
                    : status.doneToday
                    ? 'النهاردة اتعملت'
                    : 'النهاردة لسه',
                color: status.doneToday ? Palette.green : Palette.amber,
                icon: status.doneToday ? Icons.check : Icons.schedule,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            status.encouragement,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => status.started
                ? store.restartChallenge(kind)
                : store.startChallenge(kind),
            child: Text(
              status.started ? 'ابدأ التحدي من جديد' : 'ابدأ التحدي النهاردة',
            ),
          ),
        ],
      ),
    );
  }
}
