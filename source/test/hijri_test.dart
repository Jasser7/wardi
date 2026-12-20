import 'package:flutter_test/flutter_test.dart';
import 'package:wardi/core/hijri.dart';

void main() {
  test('the Hijri date matches the published Umm al-Qura calendar', () {
    expect(hijriLabel(DateTime(2026, 12, 20)), '11 رجب 1448 هـ');
    expect(hijriLabel(DateTime(2026, 12, 19)), '10 رجب 1448 هـ');
    expect(hijriLabel(DateTime(2026, 6, 16)), '1 محرم 1448 هـ');
    expect(hijriLabel(DateTime(2025, 3, 1)), '1 رمضان 1446 هـ');
    expect(hijriLabel(DateTime(2026, 3, 20)), '1 شوال 1447 هـ');
  });

  test('a Hijri month rolls over on its own last day', () {
    expect(
      hijriDate(DateTime(2026, 12, 10)),
      const HijriDate(year: 1448, month: 7, day: 1),
    );
    expect(
      hijriDate(DateTime(2027, 1, 8)),
      const HijriDate(year: 1448, month: 7, day: 30),
    );
    expect(
      hijriDate(DateTime(2027, 1, 9)),
      const HijriDate(year: 1448, month: 8, day: 1),
    );
  });

  test('the time of day does not change the Hijri date', () {
    expect(
      hijriDate(DateTime(2026, 12, 20, 23, 59)),
      hijriDate(DateTime(2026, 12, 20, 0, 1)),
    );
  });
}
