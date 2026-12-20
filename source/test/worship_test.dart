import 'package:flutter_test/flutter_test.dart';
import 'package:wardi/core/dates.dart';
import 'package:wardi/core/worship.dart';
import 'package:wardi/data/models.dart';

final today = DateTime(2026, 12, 19);

WardiData dataWith({String? firstDay}) =>
    WardiData(firstDay: firstDay ?? dayKey(today));

void fillDay(
  WardiData data,
  DateTime day, {
  PrayerState state = PrayerState.onTime,
}) {
  for (final prayer in allPrayers) {
    data.setState(dayKey(day), prayer, state);
  }
}

void main() {
  group('day keys and dates', () {
    test('a day key round-trips and sorts', () {
      expect(dayKey(DateTime(2026, 1, 5)), '2026-01-05');
      expect(parseDayKey('2026-01-05'), DateTime(2026, 1, 5));
      expect(isValidDayKey('2026-02-30'), isFalse);
      expect(isValidDayKey('2026-02-28'), isTrue);
      expect(isValidDayKey('19-12-2026'), isFalse);
    });

    test('shifting a day crosses months and years', () {
      expect(shiftDay('2026-12-31', 1), '2027-01-01');
      expect(shiftDay('2026-03-01', -1), '2026-02-28');
    });

    test('days between counts calendar days, not hours', () {
      expect(daysBetween(DateTime(2026, 12, 1), DateTime(2026, 12, 19)), 18);
      expect(daysBetween(DateTime(2026, 12, 19), DateTime(2026, 12, 19)), 0);
      expect(daysBetween(DateTime(2026, 12, 19), DateTime(2026, 12, 1)), -18);
    });
  });

  group('prayers', () {
    test('recording a state and clearing it', () {
      final data = dataWith();
      data.setState(dayKey(today), Prayer.fajr, PrayerState.onTime);
      expect(data.stateOn(dayKey(today), Prayer.fajr), PrayerState.onTime);
      expect(recordedCount(data, dayKey(today)), 1);
      data.setState(dayKey(today), Prayer.fajr, null);
      expect(data.stateOn(dayKey(today), Prayer.fajr), isNull);
      expect(data.prayers, isEmpty);
    });

    test('a day is complete only when all five are recorded', () {
      final data = dataWith();
      for (final prayer in allPrayers.take(4)) {
        data.setState(dayKey(today), prayer, PrayerState.onTime);
      }
      expect(dayComplete(data, dayKey(today)), isFalse);
      data.setState(dayKey(today), Prayer.isha, PrayerState.madeUp);
      expect(dayComplete(data, dayKey(today)), isTrue);
      expect(onTimeCount(data, dayKey(today)), 4);
    });

    test('streak counts back over complete days and stops at a gap', () {
      final data = dataWith();
      fillDay(data, today);
      fillDay(data, today.subtract(const Duration(days: 1)));
      fillDay(data, today.subtract(const Duration(days: 2)));
      expect(prayerStreak(data, today), 3);
      fillDay(data, today.subtract(const Duration(days: 5)));
      expect(prayerStreak(data, today), 3);
    });

    test('an incomplete today does not break the streak yet', () {
      final data = dataWith();
      fillDay(data, today.subtract(const Duration(days: 1)));
      fillDay(data, today.subtract(const Duration(days: 2)));
      expect(prayerStreak(data, today), 2);
    });

    test('an incomplete yesterday breaks the streak', () {
      final data = dataWith();
      fillDay(data, today.subtract(const Duration(days: 2)));
      expect(prayerStreak(data, today), 0);
    });

    test('salawat streak follows the daily target', () {
      final data = dataWith();
      data.salawatTarget = 200;
      data.addSalawat(dayKey(today.subtract(const Duration(days: 1))), 200);
      data.addSalawat(dayKey(today.subtract(const Duration(days: 2))), 250);
      expect(salawatStreak(data, today), 2);
      data.addSalawat(dayKey(today), 200);
      expect(salawatStreak(data, today), 3);
    });
  });

  group('qada', () {
    test('past days with missing prayers become debt, today does not', () {
      final data = WardiData(
        firstDay: dayKey(today.subtract(const Duration(days: 3))),
      );
      data.setState(
        dayKey(today.subtract(const Duration(days: 1))),
        Prayer.fajr,
        PrayerState.onTime,
      );
      final days = missedDays(data, today);
      expect(days.length, 3);
      expect(days.first.day, dayKey(today.subtract(const Duration(days: 1))));
      expect(days.first.count, 4);
      expect(qadaDebt(data, today), 4 + 5 + 5);
    });

    test('marking a prayer as made up removes it from the debt', () {
      final data = WardiData(
        firstDay: dayKey(today.subtract(const Duration(days: 1))),
      );
      expect(qadaDebt(data, today), 5);
      data.setState(
        dayKey(today.subtract(const Duration(days: 1))),
        Prayer.isha,
        PrayerState.madeUp,
      );
      expect(qadaDebt(data, today), 4);
      expect(totalMadeUp(data), 1);
    });

    test('no first day means no debt to show', () {
      expect(missedDays(WardiData(), today), isEmpty);
    });
  });

  group('khatma plan', () {
    test('a 30 day plan splits 604 pages evenly', () {
      final data = dataWith();
      data.startPlan(startDay: dayKey(today), days: 30, pages: 604);
      final status = khatmaStatus(data, today);
      expect(status.active, isTrue);
      expect(status.started, isTrue);
      expect(status.perDay, 21);
      expect(status.portionLeftToday, 21);
      expect(status.daysLeft, 29);
      expect(status.percent, 0);
    });

    test('today’s portion is fixed at the start of today', () {
      final data = dataWith();
      data.startPlan(startDay: dayKey(today), days: 30, pages: 604);
      data.addPages(dayKey(today), 10);
      final status = khatmaStatus(data, today);
      expect(status.readToday, 10);
      // Today's portion was 21 pages this morning; logging 10 of them
      // leaves 11, it does not shrink the portion to 20.
      expect(status.portionToday, 21);
      expect(status.portionLeftToday, 11);
      expect(status.pagesRead, 10);
    });

    test('falling behind raises today’s portion', () {
      final data = dataWith();
      final start = today.subtract(const Duration(days: 10));
      data.startPlan(startDay: dayKey(start), days: 30, pages: 604);
      final status = khatmaStatus(data, today);
      expect(status.behind, isTrue);
      expect(status.behindBy, status.expected);
      // 604 pages over 30 days, 10 full days due before today, nothing read yet.
      expect(status.expected, (604 * 10 / 30).ceil());
      expect(status.portionLeftToday, greaterThan(status.perDay));
    });

    test('reading ahead is reported as ahead, not behind', () {
      final data = dataWith();
      final start = today.subtract(const Duration(days: 5));
      data.startPlan(startDay: dayKey(start), days: 30, pages: 604);
      data.addPages(dayKey(today), 200);
      final status = khatmaStatus(data, today);
      expect(status.behind, isFalse);
      expect(status.behindBy, lessThan(0));
      expect(status.portionLeftToday, 0);
    });

    test(
      'small progress is not rounded away and finished wird is labelled',
      () {
        final data = dataWith();
        data.startPlan(startDay: dayKey(today), days: 365, pages: 604);
        data.addPages(dayKey(today), 3);
        final status = khatmaStatus(data, today);
        expect(status.portionToday, 2);
        expect(status.portionLeftToday, 0);
        expect(status.percentLabel, '0.5%');
        expect(status.percentFraction, closeTo(3 / 604, 0.0001));
        expect(status.todayWirdTitle, 'خلصت ورد النهاردة ✓');
      },
    );

    test('finishing the plan clamps at 100 percent and asks for nothing', () {
      final data = dataWith();
      data.startPlan(startDay: dayKey(today), days: 30, pages: 604);
      data.addPages(dayKey(today), 604);
      final status = khatmaStatus(data, today);
      expect(status.done, isTrue);
      expect(status.percent, 100);
      expect(status.remaining, 0);
      expect(status.portionLeftToday, 0);
    });

    test('a plan that starts tomorrow has not started yet', () {
      final data = dataWith();
      data.startPlan(
        startDay: dayKey(today.add(const Duration(days: 1))),
        days: 10,
        pages: 100,
      );
      final status = khatmaStatus(data, today);
      expect(status.started, isFalse);
      expect(status.expected, 0);
      expect(status.portionLeftToday, 10);
    });

    test('no plan means an idle status', () {
      expect(khatmaStatus(WardiData(), today).active, isFalse);
    });
  });

  group('statistics', () {
    test('last days come oldest first and end today', () {
      final data = dataWith();
      fillDay(data, today);
      final days = lastDays(data, today, count: 7);
      expect(days.length, 7);
      expect(days.last.day, dayKey(today));
      expect(days.last.complete, isTrue);
      expect(days.first.prayers, 0);
    });

    test('on time rate only counts on-time prayers', () {
      final data = dataWith();
      data.setState(dayKey(today), Prayer.fajr, PrayerState.onTime);
      data.setState(
        dayKey(today.subtract(const Duration(days: 1))),
        Prayer.fajr,
        PrayerState.madeUp,
      );
      expect(onTimeRate(data, today, Prayer.fajr, days: 2), 0.5);
      expect(
        onTimeRate(data, today, Prayer.fajr, days: 30),
        0.5,
      ); // only 2 days since first use are counted
    });
  });

  group('challenges', () {
    test('fajr and mosque progress, streak and badge', () {
      final data = WardiData(
        firstDay: dayKey(today.subtract(const Duration(days: 6))),
      );
      data.challengeStarts['fajr'] = dayKey(
        today.subtract(const Duration(days: 6)),
      );
      data.challengeStarts['mosque'] = dayKey(
        today.subtract(const Duration(days: 6)),
      );
      for (var i = 0; i < 7; i++) {
        final day = dayKey(today.subtract(Duration(days: i)));
        data.setState(day, Prayer.fajr, PrayerState.onTime);
        data.toggleMosque(day, Prayer.dhuhr);
      }
      final fajr = challengeStatus(data, ChallengeKind.fajr, today);
      final mosque = challengeStatus(data, ChallengeKind.mosque, today);
      expect(fajr.successDays, 7);
      expect(fajr.streak, 7);
      expect(fajr.badge, 7);
      expect(mosque.successDays, 7);
      expect(mosque.doneToday, isTrue);
    });

    test('unstarted challenge does not claim today is done', () {
      final data = dataWith();
      data.setState(dayKey(today), Prayer.fajr, PrayerState.onTime);
      final status = challengeStatus(data, ChallengeKind.fajr, today);
      expect(status.started, isFalse);
      expect(status.successDays, 0);
      expect(status.doneToday, isFalse);
    });

    test('khatma is on plan on day one', () {
      final data = dataWith();
      data.startPlan(startDay: dayKey(today), days: 30, pages: 604);
      final status = khatmaStatus(data, today);
      expect(status.behindBy, 0);
      expect(status.behind, isFalse);
    });
  });

  group('storage shape', () {
    test('json round-trip keeps everything', () {
      final data = dataWith();
      fillDay(data, today);
      data.addSalawat(dayKey(today), 120);
      data.addPages(dayKey(today), 7);
      data.startPlan(startDay: dayKey(today), days: 45, pages: 604);
      data.salawatTarget = 300;
      data.dark = true;

      final restored = WardiData.fromJson(data.toJson());
      expect(restored.stateOn(dayKey(today), Prayer.asr), PrayerState.onTime);
      expect(restored.salawatOn(dayKey(today)), 120);
      expect(restored.pagesOn(dayKey(today)), 7);
      expect(restored.planDays, 45);
      expect(restored.planStartDay, dayKey(today));
      expect(restored.salawatTarget, 300);
      expect(restored.dark, isTrue);
      expect(restored.firstDay, dayKey(today));
    });

    test('unknown prayers and states are dropped, not trusted', () {
      final restored = WardiData.fromJson({
        'prayers': {
          '2026-12-19': {
            'fajr': 'onTime',
            'tahajjud': 'onTime',
            'asr': 'maybe',
          },
        },
      });
      expect(restored.prayers['2026-12-19'], {'fajr': 'onTime'});
    });

    test('clearing removes everything', () {
      final data = dataWith();
      fillDay(data, today);
      data.addPages(dayKey(today), 5);
      data.clearAll();
      expect(data.prayers, isEmpty);
      expect(data.pagesByDay, isEmpty);
      expect(data.hasPlan, isFalse);
      expect(data.firstDay, isNull);
    });
  });
}
