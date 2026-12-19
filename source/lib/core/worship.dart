/// The rules of «وردي», kept free of widgets so they can be tested directly:
/// streaks, the qada debt, and the khatma plan arithmetic.
library;

import '../data/models.dart';
import 'dates.dart';

/// How many prayers were recorded on [day], whatever their state.
int recordedCount(WardiData data, String day) {
  final forDay = data.prayers[day];
  if (forDay == null) return 0;
  var count = 0;
  for (final prayer in allPrayers) {
    if (PrayerState.fromKey(forDay[prayer.key]) != null) count++;
  }
  return count;
}

/// A day counts as complete once all five prayers are recorded, whether on
/// time or made up later.
bool dayComplete(WardiData data, String day) => recordedCount(data, day) == allPrayers.length;

/// How many prayers were prayed inside their own time on [day].
int onTimeCount(WardiData data, String day) => allPrayers
    .where((prayer) => data.stateOn(day, prayer) == PrayerState.onTime)
    .length;

/// Consecutive complete days ending today, or ending yesterday when today is
/// not complete yet. A day with nothing recorded breaks the streak.
int prayerStreak(WardiData data, DateTime today) {
  var cursor = dayKey(today);
  if (!dayComplete(data, cursor)) cursor = shiftDay(cursor, -1);
  var streak = 0;
  while (streak < 400 && dayComplete(data, cursor)) {
    streak++;
    cursor = shiftDay(cursor, -1);
  }
  return streak;
}

/// Consecutive days where the salawat target was met, with the same rule as
/// [prayerStreak]: today only counts once it reaches the target.
int salawatStreak(WardiData data, DateTime today) {
  var cursor = dayKey(today);
  if (data.salawatOn(cursor) < data.salawatTarget) cursor = shiftDay(cursor, -1);
  var streak = 0;
  while (streak < 400 && data.salawatOn(cursor) >= data.salawatTarget) {
    streak++;
    cursor = shiftDay(cursor, -1);
  }
  return streak;
}

/// One past day with prayers still unrecorded.
class MissedDay {
  const MissedDay({required this.day, required this.missing});

  final String day;
  final List<Prayer> missing;

  int get count => missing.length;
}

/// Past days (from the first day the app was used up to yesterday) with at
/// least one prayer that was never recorded. Newest day first. Today is left
/// out on purpose: the day is not over yet.
List<MissedDay> missedDays(WardiData data, DateTime today, {int maxDays = 120}) {
  final first = data.firstDay;
  if (first == null) return const [];
  final days = <MissedDay>[];
  var cursor = shiftDate(today, -1);
  var walked = 0;
  while (walked < maxDays && cursor.compareTo(first) >= 0) {
    final missing = <Prayer>[
      for (final prayer in allPrayers)
        if (data.stateOn(cursor, prayer) == null) prayer,
    ];
    if (missing.isNotEmpty) days.add(MissedDay(day: cursor, missing: missing));
    cursor = shiftDay(cursor, -1);
    walked++;
  }
  return days;
}

/// The number of prayers still owed from past days.
int qadaDebt(WardiData data, DateTime today, {int maxDays = 120}) =>
    missedDays(data, today, maxDays: maxDays).fold(0, (total, day) => total + day.count);

/// Where a khatma plan stands today, including the portion that catches up on
/// whatever was missed.
class KhatmaStatus {
  const KhatmaStatus({
    required this.active,
    required this.started,
    required this.totalDays,
    required this.totalPages,
    required this.pagesRead,
    required this.perDay,
    required this.expected,
    required this.portionLeftToday,
    required this.remaining,
    required this.behindBy,
    required this.daysLeft,
    required this.readToday,
  });

  static const idle = KhatmaStatus(
    active: false,
    started: false,
    totalDays: 0,
    totalPages: 0,
    pagesRead: 0,
    perDay: 0,
    expected: 0,
    portionLeftToday: 0,
    remaining: 0,
    behindBy: 0,
    daysLeft: 0,
    readToday: 0,
  );

  final bool active;

  /// False when the plan's start day is still in the future.
  final bool started;
  final int totalDays;
  final int totalPages;
  final int pagesRead;

  /// The even share of the plan: total pages spread over its days.
  final int perDay;

  /// Pages that should have been read by the end of today.
  final int expected;

  /// What is still owed today after counting today's pages.
  final int portionLeftToday;
  final int remaining;

  /// Positive means behind the plan, negative means ahead of it.
  final int behindBy;
  final int daysLeft;
  final int readToday;

  bool get done => totalPages > 0 && pagesRead >= totalPages;
  bool get behind => behindBy > 0;

  int get percent => totalPages == 0 ? 0 : ((pagesRead * 100) / totalPages).round().clamp(0, 100);
}

KhatmaStatus khatmaStatus(WardiData data, DateTime today) {
  if (!data.hasPlan) return KhatmaStatus.idle;
  final startDay = data.planStartDay!;
  final totalDays = data.planDays < 1 ? 1 : data.planDays;
  final totalPages = data.planPages < 1 ? 1 : data.planPages;
  final pagesRead = data.pagesRead;
  final dayIndex = daysBetween(parseDayKey(startDay), today);
  final started = dayIndex >= 0;
  final perDay = (totalPages / totalDays).ceil();

  final expected = !started
      ? 0
      : ((totalPages * (dayIndex + 1)) / totalDays).ceil().clamp(0, totalPages);
  final remaining = (totalPages - pagesRead).clamp(0, totalPages);
  final daysIncludingToday = (totalDays - dayIndex).clamp(1, totalDays);
  final portionTarget = remaining == 0 ? 0 : (remaining / daysIncludingToday).ceil();
  final readToday = data.pagesOn(dayKey(today));
  final portionLeftToday = (portionTarget - readToday).clamp(0, totalPages);
  final daysLeft = (totalDays - dayIndex - 1).clamp(0, totalDays);

  return KhatmaStatus(
    active: true,
    started: started,
    totalDays: totalDays,
    totalPages: totalPages,
    pagesRead: pagesRead,
    perDay: perDay,
    expected: expected,
    portionLeftToday: portionLeftToday,
    remaining: remaining,
    behindBy: expected - pagesRead,
    daysLeft: daysLeft,
    readToday: readToday,
  );
}

/// One day of history for the charts.
class DayScore {
  const DayScore({
    required this.day,
    required this.prayers,
    required this.salawat,
    required this.pages,
    required this.complete,
  });

  final String day;
  final int prayers;
  final int salawat;
  final int pages;
  final bool complete;
}

/// The last [count] days, oldest first, ending today.
List<DayScore> lastDays(WardiData data, DateTime today, {int count = 30}) {
  final days = <DayScore>[];
  for (var offset = count - 1; offset >= 0; offset--) {
    final key = shiftDate(today, -offset);
    days.add(DayScore(
      day: key,
      prayers: recordedCount(data, key),
      salawat: data.salawatOn(key),
      pages: data.pagesOn(key),
      complete: dayComplete(data, key),
    ));
  }
  return days;
}

/// Share of the last [days] days on which [prayer] was prayed on time, 0..1.
double onTimeRate(WardiData data, DateTime today, Prayer prayer, {int days = 30}) {
  if (days < 1) return 0;
  var hits = 0;
  for (var offset = 0; offset < days; offset++) {
    if (data.stateOn(shiftDate(today, -offset), prayer) == PrayerState.onTime) hits++;
  }
  return hits / days;
}

int totalOnTime(WardiData data) {
  var total = 0;
  for (final forDay in data.prayers.values) {
    for (final state in forDay.values) {
      if (state == PrayerState.onTime.key) total++;
    }
  }
  return total;
}

int totalMadeUp(WardiData data) {
  var total = 0;
  for (final forDay in data.prayers.values) {
    for (final state in forDay.values) {
      if (state == PrayerState.madeUp.key) total++;
    }
  }
  return total;
}

int totalSalawat(WardiData data) =>
    data.salawat.values.fold(0, (total, count) => total + count);

int completeDays(WardiData data) {
  var total = 0;
  for (final day in data.prayers.keys) {
    if (dayComplete(data, day)) total++;
  }
  return total;
}
