/// Derived, plain-language numbers for the app: nap windows, 7-day trends,
/// growth deltas and day summaries. Pure functions so they are easy to test.
library;

import 'format.dart';
import 'models.dart';

// ---------------------------------------------------------------------------
// Nap prediction
// ---------------------------------------------------------------------------

class NapWindow {
  const NapWindow({
    required this.start,
    required this.end,
    required this.overdue,
  });

  final DateTime start;
  final DateTime end;

  /// True when the age-typical wake window has already passed.
  final bool overdue;
}

/// Typical wake windows by age, from the first few weeks to toddlerhood.
(int, int) wakeWindowMinutes(int ageMonths) {
  if (ageMonths < 2) return (45, 75);
  if (ageMonths < 4) return (75, 120);
  if (ageMonths < 6) return (105, 150);
  if (ageMonths < 9) return (135, 180);
  if (ageMonths < 12) return (150, 210);
  if (ageMonths < 24) return (195, 270);
  return (270, 360);
}

/// When the next nap is likely, based on the last wake-up. Null until a sleep
/// has been logged. Ranges are rounded up to five minutes.
NapWindow? nextNapWindow({
  required DateTime? lastWakeEnd,
  required DateTime now,
  required int ageMonths,
}) {
  if (lastWakeEnd == null) return null;
  final (minWake, maxWake) = wakeWindowMinutes(ageMonths);
  final earliest = lastWakeEnd.add(Duration(minutes: minWake));
  final latest = lastWakeEnd.add(Duration(minutes: maxWake));
  if (now.isBefore(earliest)) {
    return NapWindow(
      start: roundUpToFive(earliest),
      end: roundUpToFive(latest),
      overdue: false,
    );
  }
  final soon = roundUpToFive(now.add(const Duration(minutes: 5)));
  if (!now.isAfter(latest)) {
    return NapWindow(
      start: soon,
      end: soon.add(const Duration(minutes: 25)),
      overdue: false,
    );
  }
  return NapWindow(
    start: soon,
    end: soon.add(const Duration(minutes: 30)),
    overdue: true,
  );
}

// ---------------------------------------------------------------------------
// Plain descriptions of a single entry
// ---------------------------------------------------------------------------

List<String> growthParts(BabyEvent e) => [
      if (e.weightKg != null) '${numberLabel(e.weightKg!)} kg',
      if (e.heightCm != null) '${numberLabel(e.heightCm!)} cm',
      if (e.headCm != null) 'head ${numberLabel(e.headCm!)} cm',
    ];

String growthInline(BabyEvent e) => growthParts(e).join(' · ');

String foodDetail(BabyEvent e) => [
      e.foodName ?? 'Food',
      if (e.foodReaction != null) e.foodReaction!.label,
      if (e.foodAllergen) 'common allergen',
    ].join(' · ');

/// The second line in History rows, e.g. "120 mL" or "Pear · Liked".
String eventDetail(BabyEvent e) => switch (e.kind) {
      EventKind.feed => '${e.amountMl ?? 0} mL',
      EventKind.sleep => durationShort(e.durationMin ?? 0),
      EventKind.diaper => e.diaperType?.label ?? 'Diaper',
      EventKind.pump => '${e.amountMl ?? 0} mL',
      EventKind.tummy => '${e.durationMin ?? 0}m',
      EventKind.growth => growthInline(e),
      EventKind.food => foodDetail(e),
    };

/// A compact summary of everything logged on one day.
String daySummaryLine(List<BabyEvent> dayEvents) {
  var feeds = 0, feedMl = 0, sleepMin = 0, diapers = 0;
  var pumps = 0, pumpMl = 0, tummyMin = 0, growths = 0, foods = 0;
  for (final e in dayEvents) {
    switch (e.kind) {
      case EventKind.feed:
        feeds++;
        feedMl += e.amountMl ?? 0;
      case EventKind.sleep:
        sleepMin += e.durationMin ?? 0;
      case EventKind.diaper:
        diapers++;
      case EventKind.pump:
        pumps++;
        pumpMl += e.amountMl ?? 0;
      case EventKind.tummy:
        tummyMin += e.durationMin ?? 0;
      case EventKind.growth:
        growths++;
      case EventKind.food:
        foods++;
    }
  }
  final parts = <String>[
    if (feeds > 0) '$feeds ${feeds == 1 ? 'feed' : 'feeds'} · $feedMl mL',
    if (sleepMin > 0) '${durationShort(sleepMin)} sleep',
    if (diapers > 0) '$diapers ${diapers == 1 ? 'diaper' : 'diapers'}',
    if (pumps > 0) '$pumpMl mL pumped',
    if (tummyMin > 0) '${tummyMin}m tummy',
    if (growths > 0) '$growths ${growths == 1 ? 'measurement' : 'measurements'}',
    if (foods > 0) '$foods ${foods == 1 ? 'food' : 'foods'}',
  ];
  return parts.join(' · ');
}

// ---------------------------------------------------------------------------
// Growth series
// ---------------------------------------------------------------------------

enum GrowthMetric { weight, height, head }

extension GrowthMetricX on GrowthMetric {
  String get label => switch (this) {
        GrowthMetric.weight => 'Weight',
        GrowthMetric.height => 'Height',
        GrowthMetric.head => 'Head',
      };

  String get lowerLabel => label.toLowerCase();

  String get unit => this == GrowthMetric.weight ? 'kg' : 'cm';

  double? valueOf(BabyEvent e) => switch (this) {
        GrowthMetric.weight => e.weightKg,
        GrowthMetric.height => e.heightCm,
        GrowthMetric.head => e.headCm,
      };
}

class GrowthReading {
  const GrowthReading({required this.at, required this.value});

  final DateTime at;
  final double value;
}

/// Oldest first, only entries that measured [metric].
List<GrowthReading> growthReadingsOf(Iterable<BabyEvent> events, GrowthMetric metric) {
  final readings = <GrowthReading>[];
  for (final e in events) {
    if (e.kind != EventKind.growth) continue;
    final value = metric.valueOf(e);
    if (value == null || value <= 0) continue;
    readings.add(GrowthReading(at: e.at, value: value));
  }
  readings.sort((a, b) => a.at.compareTo(b.at));
  return readings;
}

/// "+0.6 kg" style change from the previous reading, or null when there is
/// only one reading.
String? growthChange(List<GrowthReading> readings, GrowthMetric metric) {
  if (readings.length < 2) return null;
  final delta = readings.last.value - readings[readings.length - 2].value;
  if (delta.abs() < 0.05) return 'No change';
  final sign = delta > 0 ? '+' : '−';
  return '$sign${numberLabel(delta.abs())} ${metric.unit}';
}

/// "Up 0.6 kg since 25 Dec." / "First weight reading."
String growthCaption(
  List<GrowthReading> readings,
  GrowthMetric metric, {
  required DateTime now,
}) {
  if (readings.isEmpty) return 'No ${metric.lowerLabel} readings yet.';
  if (readings.length == 1) {
    return 'First ${metric.lowerLabel} reading: '
        '${numberLabel(readings.last.value)} ${metric.unit}.';
  }
  final latest = readings.last;
  final previous = readings[readings.length - 2];
  final delta = latest.value - previous.value;
  final when = isSameDay(previous.at, now) ? 'today' : dateShort(previous.at);
  if (delta.abs() < 0.05) {
    return 'Same ${metric.lowerLabel} as $when.';
  }
  final direction = delta > 0 ? 'Up' : 'Down';
  return '$direction ${numberLabel(delta.abs())} ${metric.unit} since $when.';
}

// ---------------------------------------------------------------------------
// 7-day trends
// ---------------------------------------------------------------------------

enum TrendMetric { feeding, sleep, diapers, pump, tummy }

extension TrendMetricX on TrendMetric {
  String get label => switch (this) {
        TrendMetric.feeding => 'Feeding',
        TrendMetric.sleep => 'Sleep',
        TrendMetric.diapers => 'Diapers',
        TrendMetric.pump => 'Pump',
        TrendMetric.tummy => 'Tummy',
      };

  String get chartTitle => switch (this) {
        TrendMetric.feeding => 'Feeds',
        TrendMetric.sleep => 'Sleep',
        TrendMetric.diapers => 'Diapers',
        TrendMetric.pump => 'Pump',
        TrendMetric.tummy => 'Tummy time',
      };
}

class TrendPoint {
  const TrendPoint({
    required this.day,
    required this.value,
    required this.valueLabel,
    required this.dayLabel,
    required this.isToday,
  });

  final DateTime day;
  final double value;
  final String valueLabel;
  final String dayLabel;
  final bool isToday;
}

class TrendStat {
  const TrendStat(this.label, this.value);

  final String label;
  final String value;
}

class TrendReport {
  const TrendReport({
    required this.metric,
    required this.chartTitle,
    required this.headline,
    required this.headlineCaption,
    required this.averageLabel,
    required this.averageValue,
    required this.averageCaption,
    required this.stats,
    required this.blurb,
    required this.points,
    required this.hasData,
  });

  final TrendMetric metric;
  final String chartTitle;
  final String headline;
  final String headlineCaption;
  final String averageLabel;
  final String averageValue;
  final String averageCaption;
  final List<TrendStat> stats;
  final String blurb;
  final List<TrendPoint> points;
  final bool hasData;
}

List<DateTime> lastSevenDays(DateTime now) {
  final d = dateOnly(now);
  return List.generate(7, (i) => DateTime(d.year, d.month, d.day - (6 - i)));
}

TrendReport buildTrendReport(
  TrendMetric metric,
  Iterable<BabyEvent> events,
  DateTime now,
) {
  final days = lastSevenDays(now);
  final start = days.first;
  bool inWindow(BabyEvent e) => !e.at.isBefore(start) && !e.at.isAfter(now);
  int bucket(DateTime at) => calendarDaysBetween(start, at);

  TrendPoint point(int i, double value, String label) => TrendPoint(
        day: days[i],
        value: value,
        valueLabel: label,
        dayLabel: i == 6 ? 'Today' : weekdayShort(days[i]),
        isToday: i == 6,
      );

  switch (metric) {
    case TrendMetric.feeding:
      final feeds = events
          .where((e) => e.kind == EventKind.feed && inWindow(e))
          .toList()
        ..sort((a, b) => a.at.compareTo(b.at));
      final ml = List<int>.filled(7, 0);
      for (final f in feeds) {
        final i = bucket(f.at);
        if (i >= 0 && i < 7) ml[i] += f.amountMl ?? 0;
      }
      final totalFeeds = feeds.length;
      final totalMl = ml.fold<int>(0, (a, b) => a + b);
      final avgFeeds = (totalFeeds / 7).toStringAsFixed(1);
      final avgMl = (totalMl / 7).round();
      final maxDay = ml.fold<int>(0, (a, b) => a > b ? a : b);
      int? longestGap;
      for (var i = 1; i < feeds.length; i++) {
        final gap = feeds[i].at.difference(feeds[i - 1].at).inMinutes;
        if (longestGap == null || gap > longestGap) longestGap = gap;
      }
      final blurb = totalFeeds == 0
          ? 'Nothing logged in the last 7 days. A feed you log will show up here.'
          : longestGap == null
              ? 'One feed logged so far. The longest gap appears once there are two.'
              : 'About $avgFeeds feeds and $avgMl mL a day. Longest gap between feeds: ${durationShort(longestGap)}.';
      return TrendReport(
        metric: metric,
        chartTitle: 'Feeds',
        headline: totalFeeds == 0
            ? 'No feeds logged'
            : '$totalFeeds ${totalFeeds == 1 ? 'feed' : 'feeds'} · ${grouped(totalMl)} mL',
        headlineCaption: 'Last 7 days · mL a day',
        averageLabel: 'Daily average',
        averageValue: '$avgFeeds feeds',
        averageCaption: '$avgMl mL a day',
        stats: [
          TrendStat('Longest gap', longestGap == null ? '—' : durationShort(longestGap)),
          TrendStat('Biggest day', maxDay == 0 ? '—' : '${grouped(maxDay)} mL'),
        ],
        blurb: blurb,
        points: [
          for (var i = 0; i < 7; i++) point(i, ml[i].toDouble(), grouped(ml[i])),
        ],
        hasData: totalFeeds > 0,
      );

    case TrendMetric.sleep:
      final sleeps = events
          .where((e) => e.kind == EventKind.sleep && inWindow(e))
          .toList()
        ..sort((a, b) => a.at.compareTo(b.at));
      final mins = List<int>.filled(7, 0);
      var totalMin = 0;
      var longest = 0;
      for (final s in sleeps) {
        final d = s.durationMin ?? 0;
        totalMin += d;
        if (d > longest) longest = d;
        final i = bucket(s.at);
        if (i >= 0 && i < 7) mins[i] += d;
      }
      final count = sleeps.length;
      final avgMin = (totalMin / 7).round();
      final avgHours = (totalMin / 7 / 60).toStringAsFixed(1);
      final blurb = count == 0
          ? 'Nothing logged in the last 7 days. Sleep you log will show up here.'
          : 'About ${durationShort(avgMin)} a day across $count ${count == 1 ? 'sleep' : 'sleeps'}. Longest stretch: ${durationShort(longest)}.';
      return TrendReport(
        metric: metric,
        chartTitle: 'Sleep',
        headline: count == 0 ? 'No sleep logged' : '${durationShort(totalMin)} total',
        headlineCaption: 'Last 7 days · per day',
        averageLabel: 'Daily average',
        averageValue: '${avgHours}h',
        averageCaption: '${durationShort(avgMin)} a day',
        stats: [
          TrendStat('Sleeps a day', (count / 7).toStringAsFixed(1)),
          TrendStat('Longest stretch', longest == 0 ? '—' : durationShort(longest)),
        ],
        blurb: blurb,
        points: [
          for (var i = 0; i < 7; i++)
            point(i, mins[i].toDouble(), durationCompact(mins[i])),
        ],
        hasData: count > 0,
      );

    case TrendMetric.diapers:
      final diapers = events
          .where((e) => e.kind == EventKind.diaper && inWindow(e))
          .toList()
        ..sort((a, b) => a.at.compareTo(b.at));
      final counts = List<int>.filled(7, 0);
      var wet = 0, soiled = 0;
      for (final d in diapers) {
        final i = bucket(d.at);
        if (i >= 0 && i < 7) counts[i]++;
        final type = d.diaperType;
        if (type == DiaperType.wet || type == DiaperType.both) wet++;
        if (type == DiaperType.soiled || type == DiaperType.both) soiled++;
      }
      final total = diapers.length;
      final avg = (total / 7).toStringAsFixed(1);
      final blurb = total == 0
          ? 'Nothing logged in the last 7 days. Diaper changes you log will show up here.'
          : 'About $avg changes a day. Wet or both: $wet. Soiled or both: $soiled.';
      return TrendReport(
        metric: metric,
        chartTitle: 'Diapers',
        headline: total == 0
            ? 'No diapers logged'
            : '$total ${total == 1 ? 'change' : 'changes'}',
        headlineCaption: 'Last 7 days · per day',
        averageLabel: 'Daily average',
        averageValue: avg,
        averageCaption: 'changes a day',
        stats: [
          TrendStat('Wet or both', '$wet'),
          TrendStat('Soiled or both', '$soiled'),
        ],
        blurb: blurb,
        points: [
          for (var i = 0; i < 7; i++) point(i, counts[i].toDouble(), '${counts[i]}'),
        ],
        hasData: total > 0,
      );

    case TrendMetric.pump:
      final pumps = events
          .where((e) => e.kind == EventKind.pump && inWindow(e))
          .toList()
        ..sort((a, b) => a.at.compareTo(b.at));
      final ml = List<int>.filled(7, 0);
      for (final p in pumps) {
        final i = bucket(p.at);
        if (i >= 0 && i < 7) ml[i] += p.amountMl ?? 0;
      }
      final total = ml.fold<int>(0, (a, b) => a + b);
      final avg = (total / 7).round();
      final maxDay = ml.fold<int>(0, (a, b) => a > b ? a : b);
      final daysPumped = ml.where((v) => v > 0).length;
      final blurb = pumps.isEmpty
          ? 'Nothing logged in the last 7 days. Pumps you log will show up here.'
          : '${pumps.length} ${pumps.length == 1 ? 'pump' : 'pumps'} across $daysPumped ${daysPumped == 1 ? 'day' : 'days'} in the last 7 days.';
      return TrendReport(
        metric: metric,
        chartTitle: 'Pump',
        headline: pumps.isEmpty ? 'No pumping logged' : '${grouped(total)} mL total',
        headlineCaption: 'Last 7 days · mL a day',
        averageLabel: 'Daily average',
        averageValue: '${grouped(avg)} mL',
        averageCaption: 'a day on average',
        stats: [
          TrendStat('Days pumped', '$daysPumped of 7'),
          TrendStat('Biggest day', maxDay == 0 ? '—' : '${grouped(maxDay)} mL'),
        ],
        blurb: blurb,
        points: [
          for (var i = 0; i < 7; i++) point(i, ml[i].toDouble(), grouped(ml[i])),
        ],
        hasData: pumps.isNotEmpty,
      );

    case TrendMetric.tummy:
      final sessions = events
          .where((e) => e.kind == EventKind.tummy && inWindow(e))
          .toList()
        ..sort((a, b) => a.at.compareTo(b.at));
      final mins = List<int>.filled(7, 0);
      var longest = 0;
      for (final s in sessions) {
        final d = s.durationMin ?? 0;
        if (d > longest) longest = d;
        final i = bucket(s.at);
        if (i >= 0 && i < 7) mins[i] += d;
      }
      final total = mins.fold<int>(0, (a, b) => a + b);
      final avg = (total / 7).round();
      final blurb = sessions.isEmpty
          ? 'Nothing logged in the last 7 days. Tummy time you log will show up here.'
          : 'About $avg ${avg == 1 ? 'minute' : 'minutes'} a day across ${sessions.length} ${sessions.length == 1 ? 'session' : 'sessions'}.';
      return TrendReport(
        metric: metric,
        chartTitle: 'Tummy time',
        headline: sessions.isEmpty ? 'No tummy time logged' : '${total}m total',
        headlineCaption: 'Last 7 days · minutes a day',
        averageLabel: 'Daily average',
        averageValue: '${avg}m',
        averageCaption: 'a day on average',
        stats: [
          TrendStat('Sessions', '${sessions.length}'),
          TrendStat('Longest', longest == 0 ? '—' : '${longest}m'),
        ],
        blurb: blurb,
        points: [
          for (var i = 0; i < 7; i++) point(i, mins[i].toDouble(), '${mins[i]}m'),
        ],
        hasData: sessions.isNotEmpty,
      );
  }
}

// ---------------------------------------------------------------------------
// Food groups
// ---------------------------------------------------------------------------

class FoodGroup {
  FoodGroup({
    required this.name,
    required this.firstAt,
    required this.lastAt,
    required this.times,
    required this.reaction,
    required this.allergen,
    required this.latest,
  });

  final String name;
  final DateTime firstAt;
  final DateTime lastAt;
  final int times;
  final FoodReaction? reaction;
  final bool allergen;

  /// The most recent log for this food, used when editing.
  final BabyEvent latest;
}

/// One group per distinct food, newest first-taste first.
List<FoodGroup> groupFoods(Iterable<BabyEvent> events) {
  final byKey = <String, List<BabyEvent>>{};
  for (final e in events) {
    if (e.kind != EventKind.food) continue;
    final name = (e.foodName ?? '').trim();
    if (name.isEmpty) continue;
    byKey.putIfAbsent(name.toLowerCase(), () => []).add(e);
  }
  final groups = <FoodGroup>[];
  for (final list in byKey.values) {
    list.sort((a, b) => a.at.compareTo(b.at));
    final first = list.first;
    final latest = list.last;
    groups.add(FoodGroup(
      name: latest.foodName?.trim() ?? first.foodName?.trim() ?? 'Food',
      firstAt: first.at,
      lastAt: latest.at,
      times: list.length,
      reaction: latest.foodReaction ?? first.foodReaction,
      allergen: list.any((e) => e.foodAllergen),
      latest: latest,
    ));
  }
  groups.sort((a, b) => b.firstAt.compareTo(a.firstAt));
  return groups;
}
