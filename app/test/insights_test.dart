import 'package:flutter_test/flutter_test.dart';
import 'package:mallow/format.dart';
import 'package:mallow/insights.dart';
import 'package:mallow/models.dart';
import 'package:mallow/seed.dart';

BabyEvent _event(
  String id,
  EventKind kind,
  DateTime at, {
  int? amount,
  int? duration,
  DiaperType? diaper,
  double? weight,
  double? height,
  double? head,
  String? food,
  FoodReaction? reaction,
  bool allergen = false,
}) {
  return BabyEvent(
    id: id,
    kind: kind,
    at: at,
    amountMl: amount,
    durationMin: duration,
    diaperType: diaper,
    weightKg: weight,
    heightCm: height,
    headCm: head,
    foodName: food,
    foodReaction: reaction,
    foodAllergen: allergen,
  );
}

void main() {
  final now = DateTime(2026, 12, 27, 10, 40);

  group('nap window', () {
    test('wake windows shift with age', () {
      expect(wakeWindowMinutes(0), (45, 75));
      expect(wakeWindowMinutes(3), (75, 120));
      expect(wakeWindowMinutes(4), (105, 150));
      expect(wakeWindowMinutes(8), (135, 180));
      expect(wakeWindowMinutes(11), (150, 210));
      expect(wakeWindowMinutes(18), (195, 270));
      expect(wakeWindowMinutes(30), (270, 360));
    });

    test('null until a sleep has been logged', () {
      expect(nextNapWindow(lastWakeEnd: null, now: now, ageMonths: 4), isNull);
    });

    test('predicts a rounded range before the window opens', () {
      final w = nextNapWindow(
        lastWakeEnd: DateTime(2026, 12, 27, 9, 35),
        now: now,
        ageMonths: 4,
      )!;
      expect(w.start, DateTime(2026, 12, 27, 11, 20));
      expect(w.end, DateTime(2026, 12, 27, 12, 5));
      expect(w.overdue, isFalse);
    });

    test('offers a near-term range inside the window', () {
      final w = nextNapWindow(
        lastWakeEnd: DateTime(2026, 12, 27, 9, 35),
        now: DateTime(2026, 12, 27, 11, 50),
        ageMonths: 4,
      )!;
      expect(w.start, DateTime(2026, 12, 27, 11, 55));
      expect(w.end, DateTime(2026, 12, 27, 12, 20));
      expect(w.overdue, isFalse);
    });

    test('flags overdue after the window closes', () {
      final w = nextNapWindow(
        lastWakeEnd: DateTime(2026, 12, 27, 9, 35),
        now: DateTime(2026, 12, 27, 12, 10),
        ageMonths: 4,
      )!;
      expect(w.start, DateTime(2026, 12, 27, 12, 15));
      expect(w.end, DateTime(2026, 12, 27, 12, 45));
      expect(w.overdue, isTrue);
    });
  });

  group('sample week', () {
    test('matches the promise on the marketing page', () {
      final profile = sampleProfile(now);
      final events = seedSampleEvents(now);
      BabyEvent? latest(EventKind kind) {
        final list = events.where((e) => e.kind == kind).toList()
          ..sort((a, b) => b.at.compareTo(a.at));
        return list.isEmpty ? null : list.first;
      }

      expect(profile.name, 'Luz');
      expect(profile.caregiver, 'AP');
      expect(ageLabel(profile.birthDate, now), '4 months old');

      final feed = latest(EventKind.feed)!;
      expect(feed.amountMl, 120);
      expect(timeAgo(feed.at, now), '2h 10m ago');

      final sleep = latest(EventKind.sleep)!;
      expect(sleep.durationMin, 38);
      expect(timeAgo(sleep.at, now), '1h 05m ago');

      final diaper = latest(EventKind.diaper)!;
      expect(diaper.diaperType, DiaperType.wet);
      expect(timeAgo(diaper.at, now), '32m ago');

      expect(latest(EventKind.pump)!.amountMl, 90);
      expect(isSameDay(latest(EventKind.pump)!.at, now), isTrue);
      expect(latest(EventKind.tummy)!.durationMin, 12);
      expect(isSameDay(latest(EventKind.tummy)!.at, now), isTrue);

      final growth = latest(EventKind.growth)!;
      expect(growth.weightKg, 6.4);
      expect(growth.heightCm, 62.1);
      expect(growth.headCm, 40.8);
      expect(events.where((e) => e.kind == EventKind.food), isEmpty);

      // Sample IDs are unique and seeded entries serialize cleanly.
      final ids = events.map((e) => e.id).toSet();
      expect(ids.length, events.length);
      for (final e in events) {
        expect(BabyEvent.fromJson(e.toJson()), isNotNull);
      }
      expect(events.any((e) => e.at.isAfter(now)), isFalse);
    });

    test('seed works just after midnight without logging future entries', () {
      final early = DateTime(2026, 12, 27, 0, 5);
      final events = seedSampleEvents(early);
      expect(events.any((e) => e.at.isAfter(early)), isFalse);
      // The hero feed lands just before midnight and still reads 120 mL, 2h 10m.
      final latestFeed = events.where((e) => e.kind == EventKind.feed).reduce(
            (a, b) => a.at.isAfter(b.at) ? a : b,
          );
      expect(latestFeed.amountMl, 120);
      expect(latestFeed.at, DateTime(2026, 12, 26, 21, 55));
      expect(timeAgo(latestFeed.at, early), '2h 10m ago');
      // Pump and tummy time nudged into today so today's totals still show.
      final pump = events.firstWhere((e) => e.kind == EventKind.pump && isSameDay(e.at, early));
      final tummy = events.firstWhere((e) => e.kind == EventKind.tummy && isSameDay(e.at, early));
      expect(pump.amountMl, 90);
      expect(tummy.durationMin, 12);
      expect(pump.at.isAfter(early), isFalse);
      expect(tummy.at.isAfter(early), isFalse);
    });
  });

  group('descriptions', () {
    test('eventDetail and daySummaryLine', () {
      expect(eventDetail(_event('1', EventKind.feed, now, amount: 120)), '120 mL');
      expect(eventDetail(_event('2', EventKind.sleep, now, duration: 38)), '38m');
      expect(eventDetail(_event('3', EventKind.diaper, now, diaper: DiaperType.both)), 'Wet + soiled');
      expect(eventDetail(_event('4', EventKind.tummy, now, duration: 12)), '12m');
      expect(eventDetail(_event('5', EventKind.growth, now, weight: 6.4)), '6.4 kg');
      expect(
        eventDetail(_event('6', EventKind.food, now, food: 'Pear', reaction: FoodReaction.liked, allergen: true)),
        'Pear · Liked · common allergen',
      );
      expect(
        daySummaryLine([
          _event('a', EventKind.feed, now, amount: 120),
          _event('b', EventKind.feed, now, amount: 90),
          _event('c', EventKind.sleep, now, duration: 65),
          _event('d', EventKind.diaper, now, diaper: DiaperType.wet),
          _event('e', EventKind.pump, now, amount: 90),
          _event('f', EventKind.growth, now, weight: 6.4),
        ]),
        '2 feeds · 210 mL · 1h 05m sleep · 1 diaper · 90 mL pumped · 1 measurement',
      );
      expect(daySummaryLine(const []), '');
    });
  });

  group('trends', () {
    test('feeding week with real gaps', () {
      final events = [
        _event('a', EventKind.feed, DateTime(2026, 12, 26, 23), amount: 100),
        _event('b', EventKind.feed, DateTime(2026, 12, 27, 3, 30), amount: 120),
        _event('c', EventKind.feed, DateTime(2026, 12, 27, 8, 30), amount: 100),
        // Outside the 7-day window.
        _event('old', EventKind.feed, DateTime(2026, 12, 20, 23, 59), amount: 999),
        // In the future, ignored.
        _event('future', EventKind.feed, DateTime(2026, 12, 27, 11), amount: 999),
      ];
      final r = buildTrendReport(TrendMetric.feeding, events, now);
      expect(r.hasData, isTrue);
      expect([for (final p in r.points) p.value], [0, 0, 0, 0, 0, 100, 220]);
      expect([for (final p in r.points) p.dayLabel], ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Today']);
      expect(r.points.last.isToday, isTrue);
      expect([for (final p in r.points) p.valueLabel], ['0', '0', '0', '0', '0', '100', '220']);
      expect(r.headline, '3 feeds · 320 mL');
      expect(r.averageValue, '0.4 feeds');
      expect(r.averageCaption, '46 mL a day');
      expect(r.stats.first.label, 'Longest gap');
      expect(r.stats.first.value, '5h');
      expect(r.stats.last.value, '220 mL');
    });

    test('sleep week', () {
      final events = [
        _event('a', EventKind.sleep, DateTime(2026, 12, 21, 6, 20), duration: 540),
        _event('b', EventKind.sleep, DateTime(2026, 12, 24, 14), duration: 60),
        _event('c', EventKind.sleep, DateTime(2026, 12, 27, 9, 35), duration: 38),
      ];
      final r = buildTrendReport(TrendMetric.sleep, events, now);
      expect(r.headline, '10h 38m total');
      expect(r.averageValue, '1.5h');
      expect(r.averageCaption, '1h 31m a day');
      expect([for (final p in r.points) p.valueLabel], ['9h', '0m', '0m', '1h', '0m', '0m', '38m']);
      expect(r.stats[0].value, '0.4');
      expect(r.stats[1].value, '9h');
      expect(r.blurb, 'About 1h 31m a day across 3 sleeps. Longest stretch: 9h.');
    });

    test('diapers week counts wet and soiled buckets', () {
      final events = [
        _event('a', EventKind.diaper, DateTime(2026, 12, 27, 10, 8), diaper: DiaperType.wet),
        _event('b', EventKind.diaper, DateTime(2026, 12, 27, 7, 30), diaper: DiaperType.both),
        _event('c', EventKind.diaper, DateTime(2026, 12, 25, 12), diaper: DiaperType.soiled),
      ];
      final r = buildTrendReport(TrendMetric.diapers, events, now);
      expect(r.headline, '3 changes');
      expect(r.points[6].value, 2);
      expect(r.points[4].value, 1);
      expect(r.stats[0].value, '2'); // wet or both
      expect(r.stats[1].value, '2'); // soiled or both
      expect(r.blurb, 'About 0.4 changes a day. Wet or both: 2. Soiled or both: 2.');
    });

    test('pump and tummy weeks', () {
      final events = [
        _event('p1', EventKind.pump, DateTime(2026, 12, 27, 7, 25), amount: 90),
        _event('p2', EventKind.pump, DateTime(2026, 12, 26, 21, 30), amount: 100),
        _event('t1', EventKind.tummy, DateTime(2026, 12, 27, 6, 20), duration: 12),
        _event('t2', EventKind.tummy, DateTime(2026, 12, 26, 11), duration: 14),
      ];
      final pump = buildTrendReport(TrendMetric.pump, events, now);
      expect(pump.headline, '190 mL total');
      expect(pump.averageValue, '27 mL');
      expect(pump.stats[0].value, '2 of 7');
      expect(pump.stats[1].value, '100 mL');
      expect(pump.points[6].valueLabel, '90');

      final tummy = buildTrendReport(TrendMetric.tummy, events, now);
      expect(tummy.headline, '26m total');
      expect(tummy.averageValue, '4m');
      expect(tummy.stats[0].value, '2');
      expect(tummy.stats[1].value, '14m');
      expect(tummy.points[6].valueLabel, '12m');
    });

    test('empty week is honest', () {
      for (final metric in TrendMetric.values) {
        final r = buildTrendReport(metric, const [], now);
        expect(r.hasData, isFalse);
        expect(r.points, hasLength(7));
        expect(r.blurb, contains('Nothing logged in the last 7 days'));
      }
    });
  });

  group('growth', () {
    final events = seedSampleEvents(now);

    test('readings are oldest first and skip missing measures', () {
      final weight = growthReadingsOf(events, GrowthMetric.weight);
      expect([for (final r in weight) r.value], [3.2, 4.1, 4.9, 5.7, 6.4]);
      expect(growthReadingsOf([_event('h', EventKind.growth, now, height: 60)], GrowthMetric.weight), isEmpty);
      expect(growthReadingsOf([_event('h', EventKind.growth, now, height: 60)], GrowthMetric.height), hasLength(1));
    });

    test('deltas and captions', () {
      final weight = growthReadingsOf(events, GrowthMetric.weight);
      final height = growthReadingsOf(events, GrowthMetric.height);
      final head = growthReadingsOf(events, GrowthMetric.head);
      expect(growthChange(weight, GrowthMetric.weight), '+0.7 kg');
      expect(growthChange(height, GrowthMetric.height), '+2.8 cm');
      expect(growthChange(head, GrowthMetric.head), '+1.2 cm');
      expect(growthCaption(weight, GrowthMetric.weight, now: now), 'Up 0.7 kg since 27 Nov.');
      expect(growthCaption(const [], GrowthMetric.weight, now: now), 'No weight readings yet.');
      expect(
        growthCaption(const <GrowthReading>[], GrowthMetric.height, now: now),
        'No height readings yet.',
      );
      final single = [weight.last];
      expect(growthChange(single, GrowthMetric.weight), isNull);
      expect(growthCaption(single, GrowthMetric.weight, now: now), 'First weight reading: 6.4 kg.');
      final sameDay = [
        GrowthReading(at: DateTime(2026, 12, 27, 8), value: 6.4),
        GrowthReading(at: DateTime(2026, 12, 27, 10), value: 6.4),
      ];
      expect(growthCaption(sameDay, GrowthMetric.weight, now: now), 'Same weight as today.');
      final down = [
        GrowthReading(at: DateTime(2026, 12, 26, 8), value: 6.5),
        GrowthReading(at: DateTime(2026, 12, 27, 10), value: 6.4),
      ];
      expect(growthCaption(down, GrowthMetric.weight, now: now), 'Down 0.1 kg since 26 Dec.');
    });
  });

  group('food groups', () {
    test('groups by name, keeps latest reaction and any allergen flag', () {
      final events = [
        _event('a', EventKind.food, DateTime(2026, 12, 20, 9), food: 'Pear', reaction: FoodReaction.unsure),
        _event('b', EventKind.food, DateTime(2026, 12, 22, 9), food: 'Pear ', reaction: FoodReaction.liked),
        _event('c', EventKind.food, DateTime(2026, 12, 21, 9), food: 'Oats', reaction: FoodReaction.okay),
        _event('d', EventKind.food, DateTime(2026, 12, 23, 9), food: 'Peanut', reaction: FoodReaction.reaction, allergen: true),
        _event('e', EventKind.food, DateTime(2026, 12, 24, 9), food: '  '),
        _event('f', EventKind.feed, DateTime(2026, 12, 24, 9), amount: 100),
      ];
      final groups = groupFoods(events);
      expect([for (final g in groups) g.name], ['Peanut', 'Oats', 'Pear']);
      final pear = groups[2];
      expect(pear.times, 2);
      expect(pear.reaction, FoodReaction.liked);
      expect(pear.allergen, isFalse);
      expect(pear.latest.id, 'b');
      expect(pear.firstAt, DateTime(2026, 12, 20, 9));
      expect(pear.lastAt, DateTime(2026, 12, 22, 9));
      expect(groups.first.allergen, isTrue);
      expect(groups.first.reaction, FoodReaction.reaction);
    });

    test('allergen on an older log still marks the group', () {
      final groups = groupFoods([
        _event('a', EventKind.food, DateTime(2026, 12, 20), food: 'Egg', reaction: FoodReaction.okay, allergen: true),
        _event('b', EventKind.food, DateTime(2026, 12, 22), food: 'Egg', reaction: FoodReaction.liked),
      ]);
      expect(groups.single.allergen, isTrue);
      expect(groups.single.reaction, FoodReaction.liked);
    });
  });
}
