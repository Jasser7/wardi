import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/dates.dart';
import '../core/prayer_times.dart';
import '../core/worship.dart' as worship;
import 'models.dart';

/// Holds the state, writes every change straight to disk, and notifies the UI.
class WardiStore extends ChangeNotifier {
  WardiStore({this.storageKey = 'wardi.v1'});

  final String storageKey;

  WardiData _data = WardiData.empty();
  bool _loaded = false;
  bool _liveClock = false;
  bool get liveClock => _liveClock;
  DateTime _today = DateTime.now();
  int? _lastSalawat;
  int? _lastPages;
  bool get canUndoSalawat => _lastSalawat != null;
  bool get canUndoPages => _lastPages != null;

  WardiData get data => _data;
  bool get loaded => _loaded;
  bool get dark => _data.dark;
  DateTime get today => _today;
  String get todayKey => dayKey(_today);

  Future<void> load({DateTime? now}) async {
    _liveClock = now == null;
    _today = now ?? DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    _data = decode(raw);
    if (_data.firstDay == null &&
        _data.prayers.isEmpty &&
        _data.salawat.isEmpty) {
      _data.firstDay = dayKey(_today);
    }
    _loaded = true;
    notifyListeners();
  }

  static WardiData decode(String? raw) {
    if (raw == null || raw.isEmpty) return WardiData.empty();
    try {
      final json = jsonDecode(raw);
      if (json is Map<String, dynamic>) return WardiData.fromJson(json);
      if (json is Map) {
        return WardiData.fromJson(Map<String, dynamic>.from(json));
      }
    } on FormatException {
      return WardiData.empty();
    }
    return WardiData.empty();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode(_data.toJson()));
    notifyListeners();
  }

  /// Keeps the day current if the app stayed open across midnight.
  void refreshToday({DateTime? now}) {
    final next = now ?? DateTime.now();
    if (next.difference(_today).inMinutes != 0) {
      _today = next;
      notifyListeners();
    }
  }

  DayPrayerTimes get prayerTimes =>
      prayerTimesFor(_today, cityByKey(_data.cityKey));
  PrayerWindow windowFor(Prayer prayer) => prayerTimes.window(prayer, _today);

  Future<void> setCity(String key) async {
    _data.cityKey = cityByKey(key).key;
    await _save();
  }

  // ---------------------------------------------------------------- prayers

  Future<void> setPrayer(
    Prayer prayer,
    PrayerState? state, {
    String? day,
  }) async {
    _data.setState(day ?? todayKey, prayer, state);
    await _save();
  }

  Future<void> toggleOnTime(Prayer prayer, {String? day}) async {
    final key = day ?? todayKey;
    final current = _data.stateOn(key, prayer);
    // «في وقتها» only inside the prayer's window today; clearing is allowed.
    if (key == todayKey &&
        current != PrayerState.onTime &&
        windowFor(prayer) != PrayerWindow.current) {
      return;
    }
    await setPrayer(
      prayer,
      current == PrayerState.onTime ? null : PrayerState.onTime,
      day: key,
    );
  }

  Future<void> markMadeUp(Prayer prayer, {String? day}) async {
    final key = day ?? todayKey;
    final current = _data.stateOn(key, prayer);
    if (key == todayKey &&
        current != PrayerState.madeUp &&
        windowFor(prayer) != PrayerWindow.after) {
      return;
    }
    await setPrayer(
      prayer,
      current == PrayerState.madeUp ? null : PrayerState.madeUp,
      day: key,
    );
  }

  // ---------------------------------------------------------------- salawat

  Future<void> addSalawat(int amount, {String? day}) async {
    _data.addSalawat(day ?? todayKey, amount);
    _lastSalawat = amount;
    await _save();
  }

  Future<void> undoSalawat() async {
    final amount = _lastSalawat;
    if (amount == null) return;
    _lastSalawat = null;
    _data.addSalawat(todayKey, -amount);
    await _save();
  }

  Future<void> resetSalawat({String? day}) async {
    _data.salawat.remove(day ?? todayKey);
    await _save();
  }

  Future<void> setSalawatTarget(int target) async {
    _data.salawatTarget = clampTarget(target);
    await _save();
  }

  // ------------------------------------------------------------------ quran

  Future<void> startPlan({
    required int days,
    required int pages,
    DateTime? start,
  }) async {
    _data.startPlan(
      startDay: dayKey(start ?? _today),
      days: clampPlanDays(days),
      pages: clampPlanPages(pages),
    );
    await _save();
  }

  Future<void> addPages(int pages, {String? day}) async {
    _data.addPages(day ?? todayKey, pages);
    _lastPages = pages;
    await _save();
  }

  /// Marks the mushaf as read up to [page], crediting the difference to
  /// today. No-op without a plan or when the page is already read.
  Future<void> markPageRead(int page) async {
    if (!_data.hasPlan) return;
    final target = page.clamp(1, 604);
    final diff = target - _data.pagesRead;
    if (diff <= 0) return;
    await addPages(diff);
  }

  Future<void> undoPages() async {
    final pages = _lastPages;
    if (pages == null) return;
    _lastPages = null;
    _data.addPages(todayKey, -pages);
    await _save();
  }

  Future<void> clearPlan() async {
    _data.clearPlan();
    await _save();
  }

  // ------------------------------------------------------------------- misc

  Future<void> toggleMosque(Prayer prayer) async {
    final window = windowFor(prayer);
    // Before its time a prayer cannot be marked at all; turning mosque off
    // is always allowed so mistakes can be corrected.
    if (!_data.inMosque(todayKey, prayer) && window == PrayerWindow.before) {
      return;
    }
    _data.toggleMosque(
      todayKey,
      prayer,
      state: window == PrayerWindow.after
          ? PrayerState.madeUp
          : PrayerState.onTime,
    );
    await _save();
  }

  Future<void> startChallenge(worship.ChallengeKind kind) async {
    _data.challengeStarts[kind.key] = todayKey;
    await _save();
  }

  Future<void> restartChallenge(worship.ChallengeKind kind) =>
      startChallenge(kind);

  Future<void> finishOnboarding() async {
    _data.onboardingSeen = true;
    _data.firstDay ??= todayKey;
    await _save();
  }

  String exportBackup() =>
      const JsonEncoder.withIndent('  ').convert(_data.toJson());

  Future<bool> importBackup(String raw) async {
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return false;
      final imported = WardiData.fromJson(Map<String, dynamic>.from(json));
      imported.onboardingSeen = true;
      _data = imported;
      _lastSalawat = null;
      _lastPages = null;
      await _save();
      return true;
    } on FormatException {
      return false;
    }
  }

  Future<void> toggleDark() async {
    _data.dark = !_data.dark;
    await _save();
  }

  Future<void> resetEverything() async {
    _data.clearAll();
    _data.firstDay = dayKey(_today);
    _data.onboardingSeen = true;
    _lastSalawat = null;
    _lastPages = null;
    await _save();
  }

  worship.KhatmaStatus get khatma => worship.khatmaStatus(_data, _today);
}
