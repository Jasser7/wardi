import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wardi/data/models.dart';
import 'package:wardi/data/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final today = DateTime(2026, 12, 19, 5, 30);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a first run sets the first day and saves nothing else', () async {
    final store = WardiStore();
    await store.load(now: today);
    expect(store.loaded, isTrue);
    expect(store.data.firstDay, '2026-12-19');
    expect(store.data.prayers, isEmpty);
  });

  test('changes survive a reload', () async {
    final first = WardiStore();
    await first.load(now: today);
    await first.toggleOnTime(Prayer.fajr);
    await first.addSalawat(25);
    await first.startPlan(days: 60, pages: 604);
    await first.addPages(12);

    final second = WardiStore();
    await second.load(now: today);
    expect(second.data.stateOn('2026-12-19', Prayer.fajr), PrayerState.onTime);
    expect(second.data.salawatOn('2026-12-19'), 25);
    expect(second.data.pagesRead, 12);
    expect(second.data.planDays, 60);
  });

  test('tapping a state twice clears it', () async {
    final store = WardiStore();
    await store.load(now: today);
    await store.toggleOnTime(Prayer.fajr);
    expect(store.data.stateOn(store.todayKey, Prayer.fajr), PrayerState.onTime);
    await store.toggleOnTime(Prayer.fajr);
    expect(store.data.stateOn(store.todayKey, Prayer.fajr), isNull);
  });

  test('marking a past day as made up lowers the debt', () async {
    final store = WardiStore();
    await store.load(now: today);
    await store.markMadeUp(Prayer.isha, day: '2026-12-18');
    expect(store.data.stateOn('2026-12-18', Prayer.isha), PrayerState.madeUp);
    expect(store.data.firstDay, '2026-12-18');
  });

  test('the salawat target is clamped to a sane range', () async {
    final store = WardiStore();
    await store.load(now: today);
    await store.setSalawatTarget(0);
    expect(store.data.salawatTarget, 1);
    await store.setSalawatTarget(99999);
    expect(store.data.salawatTarget, 5000);
  });

  test('a corrupted save falls back to an empty state', () async {
    SharedPreferences.setMockInitialValues({'wardi.v1': '{not json'});
    final store = WardiStore();
    await store.load(now: today);
    expect(store.data.prayers, isEmpty);
    expect(store.data.firstDay, '2026-12-19');
  });

  test('decode ignores a saved document of the wrong shape', () {
    expect(WardiStore.decode('[]').prayers, isEmpty);
    expect(WardiStore.decode(null).prayers, isEmpty);
    final json = jsonEncode({
      'prayers': {
        '2026-12-19': {'fajr': 'onTime'},
      },
      'salawatTarget': 250,
    });
    expect(WardiStore.decode(json).salawatTarget, 250);
  });

  test('resetting clears the log and keeps today as the first day', () async {
    final store = WardiStore();
    await store.load(now: today);
    await store.toggleOnTime(Prayer.fajr);
    await store.resetEverything();
    expect(store.data.prayers, isEmpty);
    expect(store.data.firstDay, '2026-12-19');
  });

  test('undo and backup export/import work', () async {
    final store = WardiStore();
    await store.load(now: today);
    await store.addSalawat(25);
    await store.undoSalawat();
    expect(store.data.salawatOn(store.todayKey), 0);
    await store.startPlan(days: 30, pages: 604);
    await store.addPages(21);
    await store.undoPages();
    expect(store.data.pagesRead, 0);
    await store.toggleOnTime(Prayer.fajr);
    final backup = store.exportBackup();
    await store.resetEverything();
    expect(await store.importBackup(backup), isTrue);
    expect(store.data.stateOn(store.todayKey, Prayer.fajr), PrayerState.onTime);
    expect(await store.importBackup('{bad'), isFalse);
  });
}
