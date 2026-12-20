/// Offline prayer-time calculation (Egyptian method: Fajr 19.5°, Isha 17.5°,
/// Shafi'i Asr) for Egyptian cities. No network, no API key.
library;

import 'dart:math' as math;

import '../data/models.dart';

class City {
  const City(this.key, this.label, this.lat, this.lng);
  final String key;
  final String label;
  final double lat;
  final double lng;
}

const egyptCities = <City>[
  City('cairo', 'القاهرة', 30.0444, 31.2357),
  City('giza', 'الجيزة', 30.0131, 31.2089),
  City('alexandria', 'الإسكندرية', 31.2001, 29.9187),
  City('mansoura', 'المنصورة', 31.0409, 31.3785),
  City('tanta', 'طنطا', 30.7865, 31.0004),
  City('zagazig', 'الزقازيق', 30.5877, 31.5020),
  City('ismailia', 'الإسماعيلية', 30.5965, 32.2715),
  City('portsaid', 'بورسعيد', 31.2653, 32.3019),
  City('suez', 'السويس', 29.9668, 32.5498),
  City('damietta', 'دمياط', 31.4175, 31.8144),
  City('kafr', 'كفر الشيخ', 31.1107, 30.9388),
  City('banha', 'بنها', 30.4591, 31.1785),
  City('shebin', 'شبين الكوم', 30.5549, 31.0076),
  City('damanhur', 'دمنهور', 31.0341, 30.4682),
  City('fayoum', 'الفيوم', 29.3084, 30.8428),
  City('benisuef', 'بني سويف', 29.0661, 31.0994),
  City('minya', 'المنيا', 28.1099, 30.7503),
  City('asyut', 'أسيوط', 27.1783, 31.1859),
  City('sohag', 'سوهاج', 26.5570, 31.6948),
  City('qena', 'قنا', 26.1642, 32.7267),
  City('luxor', 'الأقصر', 25.6872, 32.6396),
  City('aswan', 'أسوان', 24.0889, 32.8998),
  City('hurghada', 'الغردقة', 27.2579, 33.8116),
  City('sharm', 'شرم الشيخ', 27.9158, 34.3300),
  City('arish', 'العريش', 31.1325, 33.8033),
  City('matruh', 'مرسى مطروح', 31.3543, 27.2373),
];

City cityByKey(String? key) => egyptCities.firstWhere(
  (c) => c.key == key,
  orElse: () => egyptCities.first,
);

class DayPrayerTimes {
  const DayPrayerTimes({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.nextFajr,
  });
  final DateTime fajr, sunrise, dhuhr, asr, maghrib, isha, nextFajr;

  DateTime startOf(Prayer p) => switch (p) {
    Prayer.fajr => fajr,
    Prayer.dhuhr => dhuhr,
    Prayer.asr => asr,
    Prayer.maghrib => maghrib,
    Prayer.isha => isha,
  };

  DateTime endOf(Prayer p) => switch (p) {
    Prayer.fajr => sunrise,
    Prayer.dhuhr => asr,
    Prayer.asr => maghrib,
    Prayer.maghrib => isha,
    Prayer.isha => nextFajr,
  };

  PrayerWindow window(Prayer p, DateTime now) {
    if (now.isBefore(startOf(p))) return PrayerWindow.before;
    if (!now.isBefore(endOf(p))) return PrayerWindow.after;
    return PrayerWindow.current;
  }
}

enum PrayerWindow { before, current, after }

String formatTime(DateTime t) {
  final h24 = t.hour;
  final suffix = h24 < 12 ? 'ص' : 'م';
  var h = h24 % 12;
  if (h == 0) h = 12;
  return '$h:${t.minute.toString().padLeft(2, '0')} $suffix';
}

double _rad(double d) => d * math.pi / 180;
double _deg(double r) => r * 180 / math.pi;
double _fix(double a, double b) => a - b * (a / b).floorToDouble();
double _fixAngle(double a) => _fix(a, 360);
double _fixHour(double a) => _fix(a, 24);

DayPrayerTimes prayerTimesFor(DateTime date, City city) {
  Map<String, double> calc(DateTime d) {
    final tz = _egyptUtcOffset(d);
    final j = _julian(d.year, d.month, d.day) - city.lng / (15 * 24);
    double sunAngleTime(double angle, double t, bool ccw) {
      final decl = _sunPosition(j + t).$2;
      final noon = _midDay(j, t);
      final cosH =
          (-math.sin(_rad(angle)) -
              math.sin(_rad(decl)) * math.sin(_rad(city.lat))) /
          (math.cos(_rad(decl)) * math.cos(_rad(city.lat)));
      final h = _deg(math.acos(cosH.clamp(-1, 1))) / 15;
      return noon + (ccw ? -h : h);
    }

    double asrTime(double t) {
      final decl = _sunPosition(j + t).$2;
      final angle = -_deg(
        math.atan(1 / (1 + math.tan(_rad((city.lat - decl).abs())))),
      );
      return sunAngleTime(angle, t, false);
    }

    var times = <String, double>{
      'fajr': 5 / 24,
      'sunrise': 6 / 24,
      'dhuhr': 12 / 24,
      'asr': 13 / 24,
      'maghrib': 18 / 24,
      'isha': 18 / 24,
    };
    for (var i = 0; i < 2; i++) {
      times = {
        'fajr': sunAngleTime(19.5, times['fajr']!, true),
        'sunrise': sunAngleTime(0.833, times['sunrise']!, true),
        'dhuhr': _midDay(j, times['dhuhr']!),
        'asr': asrTime(times['asr']!),
        'maghrib': sunAngleTime(0.833, times['maghrib']!, false),
        'isha': sunAngleTime(17.5, times['isha']!, false),
      };
    }
    return times.map((k, v) => MapEntry(k, _fixHour(v + tz - city.lng / 15)));
  }

  DateTime at(DateTime d, double hours) {
    final mins = (hours * 60).round();
    return DateTime(d.year, d.month, d.day).add(Duration(minutes: mins));
  }

  final day = DateTime(date.year, date.month, date.day);
  final t = calc(day);
  final tomorrow = day.add(const Duration(days: 1));
  return DayPrayerTimes(
    fajr: at(day, t['fajr']!),
    sunrise: at(day, t['sunrise']!),
    dhuhr: at(day, t['dhuhr']!),
    asr: at(day, t['asr']!),
    maghrib: at(day, t['maghrib']!),
    isha: at(day, t['isha']!),
    nextFajr: at(tomorrow, calc(tomorrow)['fajr']!),
  );
}

double _julian(int y, int m, int d) {
  if (m <= 2) {
    y -= 1;
    m += 12;
  }
  final a = (y / 100).floor();
  final b = 2 - a + (a / 4).floor();
  return (365.25 * (y + 4716)).floor() +
      (30.6001 * (m + 1)).floor() +
      d +
      b -
      1524.5;
}

(double, double) _sunPosition(double jd) {
  final d = jd - 2451545.0;
  final g = _fixAngle(357.529 + 0.98560028 * d);
  final q = _fixAngle(280.459 + 0.98564736 * d);
  final l = _fixAngle(
    q + 1.915 * math.sin(_rad(g)) + 0.020 * math.sin(_rad(2 * g)),
  );
  final e = 23.439 - 0.00000036 * d;
  final ra = _fixHour(
    _deg(math.atan2(math.cos(_rad(e)) * math.sin(_rad(l)), math.cos(_rad(l)))) /
        15,
  );
  final decl = _deg(math.asin(math.sin(_rad(e)) * math.sin(_rad(l))));
  return (q / 15 - ra, decl);
}

double _midDay(double jd, double t) => _fixHour(12 - _sunPosition(jd + t).$1);

/// Egypt: UTC+2, and UTC+3 (DST) from the last Friday of April to the last
/// Thursday of October. Independent of the device timezone.
double _egyptUtcOffset(DateTime d) {
  DateTime lastWeekday(int month, int weekday) {
    var day = DateTime(d.year, month + 1, 0);
    while (day.weekday != weekday) {
      day = day.subtract(const Duration(days: 1));
    }
    return day;
  }

  final dstStart = lastWeekday(4, DateTime.friday);
  final dstEnd = lastWeekday(10, DateTime.thursday);
  final date = DateTime(d.year, d.month, d.day);
  return !date.isBefore(dstStart) && date.isBefore(dstEnd) ? 3 : 2;
}
