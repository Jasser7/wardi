import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wardi/core/prayer_times.dart';
import 'package:wardi/data/models.dart';
import 'package:wardi/data/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Cairo times are ordered and plausible in December', () {
    final t = prayerTimesFor(DateTime(2026, 12, 20), cityByKey('cairo'));
    expect(t.fajr.hour, inInclusiveRange(5, 6));
    expect(t.sunrise.isAfter(t.fajr), isTrue);
    expect(t.dhuhr.hour, inInclusiveRange(11, 12));
    expect(t.asr.isAfter(t.dhuhr), isTrue);
    expect(t.maghrib.hour, inInclusiveRange(16, 18));
    expect(t.isha.isAfter(t.maghrib), isTrue);
    // Alexandria (west of Cairo) prays later.
    final alex = prayerTimesFor(
      DateTime(2026, 12, 20),
      cityByKey('alexandria'),
    );
    expect(alex.dhuhr.isAfter(t.dhuhr), isTrue);
  });

  test('on-time only in window, qada only after, mosque follows', () async {
    // 05:30 Cairo in December: Fajr current, Dhuhr before.
    final store = WardiStore();
    await store.load(now: DateTime(2026, 12, 20, 5, 30));
    await store.toggleOnTime(Prayer.dhuhr);
    expect(store.data.stateOn(store.todayKey, Prayer.dhuhr), isNull);
    await store.markMadeUp(Prayer.dhuhr);
    expect(store.data.stateOn(store.todayKey, Prayer.dhuhr), isNull);
    await store.toggleMosque(Prayer.dhuhr);
    expect(store.data.inMosque(store.todayKey, Prayer.dhuhr), isFalse);

    await store.toggleOnTime(Prayer.fajr);
    expect(store.data.stateOn(store.todayKey, Prayer.fajr), PrayerState.onTime);
    await store.markMadeUp(Prayer.fajr);
    expect(store.data.stateOn(store.todayKey, Prayer.fajr), PrayerState.onTime);

    // Evening: Fajr window passed, so qada is the only option.
    final evening = WardiStore();
    await evening.load(now: DateTime(2026, 12, 20, 20));
    await evening.toggleOnTime(Prayer.fajr);
    expect(evening.data.stateOn(evening.todayKey, Prayer.fajr), isNull);
    await evening.toggleMosque(Prayer.fajr);
    expect(evening.data.inMosque(evening.todayKey, Prayer.fajr), isTrue);
    expect(
      evening.data.stateOn(evening.todayKey, Prayer.fajr),
      PrayerState.madeUp,
    );
  });

  test('city choice persists', () async {
    final store = WardiStore();
    await store.load(now: DateTime(2026, 12, 20, 5, 30));
    await store.setCity('sohag');
    final again = WardiStore();
    await again.load(now: DateTime(2026, 12, 20, 5, 30));
    expect(again.data.cityKey, 'sohag');
  });
}
