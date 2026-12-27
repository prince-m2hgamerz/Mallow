import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mallow/format.dart';
import 'package:mallow/insights.dart';
import 'package:mallow/models.dart';
import 'package:mallow/seed.dart';
import 'package:mallow/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final fixed = DateTime(2026, 12, 27, 10, 40);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('first launch seeds Luz and saves everything', () async {
    final store = await AppStore.load(clock: () => fixed);
    final prefs = await SharedPreferences.getInstance();

    expect(store.profile.name, 'Luz');
    expect(store.profile.initials, 'AP');
    expect(store.ageText, '4 months old');
    expect(store.events.length, seedSampleEvents(fixed).length);
    expect(store.lastFeed!.amountMl, 120);
    expect(store.lastFeed!.at, DateTime(2026, 12, 27, 8, 30));
    expect(store.todayPumpMl, 90);
    expect(store.todayTummyMin, 12);
    expect(store.aiDismissed, isFalse);
    expect(store.napDismissed, isFalse);

    // Sorted newest first.
    for (var i = 1; i < store.events.length; i++) {
      expect(store.events[i - 1].at.isBefore(store.events[i].at), isFalse);
    }

    expect(prefs.getString(AppStore.profileKey), isNotNull);
    expect(prefs.getString(AppStore.eventsKey), isNotNull);
    expect(prefs.getBool(AppStore.aiDismissedKey), isFalse);
    expect(jsonDecode(prefs.getString(AppStore.eventsKey)!), isA<List<dynamic>>());
  });

  test('second launch loads saved data instead of reseeding', () async {
    final store = await AppStore.load(clock: () => fixed);
    final count = store.events.length;
    // The store clock advances; the saved sample should not be regenerated.
    final later = fixed.add(const Duration(hours: 2));
    final reloaded = await AppStore.load(clock: () => later);

    expect(reloaded.events.length, count);
    expect(reloaded.lastFeed!.id, store.lastFeed!.id);
    expect(reloaded.lastFeed!.at, store.lastFeed!.at);
    expect(reloaded.profile.name, 'Luz');
  });

  test('corrupt or partial data falls back to the sample', () async {
    SharedPreferences.setMockInitialValues({
      AppStore.profileKey: '{not json',
      AppStore.eventsKey: jsonEncode('nope'),
      AppStore.aiDismissedKey: true,
    });
    final store = await AppStore.load(clock: () => fixed);
    expect(store.profile.name, 'Luz');
    expect(store.events.length, seedSampleEvents(fixed).length);
    expect(store.aiDismissed, isFalse);

    // Partial data (valid profile, broken event list) also reseeds both.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      AppStore.profileKey,
      jsonEncode(BabyProfile(name: 'Milo', birthDate: DateTime(2026, 6, 1), caregiver: 'JD').toJson()),
    );
    await prefs.setString(AppStore.eventsKey, 'nope');
    final again = await AppStore.load(clock: () => fixed);
    expect(again.profile.name, 'Luz');
    expect(again.events.length, seedSampleEvents(fixed).length);
  });

  test('add, update and remove persist across reloads', () async {
    final store = await AppStore.load(clock: () => fixed);
    final before = store.events.length;
    final feedsTodayBefore = store.todayFeedCount;
    final mlTodayBefore = store.todayFeedMl;
    var notifications = 0;
    store.addListener(() => notifications++);

    await store.addEvent(BabyEvent(
      id: '',
      kind: EventKind.feed,
      at: fixed,
      amountMl: 150,
    ));
    expect(store.events.length, before + 1);
    expect(notifications, 1);
    final added = store.lastFeed!;
    expect(added.amountMl, 150);
    expect(added.id, isNotEmpty);
    expect(store.todayFeedCount, feedsTodayBefore + 1);
    expect(store.todayFeedMl, mlTodayBefore + 150);

    // A second quickly-added event gets a different ID.
    await store.addEvent(BabyEvent(
      id: '',
      kind: EventKind.diaper,
      at: fixed.add(const Duration(seconds: 1)),
      diaperType: DiaperType.both,
    ));
    final addedDiaper = store.lastDiaper!;
    expect(addedDiaper.id, isNot(added.id));
    expect(addedDiaper.diaperType, DiaperType.both);

    // Update.
    await store.updateEvent(BabyEvent(
      id: added.id,
      kind: EventKind.feed,
      at: added.at,
      amountMl: 165,
    ));
    expect(store.lastFeed!.amountMl, 165);
    expect(store.lastFeed!.id, added.id);

    final reloaded = await AppStore.load(clock: () => fixed);
    expect(reloaded.events.length, before + 2);
    expect(reloaded.lastFeed!.amountMl, 165);

    // Remove.
    await reloaded.removeEvent(added.id);
    expect(reloaded.events.length, before + 1);
    expect(reloaded.events.any((e) => e.id == added.id), isFalse);
    final afterRemove = await AppStore.load(clock: () => fixed);
    expect(afterRemove.events.length, before + 1);
    expect(afterRemove.events.any((e) => e.id == added.id), isFalse);

    await afterRemove.removeEvent('missing-id');
    expect(afterRemove.events.length, before + 1);
  });

  test('update missing id is a no-op', () async {
    final store = await AppStore.load(clock: () => fixed);
    final count = store.events.length;
    await store.updateEvent(BabyEvent(id: 'nope', kind: EventKind.feed, at: fixed, amountMl: 10));
    expect(store.events.length, count);
  });

  test('today totals only count today', () async {
    final store = await AppStore.load(clock: () => fixed);
    final pumpBefore = store.todayPumpMl;
    await store.addEvent(BabyEvent(
      id: '',
      kind: EventKind.pump,
      at: fixed.subtract(const Duration(days: 1)),
      amountMl: 200,
    ));
    await store.addEvent(BabyEvent(
      id: '',
      kind: EventKind.pump,
      at: fixed,
      amountMl: 30,
    ));
    await store.addEvent(BabyEvent(
      id: '',
      kind: EventKind.tummy,
      at: fixed,
      durationMin: 8,
    ));
    expect(store.todayPumpMl, pumpBefore + 30);
    expect(store.todayTummyMin, 20);
  });

  test('AI card dismiss persists until reset', () async {
    final store = await AppStore.load(clock: () => fixed);
    var notified = 0;
    store.addListener(() => notified++);
    await store.setAiDismissed(true);
    expect(store.aiDismissed, isTrue);
    expect(notified, 1);
    await store.setAiDismissed(true); // no-op, no notify
    expect(notified, 1);

    final reloaded = await AppStore.load(clock: () => fixed);
    expect(reloaded.aiDismissed, isTrue);

    await reloaded.resetToSample();
    expect(reloaded.aiDismissed, isFalse);
    expect(reloaded.profile.name, 'Luz');
    final afterReset = await AppStore.load(clock: () => fixed);
    expect(afterReset.aiDismissed, isFalse);
  });

  test('nap pill can be dismissed; sleep changes bring it back', () async {
    final store = await AppStore.load(clock: () => fixed);
    expect(store.napWindow, isNotNull);
    store.dismissNap();
    expect(store.napDismissed, isTrue);
    store.dismissNap();
    expect(store.napDismissed, isTrue);

    // Non-sleep entries leave it dismissed.
    await store.addEvent(BabyEvent(id: '', kind: EventKind.feed, at: fixed, amountMl: 60));
    expect(store.napDismissed, isTrue);

    // Logging a sleep resets the hint.
    await store.addEvent(BabyEvent(id: '', kind: EventKind.sleep, at: fixed, durationMin: 30));
    expect(store.napDismissed, isFalse);
    expect(store.napWindow!.overdue, isFalse);

    // Editing a sleep also resets it.
    store.dismissNap();
    await store.updateEvent(BabyEvent(id: store.lastSleep!.id, kind: EventKind.sleep, at: fixed, durationMin: 35));
    expect(store.napDismissed, isFalse);

    // So does removing a sleep.
    store.dismissNap();
    await store.removeEvent(store.lastSleep!.id);
    expect(store.napDismissed, isFalse);
  });

  test('nap window is null without any sleep', () async {
    final store = await AppStore.load(clock: () => fixed);
    for (final e in store.eventsOf(EventKind.sleep)) {
      await store.removeEvent(e.id);
    }
    expect(store.napWindow, isNull);
  });

  test('updateProfile saves and reloads', () async {
    final store = await AppStore.load(clock: () => fixed);
    await store.updateProfile(BabyProfile(
      name: 'Milo',
      birthDate: DateTime(2026, 6, 1),
      caregiver: 'JD',
    ));
    expect(store.profile.name, 'Milo');
    expect(store.ageText, '6 months old');
    final reloaded = await AppStore.load(clock: () => fixed);
    expect(reloaded.profile.name, 'Milo');
    expect(reloaded.profile.birthDate, DateTime(2026, 6, 1));
    expect(reloaded.profile.initials, 'JD');
  });

  test('startFresh clears every entry and sets up a blank baby', () async {
    final store = await AppStore.load(clock: () => fixed);
    await store.setAiDismissed(true);
    store.dismissNap();
    var notified = 0;
    store.addListener(() => notified++);

    await store.startFresh();
    expect(notified, 1);
    expect(store.events, isEmpty);
    expect(store.profile.name, 'Baby');
    expect(store.profile.caregiver, 'You');
    expect(store.profile.initials, 'YO');
    expect(store.profile.birthDate, DateTime(2026, 12, 27));
    expect(store.ageText, 'newborn');
    expect(store.aiDismissed, isFalse);
    expect(store.napDismissed, isFalse);
    expect(store.napWindow, isNull);
    expect(store.lastFeed, isNull);
    expect(store.todayPumpMl, 0);
    expect(store.foodGroups, isEmpty);
    expect(store.growthReadings(GrowthMetric.weight), isEmpty);
    expect(isSameDay(store.profile.birthDate, fixed), isTrue);

    final reloaded = await AppStore.load(clock: () => fixed);
    expect(reloaded.events, isEmpty);
    expect(reloaded.profile.name, 'Baby');
  });

  test('resetToSample replaces custom entries with a fresh demo week', () async {
    final store = await AppStore.load(clock: () => fixed);
    await store.updateProfile(BabyProfile(
      name: 'Milo',
      birthDate: DateTime(2026, 6, 1),
      caregiver: 'JD',
    ));
    await store.addEvent(BabyEvent(id: '', kind: EventKind.feed, at: fixed, amountMl: 45));
    await store.startFresh();
    await store.resetToSample();
    expect(store.profile.name, sampleBabyName);
    expect(store.profile.caregiver, sampleCaregiver);
    expect(store.profile.birthDate, DateTime(2026, 8, 27));
    expect(store.events.length, seedSampleEvents(fixed).length);
    expect(store.events.any((e) => e.amountMl == 45), isFalse);
    expect(store.ageText, '4 months old');

    final reloaded = await AppStore.load(clock: () => fixed);
    expect(reloaded.profile.name, 'Luz');
    expect(reloaded.events.length, seedSampleEvents(fixed).length);
  });
}
