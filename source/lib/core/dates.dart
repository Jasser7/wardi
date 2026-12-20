/// Date helpers for «وردي». A day is identified by a `YYYY-MM-DD` key, which
/// sorts correctly as a string and survives storage as plain text.
library;

const monthNames = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

/// `DateTime.weekday` is 1 (Monday) through 7 (Sunday).
const weekdayNames = [
  'الاتنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

DateTime dayOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

String two(int value) => value < 10 ? '0$value' : '$value';

String dayKey(DateTime value) =>
    '${value.year}-${two(value.month)}-${two(value.day)}';

DateTime parseDayKey(String key) {
  final parts = key.split('-');
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

/// The date written the way a person says it: «الجمعة 19 ديسمبر 2026».
String arabicDate(DateTime value) =>
    '${weekdayNames[value.weekday - 1]} ${value.day} ${monthNames[value.month - 1]} ${value.year}';

String shortDate(DateTime value) =>
    '${value.day} ${monthNames[value.month - 1]}';

/// Whole calendar days from [from] to [to]. Computed in UTC so a daylight
/// saving switch can never turn a day into 23 or 25 hours.
int daysBetween(DateTime from, DateTime to) {
  final a = DateTime.utc(from.year, from.month, from.day);
  final b = DateTime.utc(to.year, to.month, to.day);
  return b.difference(a).inDays;
}

String shiftDay(String key, int days) =>
    dayKey(parseDayKey(key).add(Duration(days: days)));

String shiftDate(DateTime value, int days) => shiftDay(dayKey(value), days);
