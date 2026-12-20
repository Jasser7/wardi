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
bool dayComplete(WardiData data, String day) =>
    recordedCount(data, day) == allPrayers.length;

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
  if (data.salawatOn(cursor) < data.salawatTarget) {
    cursor = shiftDay(cursor, -1);
  }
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
List<MissedDay> missedDays(
  WardiData data,
  DateTime today, {
  int maxDays = 120,
}) {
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
int qadaDebt(WardiData data, DateTime today, {int maxDays = 120}) => missedDays(
  data,
  today,
  maxDays: maxDays,
).fold(0, (total, day) => total + day.count);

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
    required this.portionToday,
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
    portionToday: 0,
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

  /// Today's whole portion, fixed by where the plan stood at the start of
  /// today. Reading pages today does not shrink it.
  final int portionToday;

  /// What is still owed today after counting today's pages.
  final int portionLeftToday;
  final int remaining;

  /// Positive means behind the plan, negative means ahead of it.
  final int behindBy;
  final int daysLeft;
  final int readToday;

  bool get done => totalPages > 0 && pagesRead >= totalPages;
  bool get behind => behindBy > 0;

  int get percent => totalPages == 0
      ? 0
      : ((pagesRead * 100) / totalPages).round().clamp(0, 100);

  /// Exact progress for rings/bars, so a few pages still show movement.
  double get percentFraction =>
      totalPages == 0 ? 0 : (pagesRead / totalPages).clamp(0, 1).toDouble();

  /// Human label that never hides real progress behind rounding:
  /// 3 of 604 pages is 0.5%, not 0%.
  String get percentLabel {
    if (totalPages == 0 || pagesRead <= 0) return '0%';
    final value = pagesRead * 100 / totalPages;
    if (value < 1) return '${value.toStringAsFixed(1)}%';
    return '$percent%';
  }

  /// Header for today's wird. Once today's portion is finished this says so,
  /// instead of the confusing «ورد النهاردة 0 صفحة».
  String get todayWirdTitle => done
      ? 'الختمة خلصت'
      : portionLeftToday == 0
      ? 'خلصت ورد النهاردة ✓'
      : 'فاضل من ورد النهاردة $portionLeftToday صفحة';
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

  // Only days before today are due; today's portion is not "late" yet.
  final expected = !started
      ? 0
      : ((totalPages * dayIndex) / totalDays).ceil().clamp(0, totalPages);
  final remaining = (totalPages - pagesRead).clamp(0, totalPages);
  final daysIncludingToday = (totalDays - dayIndex).clamp(1, totalDays);
  final readToday = data.pagesOn(dayKey(today));
  // Anchor today's portion to the start of today: spread what was still
  // unread this morning over the days left including today. Recomputing
  // from the pages left *now* would shrink today's end page as the user
  // reads (604/30: end page 21, then 20 after 5 pages, "done" at 20).
  final remainingAtStart = (totalPages - (pagesRead - readToday)).clamp(
    0,
    totalPages,
  );
  final portionToday = remainingAtStart == 0
      ? 0
      : (remainingAtStart / daysIncludingToday).ceil();
  final portionLeftToday = (portionToday - readToday).clamp(0, totalPages);
  final daysLeft = (totalDays - dayIndex - 1).clamp(0, totalDays);

  return KhatmaStatus(
    active: true,
    started: started,
    totalDays: totalDays,
    totalPages: totalPages,
    pagesRead: pagesRead,
    perDay: perDay,
    expected: expected,
    portionToday: portionToday,
    portionLeftToday: portionLeftToday,
    remaining: remaining,
    behindBy: expected - pagesRead,
    daysLeft: daysLeft,
    readToday: readToday,
  );
}

/// The actual mushaf pages of today's wird: the whole portion for today
/// ([start]..[end]) and what is still left of it ([next]..[end]).
class WirdRange {
  const WirdRange({required this.start, required this.next, required this.end});

  /// First page of today's portion (already read pages included).
  final int start;

  /// First page not read yet.
  final int next;

  /// Last page of today's portion. Less than [start] when nothing is owed.
  final int end;

  bool get doneToday => next > end;
  String get label =>
      start == end ? 'صفحة $start' : 'من صفحة $start لصفحة $end';
  String get leftLabel =>
      next == end ? 'صفحة $next' : 'من صفحة $next لصفحة $end';
}

WirdRange wirdRange(KhatmaStatus status) {
  final read = status.pagesRead.clamp(0, 604);
  final start = (read - status.readToday + 1).clamp(1, 604);
  // The end page is fixed by today's whole portion, so it neither shrinks
  // as pages are read nor grows when the user reads past it.
  final end = (start + status.portionToday - 1).clamp(0, 604);
  return WirdRange(start: start, next: read + 1, end: end);
}

/// One day of history for the charts.
class DayScore {
  const DayScore({
    required this.day,
    required this.prayers,
    required this.salawat,
    required this.pages,
    required this.complete,
    this.beforeFirstUse = false,
  });

  final String day;
  final int prayers;
  final int salawat;
  final int pages;
  final bool complete;
  final bool beforeFirstUse;
}

/// The last [count] days, oldest first, ending today.
List<DayScore> lastDays(WardiData data, DateTime today, {int count = 30}) {
  final days = <DayScore>[];
  for (var offset = count - 1; offset >= 0; offset--) {
    final key = shiftDate(today, -offset);
    days.add(
      DayScore(
        day: key,
        prayers: recordedCount(data, key),
        salawat: data.salawatOn(key),
        pages: data.pagesOn(key),
        complete: dayComplete(data, key),
        beforeFirstUse:
            data.firstDay != null && key.compareTo(data.firstDay!) < 0,
      ),
    );
  }
  return days;
}

/// Share of the last [days] days on which [prayer] was prayed on time, 0..1.
double onTimeRate(
  WardiData data,
  DateTime today,
  Prayer prayer, {
  int days = 30,
}) {
  if (days < 1) return 0;
  var hits = 0;
  var counted = 0;
  for (var offset = 0; offset < days; offset++) {
    final key = shiftDate(today, -offset);
    if (data.firstDay != null && key.compareTo(data.firstDay!) < 0) continue;
    counted++;
    if (data.stateOn(key, prayer) == PrayerState.onTime) hits++;
  }
  return counted == 0 ? 0 : hits / counted;
}

enum ChallengeKind { fajr, mosque }

extension ChallengeInfo on ChallengeKind {
  String get key => name;
  String get title => this == ChallengeKind.fajr
      ? 'تحدي الفجر ٣٠ يوم'
      : 'تحدي الصلاة في الجامع ٣٠ يوم';
  String get body => this == ChallengeKind.fajr
      ? 'سجّل الفجر في وقتها كل يوم لمدة ٣٠ يوم.'
      : 'صلّي صلاة واحدة على الأقل في الجامع كل يوم، وعلّم عليها بأيقونة الجامع.';
}

class ChallengeStatus {
  const ChallengeStatus({
    required this.kind,
    required this.started,
    required this.successDays,
    required this.elapsedDays,
    required this.streak,
    required this.doneToday,
  });
  final ChallengeKind kind;
  final bool started;
  final int successDays;
  final int elapsedDays;
  final int streak;
  final bool doneToday;
  bool get complete => successDays >= 30;
  int get badge => successDays >= 30
      ? 30
      : successDays >= 21
      ? 21
      : successDays >= 14
      ? 14
      : successDays >= 7
      ? 7
      : 0;
  String get encouragement => !started
      ? 'لسه ما بدأتش التحدي. ابدأه النهاردة عشان يومك يتحسب.'
      : complete
      ? 'ما شاء الله، خلصت التحدي كاملًا. ثبّتك الله.'
      : doneToday
      ? 'أحسنت، يوم جديد في السلسلة. كمّل بكرة بنفس الهمة.'
      : streak > 0
      ? 'سلسلتك $streak يوم، ما تضيعهاش النهاردة.'
      : 'ابدأ النهاردة، خطوة صغيرة ثابتة أحسن من حماس يوم واحد.';
}

bool challengeDayDone(WardiData data, ChallengeKind kind, String day) =>
    kind == ChallengeKind.fajr
    ? data.stateOn(day, Prayer.fajr) == PrayerState.onTime
    : data.anyMosque(day);

ChallengeStatus challengeStatus(
  WardiData data,
  ChallengeKind kind,
  DateTime today,
) {
  final startKey = data.challengeStarts[kind.key];
  if (startKey == null) {
    return ChallengeStatus(
      kind: kind,
      started: false,
      successDays: 0,
      elapsedDays: 0,
      streak: 0,
      doneToday: false,
    );
  }
  final start = parseDayKey(startKey);
  final elapsed = (daysBetween(start, today) + 1).clamp(0, 30);
  var success = 0;
  for (var i = 0; i < elapsed; i++) {
    if (challengeDayDone(data, kind, shiftDay(startKey, i))) success++;
  }
  var cursor = dayKey(today);
  if (!challengeDayDone(data, kind, cursor)) cursor = shiftDay(cursor, -1);
  var streak = 0;
  while (streak < 30 &&
      cursor.compareTo(startKey) >= 0 &&
      challengeDayDone(data, kind, cursor)) {
    streak++;
    cursor = shiftDay(cursor, -1);
  }
  return ChallengeStatus(
    kind: kind,
    started: true,
    successDays: success,
    elapsedDays: elapsed,
    streak: streak,
    doneToday: challengeDayDone(data, kind, dayKey(today)),
  );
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
