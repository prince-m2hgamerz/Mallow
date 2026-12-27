import 'dart:collection';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'format.dart';
import 'insights.dart';
import 'models.dart';
import 'seed.dart';

/// Everything Mallow knows, kept in SharedPreferences on this phone.
/// There is no network client, account, sync or analytics anywhere in the app.
class AppStore extends ChangeNotifier {
  AppStore._(
    this._prefs,
    this._clock,
    this._profile,
    this._events,
    this._aiDismissed,
  ) {
    _resort();
  }

  static const profileKey = 'mallow.v1.profile';
  static const eventsKey = 'mallow.v1.events';
  static const aiDismissedKey = 'mallow.v1.aiDismissed';

  final SharedPreferences _prefs;
  final DateTime Function() _clock;
  BabyProfile _profile;
  final List<BabyEvent> _events;
  List<BabyEvent> _sorted = const [];
  bool _aiDismissed;
  bool _napDismissed = false;
  int _seq = 0;

  /// First launch (or unreadable data) seeds Luz's demo week. After that the
  /// stored profile and events load as they were saved.
  static Future<AppStore> load({
    DateTime Function()? clock,
    SharedPreferences? prefs,
  }) async {
    final c = clock ?? DateTime.now;
    final p = prefs ?? await SharedPreferences.getInstance();
    BabyProfile? profile;
    List<BabyEvent>? events;
    try {
      final rawProfile = p.getString(profileKey);
      if (rawProfile != null) {
        profile = BabyProfile.fromJson(jsonDecode(rawProfile));
      }
      final rawEvents = p.getString(eventsKey);
      if (rawEvents != null) {
        final decoded = jsonDecode(rawEvents);
        if (decoded is List) {
          events = <BabyEvent>[];
          for (final item in decoded) {
            final e = BabyEvent.fromJson(item);
            if (e != null) events.add(e);
          }
        }
      }
    } catch (_) {
      profile = null;
      events = null;
    }

    if (profile != null && events != null) {
      return AppStore._(
        p,
        c,
        profile,
        events,
        p.getBool(aiDismissedKey) ?? false,
      );
    }

    final n = c();
    final seeded = AppStore._(
      p,
      c,
      sampleProfile(n),
      seedSampleEvents(n),
      false,
    );
    await seeded._persistAll();
    return seeded;
  }

  // ---------------------------------------------------------------------------
  // Reads
  // ---------------------------------------------------------------------------

  DateTime get now => _clock();

  BabyProfile get profile => _profile;

  /// Newest first.
  List<BabyEvent> get events => UnmodifiableListView(_sorted);

  bool get aiDismissed => _aiDismissed;
  bool get napDismissed => _napDismissed;
  String get ageText => ageLabel(_profile.birthDate, now);
  int get ageMonths => completedMonths(_profile.birthDate, now);

  void _resort() {
    _sorted = List<BabyEvent>.of(_events)
      ..sort((a, b) {
        final byTime = b.at.compareTo(a.at);
        return byTime != 0 ? byTime : b.id.compareTo(a.id);
      });
  }

  BabyEvent? latestOf(EventKind kind) {
    for (final e in _sorted) {
      if (e.kind == kind) return e;
    }
    return null;
  }

  List<BabyEvent> eventsOf(EventKind kind) =>
      _sorted.where((e) => e.kind == kind).toList();

  List<BabyEvent> eventsOn(DateTime day) =>
      _sorted.where((e) => isSameDay(e.at, day)).toList();

  BabyEvent? get lastFeed => latestOf(EventKind.feed);
  BabyEvent? get lastSleep => latestOf(EventKind.sleep);
  BabyEvent? get lastDiaper => latestOf(EventKind.diaper);
  BabyEvent? get lastPump => latestOf(EventKind.pump);
  BabyEvent? get lastTummy => latestOf(EventKind.tummy);
  BabyEvent? get lastGrowth => latestOf(EventKind.growth);
  BabyEvent? get lastFood => latestOf(EventKind.food);

  int _sumToday(EventKind kind, int? Function(BabyEvent e) value) {
    final n = now;
    var total = 0;
    for (final e in _events) {
      if (e.kind == kind && isSameDay(e.at, n)) total += value(e) ?? 0;
    }
    return total;
  }

  int get todayPumpMl => _sumToday(EventKind.pump, (e) => e.amountMl);
  int get todayTummyMin => _sumToday(EventKind.tummy, (e) => e.durationMin);
  int get todayFeedMl => _sumToday(EventKind.feed, (e) => e.amountMl);
  int get todayFeedCount => _sumToday(EventKind.feed, (_) => 1);
  int get todayDiaperCount => _sumToday(EventKind.diaper, (_) => 1);
  int get todaySleepMin => _sumToday(EventKind.sleep, (e) => e.durationMin);

  /// Predicted next nap for the Activity pill, or null when there's no sleep
  /// logged yet. Wake windows shift with age; see [wakeWindowMinutes].
  NapWindow? get napWindow {
    final sleep = lastSleep;
    if (sleep == null) return null;
    return nextNapWindow(
      lastWakeEnd: sleep.at,
      now: now,
      ageMonths: ageMonths,
    );
  }

  TrendReport trendReport(TrendMetric metric) =>
      buildTrendReport(metric, _events, now);

  List<GrowthReading> growthReadings(GrowthMetric metric) =>
      growthReadingsOf(_events, metric);

  List<FoodGroup> get foodGroups => groupFoods(_events);

  // ---------------------------------------------------------------------------
  // Writes — each persists before listeners hear about it, and rolls back if
  // the local save fails.
  // ---------------------------------------------------------------------------

  String _newId() => 'e-${now.microsecondsSinceEpoch}-${_seq++}';

  static BabyEvent _withId(BabyEvent e, String id) => BabyEvent(
        id: id,
        kind: e.kind,
        at: e.at,
        amountMl: e.amountMl,
        durationMin: e.durationMin,
        diaperType: e.diaperType,
        weightKg: e.weightKg,
        heightCm: e.heightCm,
        headCm: e.headCm,
        foodName: e.foodName,
        foodReaction: e.foodReaction,
        foodAllergen: e.foodAllergen,
      );

  Future<void> addEvent(BabyEvent draft) async {
    final saved =
        draft.id.isEmpty ? _withId(draft, _newId()) : draft;
    _events.add(saved);
    try {
      await _persistEvents();
    } catch (_) {
      _events.remove(saved);
      rethrow;
    }
    if (saved.kind == EventKind.sleep) _napDismissed = false;
    _resort();
    notifyListeners();
  }

  Future<void> updateEvent(BabyEvent updated) async {
    final index = _events.indexWhere((e) => e.id == updated.id);
    if (index < 0) return;
    final previous = _events[index];
    _events[index] = updated;
    try {
      await _persistEvents();
    } catch (_) {
      _events[index] = previous;
      rethrow;
    }
    if (updated.kind == EventKind.sleep) _napDismissed = false;
    _resort();
    notifyListeners();
  }

  Future<void> removeEvent(String id) async {
    final index = _events.indexWhere((e) => e.id == id);
    if (index < 0) return;
    final removed = _events.removeAt(index);
    try {
      await _persistEvents();
    } catch (_) {
      _events.insert(index, removed);
      rethrow;
    }
    if (removed.kind == EventKind.sleep) _napDismissed = false;
    _resort();
    notifyListeners();
  }

  Future<void> updateProfile(BabyProfile profile) async {
    final previous = _profile;
    _profile = profile;
    try {
      await _persistProfile();
    } catch (_) {
      _profile = previous;
      rethrow;
    }
    notifyListeners();
  }

  Future<void> setAiDismissed(bool value) async {
    if (_aiDismissed == value) return;
    final previous = _aiDismissed;
    _aiDismissed = value;
    try {
      final ok = await _prefs.setBool(aiDismissedKey, value);
      if (!ok) throw StateError('Could not save');
    } catch (_) {
      _aiDismissed = previous;
      rethrow;
    }
    notifyListeners();
  }

  /// Hides the nap pill until the next sleep is logged. Session-only.
  void dismissNap() {
    if (_napDismissed) return;
    _napDismissed = true;
    notifyListeners();
  }

  /// Replaces everything with Luz's demo week, relative to now.
  Future<void> resetToSample() async {
    final n = now;
    final oldProfile = _profile;
    final oldEvents = List<BabyEvent>.of(_events);
    final oldAi = _aiDismissed;
    _profile = sampleProfile(n);
    _events
      ..clear()
      ..addAll(seedSampleEvents(n));
    _aiDismissed = false;
    _napDismissed = false;
    try {
      await _persistAll();
    } catch (_) {
      _profile = oldProfile;
      _events
        ..clear()
        ..addAll(oldEvents);
      _aiDismissed = oldAi;
      rethrow;
    }
    _resort();
    notifyListeners();
  }

  /// Clears every entry and resets to a blank baby ready to set up.
  Future<void> startFresh() async {
    final n = now;
    final oldProfile = _profile;
    final oldEvents = List<BabyEvent>.of(_events);
    final oldAi = _aiDismissed;
    _profile = BabyProfile(
      name: 'Baby',
      birthDate: dateOnly(n),
      caregiver: 'You',
    );
    _events.clear();
    _aiDismissed = false;
    _napDismissed = false;
    try {
      await _persistAll();
    } catch (_) {
      _profile = oldProfile;
      _events
        ..clear()
        ..addAll(oldEvents);
      _aiDismissed = oldAi;
      rethrow;
    }
    _resort();
    notifyListeners();
  }

  Future<void> _persistAll() async {
    await _persistProfile();
    await _persistEvents();
    final ok = await _prefs.setBool(aiDismissedKey, _aiDismissed);
    if (!ok) throw StateError('Could not save');
  }

  Future<void> _persistProfile() async {
    final ok = await _prefs.setString(profileKey, jsonEncode(_profile.toJson()));
    if (!ok) throw StateError('Could not save profile');
  }

  Future<void> _persistEvents() async {
    final raw = jsonEncode([for (final e in _events) e.toJson()]);
    final ok = await _prefs.setString(eventsKey, raw);
    if (!ok) throw StateError('Could not save events');
  }
}
