import 'format.dart';
import 'models.dart';

/// The demo baby shown on the marketing page and on first launch.
const sampleBabyName = 'Luz';
const sampleCaregiver = 'AP';

BabyProfile sampleProfile(DateTime now) => BabyProfile(
      name: sampleBabyName,
      birthDate: minusMonths(dateOnly(now), 4),
      caregiver: sampleCaregiver,
    );

/// A deterministic week of demo data, built backwards from [rawNow] so the
/// home screen shows real relative numbers on first launch:
/// last feed 2h 10m ago (120 mL), last sleep 1h 05m ago, a wet diaper,
/// 90 mL pumped today and 12m of tummy time today.
List<BabyEvent> seedSampleEvents(DateTime rawNow) {
  final base = floorMinute(rawNow);
  final windowStart = addCalendarDays(dateOnly(base), -6);
  final events = <BabyEvent>[];
  var seq = 0;
  String nextId(String prefix) => 'sample-$prefix-${seq++}';

  DateTime at(Duration ago) => base.subtract(ago);
  DateTime day(int daysAgo, int hour, [int minute = 0]) =>
      DateTime(base.year, base.month, base.day - daysAgo, hour, minute);

  /// A time [ago] earlier, nudged into today if that would cross midnight.
  DateTime todayAt(Duration ago) {
    final candidate = base.subtract(ago);
    if (isSameDay(candidate, base)) return candidate;
    final minutesToday = base.hour * 60 + base.minute;
    if (minutesToday <= 0) return base;
    final room = minutesToday - 1;
    final minutes = ago.inMinutes < room ? ago.inMinutes : room;
    return base.subtract(Duration(minutes: minutes < 0 ? 0 : minutes));
  }

  // ---- Feeds: the hero feed, then roughly every 3 hours back through the week.
  const feedAmounts = [
    120, 100, 110, 95, 125, 105, 115, 120, 90, 130, 100, 110, 120, 95, //
    105, 125, 110, 100, 120, 90, 115, 120, 105, 95, 130, 110, 100, 120,
  ];
  const feedGaps = [
    165, 185, 170, 190, 160, 180, 175, 150, 195, 170, 165, 185, 175, 155, //
    190, 180, 160, 170, 185, 150, 175, 190, 170, 165, 180, 155, 185, 170,
  ];
  var feedAt = at(const Duration(hours: 2, minutes: 10));
  events.add(BabyEvent(
    id: nextId('feed'),
    kind: EventKind.feed,
    at: feedAt,
    amountMl: 120,
  ));
  for (var i = 0; i < 200; i++) {
    final next = feedAt.subtract(Duration(minutes: feedGaps[i % feedGaps.length]));
    if (next.isBefore(windowStart)) break;
    events.add(BabyEvent(
      id: nextId('feed'),
      kind: EventKind.feed,
      at: next,
      amountMl: feedAmounts[(i + 1) % feedAmounts.length],
    ));
    feedAt = next;
  }

  // ---- Sleep: nightly stretches plus three naps on each past day, and the
  // hero nap at 1h 05m ago (38m) so the home screen reads "1h 05m ago".
  const nightMins = [540, 550, 560, 530, 555, 545, 540];
  const napMins = [
    [40, 85, 35],
    [45, 80, 40],
    [35, 90, 30],
    [42, 75, 38],
    [38, 88, 36],
    [45, 82, 32],
  ];
  const napEnds = [(8, 45), (12, 15), (16, 10)];
  for (var d = 1; d <= 6; d++) {
    final nightEnd = day(d, 6, 20);
    events.add(BabyEvent(
      id: nextId('sleep'),
      kind: EventKind.sleep,
      at: nightEnd,
      durationMin: nightMins[d % 7],
    ));
    final naps = napMins[(d - 1) % napMins.length];
    for (var n = 0; n < napEnds.length; n++) {
      events.add(BabyEvent(
        id: nextId('sleep'),
        kind: EventKind.sleep,
        at: day(d, napEnds[n].$1, napEnds[n].$2),
        durationMin: naps[n],
      ));
    }
  }
  final heroNapEnd = at(const Duration(hours: 1, minutes: 5));
  final heroNapStart = heroNapEnd.subtract(const Duration(minutes: 38));
  final nightEndToday = day(0, 6, 20);
  if (!nightEndToday.isAfter(heroNapStart.subtract(const Duration(minutes: 20)))) {
    events.add(BabyEvent(
      id: nextId('sleep'),
      kind: EventKind.sleep,
      at: nightEndToday,
      durationMin: 540,
    ));
  }
  events.add(BabyEvent(
    id: nextId('sleep'),
    kind: EventKind.sleep,
    at: heroNapEnd,
    durationMin: 38,
  ));

  // ---- Diapers: the hero wet diaper at 32m ago, then a steady trail.
  const diaperTypes = [
    DiaperType.wet, DiaperType.wet, DiaperType.soiled, DiaperType.wet,
    DiaperType.wet, DiaperType.both, DiaperType.wet, DiaperType.soiled,
    DiaperType.wet, DiaperType.wet, DiaperType.soiled, DiaperType.wet,
    DiaperType.wet, DiaperType.both, DiaperType.wet,
  ];
  const diaperGaps = [185, 205, 195, 220, 185, 210, 195, 225, 200, 190, 215, 195, 205, 220];
  var diaperAt = at(const Duration(minutes: 32));
  events.add(BabyEvent(
    id: nextId('diaper'),
    kind: EventKind.diaper,
    at: diaperAt,
    diaperType: DiaperType.wet,
  ));
  for (var i = 0; i < 200; i++) {
    final next = diaperAt.subtract(Duration(minutes: diaperGaps[i % diaperGaps.length]));
    if (next.isBefore(windowStart)) break;
    events.add(BabyEvent(
      id: nextId('diaper'),
      kind: EventKind.diaper,
      at: next,
      diaperType: diaperTypes[(i + 1) % diaperTypes.length],
    ));
    diaperAt = next;
  }

  // ---- Pump: 90 mL today (the hero figure), one session on each past day.
  events.add(BabyEvent(
    id: nextId('pump'),
    kind: EventKind.pump,
    at: todayAt(const Duration(hours: 3, minutes: 15)),
    amountMl: 90,
  ));
  const pumpMins = [90, 80, 100, 90, 70, 95];
  for (var d = 1; d <= 6; d++) {
    events.add(BabyEvent(
      id: nextId('pump'),
      kind: EventKind.pump,
      at: day(d, 21, 30),
      amountMl: pumpMins[d - 1],
    ));
  }

  // ---- Tummy time: 12m today, one session on each past day.
  events.add(BabyEvent(
    id: nextId('tummy'),
    kind: EventKind.tummy,
    at: todayAt(const Duration(hours: 4, minutes: 20)),
    durationMin: 12,
  ));
  const tummyMins = [15, 10, 16, 12, 14, 12];
  for (var d = 1; d <= 6; d++) {
    events.add(BabyEvent(
      id: nextId('tummy'),
      kind: EventKind.tummy,
      at: day(d, 11, 0),
      durationMin: tummyMins[d - 1],
    ));
  }

  // ---- Growth: birth, monthly clinic checks, and a fresh measurement
  // two days ago. 6.4 kg, 62.1 cm, head 40.8 cm.
  final birth = minusMonths(dateOnly(base), 4);
  const growthRows = [
    (0, 3.2, 49.0, 34.5),
    (1, 4.1, 53.2, 36.6),
    (2, 4.9, 56.4, 38.1),
    (3, 5.7, 59.3, 39.6),
  ];
  for (final row in growthRows) {
    events.add(BabyEvent(
      id: nextId('growth'),
      kind: EventKind.growth,
      at: addMonths(birth, row.$1).add(const Duration(hours: 9)),
      weightKg: row.$2,
      heightCm: row.$3,
      headCm: row.$4,
    ));
  }
  events.add(BabyEvent(
    id: nextId('growth'),
    kind: EventKind.growth,
    at: day(2, 9, 0),
    weightKg: 6.4,
    heightCm: 62.1,
    headCm: 40.8,
  ));

  return events;
}
