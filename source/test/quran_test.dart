import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wardi/core/dates.dart';
import 'package:wardi/core/worship.dart';
import 'package:wardi/data/models.dart';
import 'package:wardi/data/quran_text.dart';
import 'package:wardi/data/store.dart';
import 'package:wardi/ui/dialogs.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled mushaf has 604 pages and 6236 ayahs', () async {
    final quran = await QuranText.load();
    expect(quran.pages.length, 604);
    expect(quran.pages.fold<int>(0, (sum, page) => sum + page.length), 6236);
    expect(quran.surahNames.length, 114);
    // Page 1 is Al-Fatiha complete; page 604 ends with An-Nas.
    expect(quran.page(1).first.surah, 1);
    expect(quran.page(1).last.ayah, 7);
    expect(quran.page(604).last.surah, 114);
    expect(quran.page(604).last.ayah, 6);
    // Every page is non-empty and ayahs stay in mushaf order.
    var lastSurah = 0;
    for (final page in quran.pages) {
      expect(page, isNotEmpty);
      expect(page.first.surah, greaterThanOrEqualTo(lastSurah));
      lastSurah = page.last.surah;
    }
  });

  test('bundled mushaf ayah sequence and basmala encoding are sound', () async {
    final quran = await QuranText.load();
    // Standard ayah count of each surah, 1..114.
    const counts = [
      7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99,
      128, 111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60, 34,
      30, 73, 54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35, 38, 29,
      18, 45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18, 12,
      12, 30, 52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29, 19,
      36, 25, 22, 17, 19, 26, 30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11,
      11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4, 5, 6,
    ];
    var surah = 1;
    var ayah = 0;
    var lastJuz = 1;
    for (final page in quran.pages) {
      for (final entry in page) {
        expect(entry.text.trim(), isNotEmpty);
        expect(entry.juz, inInclusiveRange(lastJuz, 30));
        lastJuz = entry.juz;
        if (entry.surah != surah) {
          expect(ayah, counts[surah - 1], reason: 'surah $surah count');
          surah = entry.surah;
          ayah = 0;
        }
        ayah++;
        expect(entry.ayah, ayah, reason: 'surah $surah sequence');
        if (entry.ayah == 1 && entry.surah != 1) {
          // The reader prints the basmala itself (except surah 9), so the
          // bundled ayah 1 must not already carry it — no double basmala.
          expect(
            entry.text.startsWith(QuranText.bismillah),
            isFalse,
            reason: 'surah ${entry.surah} ayah 1 basmala',
          );
        }
      }
    }
    expect(surah, 114);
    expect(ayah, counts[113]);
    // Al-Fatiha ayah 1 is the basmala itself.
    expect(quran.page(1).first.text, QuranText.bismillah);
    // At-Tawba (9) starts on page 187 with no basmala in its first ayah.
    expect(quran.page(187).first.surah, 9);
    expect(quran.page(187).first.ayah, 1);
  });

  test('daily wird is the actual next mushaf pages', () {
    final today = DateTime(2026, 12, 19);
    final data = WardiData()
      ..startPlan(startDay: dayKey(today), days: 30, pages: 604);
    var range = wirdRange(khatmaStatus(data, today));
    expect(range.start, 1);
    expect(range.next, 1);
    expect(range.end, 21);
    expect(range.label, 'من صفحة 1 لصفحة 21');

    data.addPages(dayKey(today), 5);
    range = wirdRange(khatmaStatus(data, today));
    expect(range.start, 1);
    expect(range.next, 6);
    // Today's end page must not shrink as pages are read.
    expect(range.end, 21);
    expect(range.leftLabel, 'من صفحة 6 لصفحة 21');
    expect(range.doneToday, isFalse);

    data.addPages(dayKey(today), 15);
    range = wirdRange(khatmaStatus(data, today));
    expect(range.next, 21);
    expect(range.end, 21);
    expect(range.doneToday, isFalse, reason: 'page 21 is still owed');

    data.addPages(dayKey(today), 1);
    range = wirdRange(khatmaStatus(data, today));
    expect(range.end, 21);
    expect(range.doneToday, isTrue);

    // Reading past today's portion does not move its end page either.
    data.addPages(dayKey(today), 4);
    range = wirdRange(khatmaStatus(data, today));
    expect(range.start, 1);
    expect(range.end, 21);
    expect(range.doneToday, isTrue);
  });

  test('wird portion is stable for other durations, behind and ahead', () {
    final today = DateTime(2026, 12, 19);
    for (final (days, portion) in [(1, 604), (7, 87), (45, 14), (365, 2)]) {
      final data = WardiData()
        ..startPlan(startDay: dayKey(today), days: days, pages: 604);
      var status = khatmaStatus(data, today);
      expect(status.portionToday, portion, reason: '$days days');
      expect(wirdRange(status).end, portion, reason: '$days days');
      data.addPages(dayKey(today), 1);
      status = khatmaStatus(data, today);
      expect(status.portionToday, portion, reason: '$days days after 1 page');
      expect(wirdRange(status).end, portion, reason: '$days days after 1');
      expect(status.portionLeftToday, portion - 1);
    }

    // Behind: 10 days into a 30-day plan with nothing read, today catches
    // up over the 20 days left including today.
    final behind = WardiData()
      ..startPlan(
        startDay: dayKey(today.subtract(const Duration(days: 10))),
        days: 30,
        pages: 604,
      );
    var status = khatmaStatus(behind, today);
    expect(status.portionToday, 31);
    behind.addPages(dayKey(today), 30);
    status = khatmaStatus(behind, today);
    expect(wirdRange(status).end, 31);
    expect(status.portionLeftToday, 1);

    // Ahead: 100 pages read yesterday, today spreads the rest over 29 days.
    final ahead = WardiData()
      ..startPlan(
        startDay: dayKey(today.subtract(const Duration(days: 1))),
        days: 30,
        pages: 604,
      )
      ..addPages(dayKey(today.subtract(const Duration(days: 1))), 100);
    status = khatmaStatus(ahead, today);
    expect(status.portionToday, 18);
    expect(wirdRange(status).start, 101);
    expect(wirdRange(status).end, 118);
  });

  test('marking a mushaf page read advances the plan', () async {
    SharedPreferences.setMockInitialValues({});
    final store = WardiStore();
    await store.load(now: DateTime(2026, 12, 19));
    await store.markPageRead(10);
    expect(store.data.pagesRead, 0, reason: 'no plan yet');
    await store.startPlan(days: 45, pages: 604);
    await store.markPageRead(14);
    expect(store.data.pagesRead, 14);
    await store.markPageRead(3);
    expect(store.data.pagesRead, 14, reason: 'already read');
  });

  test('custom khatma days parse Arabic-Indic digits', () {
    expect(parseArabicNumber('٤٥'), 45);
    expect(parseArabicNumber(' 17 '), 17);
    expect(parseArabicNumber(''), isNull);
  });
}
