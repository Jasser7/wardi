/// The whole state of «وردي»: what was prayed, how much salawat was said, and
/// where the Quran khatma stands.
library;

import '../core/dates.dart';

/// The five daily prayers, in the order they happen.
enum Prayer { fajr, dhuhr, asr, maghrib, isha }

extension PrayerInfo on Prayer {
  String get key => name;

  String get label => switch (this) {
    Prayer.fajr => 'الفجر',
    Prayer.dhuhr => 'الظهر',
    Prayer.asr => 'العصر',
    Prayer.maghrib => 'المغرب',
    Prayer.isha => 'العشاء',
  };

  /// A short hint of when the prayer falls, so the list reads naturally.
  String get hint => switch (this) {
    Prayer.fajr => 'قبل الشروق',
    Prayer.dhuhr => 'بعد الظهر',
    Prayer.asr => 'بعد العصر',
    Prayer.maghrib => 'بعد المغرب',
    Prayer.isha => 'بالليل',
  };
}

const allPrayers = Prayer.values;

Prayer? prayerFromKey(String key) {
  for (final prayer in Prayer.values) {
    if (prayer.key == key) return prayer;
  }
  return null;
}

/// How a prayer was recorded on a given day.
enum PrayerState {
  /// Prayed inside its own time.
  onTime,

  /// Prayed later, made up (قضاء).
  madeUp;

  String get key => name;

  String get label => switch (this) {
    PrayerState.onTime => 'في وقتها',
    PrayerState.madeUp => 'قضاء',
  };

  static PrayerState? fromKey(String? key) {
    for (final state in PrayerState.values) {
      if (state.key == key) return state;
    }
    return null;
  }
}

/// Everything the app stores. Mutable on purpose: the store edits it in place
/// and writes it back as one JSON document.
class WardiData {
  WardiData({
    Map<String, Map<String, String>>? prayers,
    Map<String, int>? salawat,
    Map<String, int>? pagesByDay,
    this.planStartDay,
    this.planDays = 30,
    this.planPages = 604,
    this.salawatTarget = 200,
    this.dark = false,
    this.firstDay,
    this.onboardingSeen = false,
    Map<String, List<String>>? mosquePrayers,
    Map<String, String>? challengeStarts,
    this.cityKey = 'cairo',
  }) : prayers = prayers ?? <String, Map<String, String>>{},
       salawat = salawat ?? <String, int>{},
       pagesByDay = pagesByDay ?? <String, int>{},
       mosquePrayers = mosquePrayers ?? <String, List<String>>{},
       challengeStarts = challengeStarts ?? <String, String>{};

  /// day key -> prayer key -> [PrayerState.key]. A prayer with no entry was
  /// never recorded that day.
  final Map<String, Map<String, String>> prayers;

  /// day key -> how many times salawat was said that day.
  final Map<String, int> salawat;

  /// day key -> Quran pages read that day.
  final Map<String, int> pagesByDay;

  /// First day of the khatma plan, or null when no plan is running.
  String? planStartDay;
  int planDays;
  int planPages;
  int salawatTarget;
  bool dark;

  /// The first day the app was used, used as the floor for the qada list.
  String? firstDay;
  bool onboardingSeen;
  final Map<String, List<String>> mosquePrayers;
  final Map<String, String> challengeStarts;
  String cityKey;

  bool inMosque(String day, Prayer prayer) =>
      mosquePrayers[day]?.contains(prayer.key) ?? false;
  bool anyMosque(String day) => (mosquePrayers[day] ?? const []).isNotEmpty;
  void toggleMosque(
    String day,
    Prayer prayer, {
    PrayerState state = PrayerState.onTime,
  }) {
    final list = mosquePrayers.putIfAbsent(day, () => <String>[]);
    if (list.contains(prayer.key)) {
      list.remove(prayer.key);
      if (list.isEmpty) mosquePrayers.remove(day);
    } else {
      list.add(prayer.key);
      if (stateOn(day, prayer) == null) {
        setState(day, prayer, state);
      }
      _touch(day);
    }
  }

  PrayerState? stateOn(String day, Prayer prayer) =>
      PrayerState.fromKey(prayers[day]?[prayer.key]);

  bool get hasPlan => planStartDay != null && planPages > 0;

  int get pagesRead =>
      pagesByDay.values.fold(0, (total, pages) => total + pages);

  int pagesOn(String day) => pagesByDay[day] ?? 0;

  int salawatOn(String day) => salawat[day] ?? 0;

  /// Records [state] for one prayer, or clears it when [state] is null.
  void setState(String day, Prayer prayer, PrayerState? state) {
    final forDay = prayers.putIfAbsent(day, () => <String, String>{});
    if (state == null) {
      forDay.remove(prayer.key);
      if (forDay.isEmpty) prayers.remove(day);
      return;
    }
    forDay[prayer.key] = state.key;
    _touch(day);
  }

  void addSalawat(String day, int amount) {
    final next = (salawat[day] ?? 0) + amount;
    if (next <= 0) {
      salawat.remove(day);
    } else {
      salawat[day] = next;
    }
    _touch(day);
  }

  void addPages(String day, int pages) {
    final next = (pagesByDay[day] ?? 0) + pages;
    if (next <= 0) {
      pagesByDay.remove(day);
    } else {
      pagesByDay[day] = next;
    }
    _touch(day);
  }

  void _touch(String day) {
    final first = firstDay;
    if (first == null || day.compareTo(first) < 0) firstDay = day;
  }

  void startPlan({
    required String startDay,
    required int days,
    required int pages,
  }) {
    planStartDay = startDay;
    planDays = days;
    planPages = pages;
  }

  void clearPlan() {
    planStartDay = null;
    pagesByDay.clear();
  }

  void clearAll() {
    prayers.clear();
    salawat.clear();
    pagesByDay.clear();
    planStartDay = null;
    planDays = 30;
    planPages = 604;
    salawatTarget = 200;
    firstDay = null;
    mosquePrayers.clear();
    challengeStarts.clear();
  }

  Map<String, dynamic> toJson() => {
    'version': 1,
    'prayers': prayers,
    'salawat': salawat,
    'pagesByDay': pagesByDay,
    'planStartDay': planStartDay,
    'planDays': planDays,
    'planPages': planPages,
    'salawatTarget': salawatTarget,
    'dark': dark,
    'firstDay': firstDay,
    'onboardingSeen': onboardingSeen,
    'mosquePrayers': mosquePrayers,
    'challengeStarts': challengeStarts,
    'cityKey': cityKey,
  };

  static WardiData fromJson(Map<String, dynamic> json) {
    final prayers = <String, Map<String, String>>{};
    final rawPrayers = json['prayers'];
    if (rawPrayers is Map) {
      rawPrayers.forEach((day, value) {
        if (value is Map) {
          final entry = <String, String>{};
          value.forEach((prayer, state) {
            if (prayer is String &&
                state is String &&
                prayerFromKey(prayer) != null) {
              if (PrayerState.fromKey(state) != null) entry[prayer] = state;
            }
          });
          if (entry.isNotEmpty) prayers[day as String] = entry;
        }
      });
    }
    return WardiData(
      prayers: prayers,
      salawat: _intMap(json['salawat']),
      pagesByDay: _intMap(json['pagesByDay']),
      planStartDay: json['planStartDay'] as String?,
      planDays: (json['planDays'] as num?)?.toInt() ?? 30,
      planPages: (json['planPages'] as num?)?.toInt() ?? 604,
      salawatTarget: (json['salawatTarget'] as num?)?.toInt() ?? 200,
      dark: json['dark'] as bool? ?? false,
      firstDay: json['firstDay'] as String?,
      onboardingSeen:
          json['onboardingSeen'] as bool? ??
          (json['firstDay'] != null || prayers.isNotEmpty),
      mosquePrayers: _stringListMap(json['mosquePrayers']),
      challengeStarts: _stringMap(json['challengeStarts']),
      cityKey: json['cityKey'] as String? ?? 'cairo',
    );
  }

  static Map<String, List<String>> _stringListMap(Object? raw) {
    final result = <String, List<String>>{};
    if (raw is Map) {
      raw.forEach((key, value) {
        if (key is String && value is List) {
          final list = value
              .whereType<String>()
              .where((e) => prayerFromKey(e) != null)
              .toList();
          if (list.isNotEmpty) result[key] = list;
        }
      });
    }
    return result;
  }

  static Map<String, String> _stringMap(Object? raw) {
    final result = <String, String>{};
    if (raw is Map) {
      raw.forEach((key, value) {
        if (key is String && value is String) result[key] = value;
      });
    }
    return result;
  }

  static Map<String, int> _intMap(Object? raw) {
    final result = <String, int>{};
    if (raw is Map) {
      raw.forEach((key, value) {
        if (key is String && value is num && value.toInt() > 0) {
          result[key] = value.toInt();
        }
      });
    }
    return result;
  }

  static WardiData empty() => WardiData();
}

/// Keeps a plan's numbers inside sane bounds whatever the user types.
int clampPlanDays(int days) => days.clamp(1, 365);

int clampPlanPages(int pages) => pages.clamp(1, 6040);

int clampTarget(int target) => target.clamp(1, 5000);

/// True when [day] is a real `YYYY-MM-DD` key.
bool isValidDayKey(String key) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(key)) return false;
  try {
    return dayKey(parseDayKey(key)) == key;
  } on FormatException {
    return false;
  }
}
