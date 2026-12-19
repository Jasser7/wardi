import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/dates.dart';
import '../core/worship.dart' as worship;
import 'models.dart';

/// Holds the state, writes every change straight to disk, and notifies the UI.
class WardiStore extends ChangeNotifier {
  WardiStore({this.storageKey = 'wardi.v1'});

  final String storageKey;

  WardiData _data = WardiData.empty();
  bool _loaded = false;
  DateTime _today = DateTime.now();

  WardiData get data => _data;
  bool get loaded => _loaded;
  bool get dark => _data.dark;
  DateTime get today => _today;
  String get todayKey => dayKey(_today);

  Future<void> load({DateTime? now}) async {
    _today = now ?? DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    _data = decode(raw);
    if (_data.firstDay == null && _data.prayers.isEmpty && _data.salawat.isEmpty) {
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
      if (json is Map) return WardiData.fromJson(Map<String, dynamic>.from(json));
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
    if (dayKey(next) != dayKey(_today)) {
      _today = next;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------- prayers

  Future<void> setPrayer(Prayer prayer, PrayerState? state, {String? day}) async {
    _data.setState(day ?? todayKey, prayer, state);
    await _save();
  }

  Future<void> toggleOnTime(Prayer prayer, {String? day}) async {
    final key = day ?? todayKey;
    final current = _data.stateOn(key, prayer);
    await setPrayer(prayer, current == PrayerState.onTime ? null : PrayerState.onTime, day: key);
  }

  Future<void> markMadeUp(Prayer prayer, {String? day}) async {
    final key = day ?? todayKey;
    final current = _data.stateOn(key, prayer);
    await setPrayer(prayer, current == PrayerState.madeUp ? null : PrayerState.madeUp, day: key);
  }

  // ---------------------------------------------------------------- salawat

  Future<void> addSalawat(int amount, {String? day}) async {
    _data.addSalawat(day ?? todayKey, amount);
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

  Future<void> startPlan({required int days, required int pages, DateTime? start}) async {
    _data.startPlan(
      startDay: dayKey(start ?? _today),
      days: clampPlanDays(days),
      pages: clampPlanPages(pages),
    );
    await _save();
  }

  Future<void> addPages(int pages, {String? day}) async {
    _data.addPages(day ?? todayKey, pages);
    await _save();
  }

  Future<void> clearPlan() async {
    _data.clearPlan();
    await _save();
  }

  // ------------------------------------------------------------------- misc

  Future<void> toggleDark() async {
    _data.dark = !_data.dark;
    await _save();
  }

  Future<void> resetEverything() async {
    _data.clearAll();
    _data.firstDay = dayKey(_today);
    await _save();
  }

  worship.KhatmaStatus get khatma => worship.khatmaStatus(_data, _today);
}
