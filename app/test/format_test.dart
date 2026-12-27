import 'package:flutter_test/flutter_test.dart';
import 'package:mallow/format.dart';

void main() {
  group('calendar helpers', () {
    test('addMonths clamps to the last day of the target month', () {
      expect(addMonths(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
      expect(addMonths(DateTime(2028, 1, 31), 1), DateTime(2028, 2, 29));
      expect(addMonths(DateTime(2026, 3, 31), -1), DateTime(2026, 2, 28));
      expect(minusMonths(DateTime(2026, 12, 27), 4), DateTime(2026, 8, 27));
      expect(addMonths(DateTime(2026, 12, 15), 2), DateTime(2027, 2, 15));
    });

    test('calendarDaysBetween and addCalendarDays', () {
      final d = DateTime(2026, 12, 27, 23, 30);
      expect(calendarDaysBetween(DateTime(2026, 12, 20), d), 7);
      expect(calendarDaysBetween(DateTime(2026, 12, 27), DateTime(2026, 12, 27, 0, 1)), 0);
      expect(addCalendarDays(DateTime(2026, 12, 31), 1), DateTime(2027, 1, 1));
      expect(isYesterday(DateTime(2026, 12, 26, 23, 59), d), isTrue);
      expect(isYesterday(DateTime(2026, 12, 25), d), isFalse);
    });

    test('roundUpToFive rounds up and clears seconds', () {
      expect(roundUpToFive(DateTime(2026, 1, 1, 10, 40)), DateTime(2026, 1, 1, 10, 40));
      expect(roundUpToFive(DateTime(2026, 1, 1, 10, 40, 1)), DateTime(2026, 1, 1, 10, 45));
      expect(roundUpToFive(DateTime(2026, 1, 1, 10, 43, 59)), DateTime(2026, 1, 1, 10, 45));
      expect(roundUpToFive(DateTime(2026, 1, 1, 23, 58)), DateTime(2026, 1, 2, 0, 0));
    });

    test('sameMinute compares minute precision', () {
      expect(
        sameMinute(DateTime(2026, 1, 1, 10, 40, 1), DateTime(2026, 1, 1, 10, 40, 59)),
        isTrue,
      );
      expect(
        sameMinute(DateTime(2026, 1, 1, 10, 40), DateTime(2026, 1, 1, 10, 41)),
        isFalse,
      );
    });
  });

  group('age', () {
    test('completedMonths counts whole calendar months', () {
      expect(completedMonths(DateTime(2026, 8, 27, 9), DateTime(2026, 12, 27, 10)), 4);
      expect(completedMonths(DateTime(2026, 8, 27, 9), DateTime(2026, 12, 27, 8)), 3);
      expect(completedMonths(DateTime(2026, 8, 27), DateTime(2026, 8, 26)), 0);
      expect(completedMonths(DateTime(2026, 1, 31), DateTime(2026, 2, 28)), 0);
      expect(completedMonths(DateTime(2024, 12, 27), DateTime(2026, 12, 27)), 24);
      expect(completedMonths(DateTime(2026, 12, 28), DateTime(2026, 12, 27)), 0);
    });

    test('ageLabel reads plainly', () {
      final now = DateTime(2026, 12, 27, 10, 40);
      expect(ageLabel(DateTime(2026, 12, 27), now), 'newborn');
      expect(ageLabel(DateTime(2026, 12, 28), now), 'newborn');
      expect(ageLabel(DateTime(2026, 12, 26), now), '1 day old');
      expect(ageLabel(DateTime(2026, 12, 18), now), '9 days old');
      expect(ageLabel(DateTime(2026, 12, 13), now), '2 weeks old');
      expect(ageLabel(DateTime(2026, 10, 27), now), '2 months old');
      expect(ageLabel(DateTime(2026, 8, 27), now), '4 months old');
      expect(ageLabel(DateTime(2025, 11, 27), now), '13 months old');
      expect(ageLabel(DateTime(2026, 1, 27), now), '11 months old');
      expect(ageLabel(DateTime(2024, 11, 27), now), '2 years 1 month old');
      expect(ageLabel(DateTime(2024, 12, 27), now), '2 years old');
      expect(ageLabel(DateTime(2024, 12, 20), now), '2 years old');
    });
  });

  group('time and durations', () {
    final now = DateTime(2026, 12, 27, 10, 40);

    test('timeAgo', () {
      expect(timeAgo(now.add(const Duration(minutes: 3)), now), 'just now');
      expect(timeAgo(now.subtract(const Duration(seconds: 30)), now), 'just now');
      expect(timeAgo(now.subtract(const Duration(minutes: 5)), now), '5m ago');
      expect(timeAgo(DateTime(2026, 12, 27, 8, 30), now), '2h 10m ago');
      expect(timeAgo(DateTime(2026, 12, 27, 9, 35), now), '1h 05m ago');
      expect(timeAgo(DateTime(2026, 12, 26, 9, 40), now), 'Yesterday');
      expect(timeAgo(DateTime(2026, 12, 24, 18), now), '3d ago');
      expect(timeAgo(DateTime(2026, 12, 20, 10), now), '7d ago');
    });

    test('durationShort and durationCompact', () {
      expect(durationShort(-3), '0m');
      expect(durationShort(0), '0m');
      expect(durationShort(45), '45m');
      expect(durationShort(60), '1h');
      expect(durationShort(65), '1h 05m');
      expect(durationShort(570), '9h 30m');
      expect(durationShort(638), '10h 38m');
      expect(durationCompact(45), '45m');
      expect(durationCompact(60), '1h');
      expect(durationCompact(605), '10h05');
    });

    test('clock labels', () {
      expect(clock12(DateTime(2026, 12, 27, 0, 5)), '12:05am');
      expect(clock12(DateTime(2026, 12, 27, 4, 12)), '4:12am');
      expect(clock12(DateTime(2026, 12, 27, 12)), '12:00pm');
      expect(clock12(DateTime(2026, 12, 27, 16, 42)), '4:42pm');
      expect(clockShort(DateTime(2026, 12, 27, 0, 5)), '12:05');
      expect(clockShort(DateTime(2026, 12, 27, 10, 40)), '10:40');
      expect(clock24(DateTime(2026, 12, 27, 8, 3)), '08:03');
    });

    test('dayLabel and date labels', () {
      expect(dayLabel(DateTime(2026, 12, 27, 1), now), 'Today');
      expect(dayLabel(DateTime(2026, 12, 26, 23), now), 'Yesterday');
      expect(dayLabel(DateTime(2026, 12, 24), now), 'Thu 24 Dec');
      expect(dayLabel(DateTime(2026, 12, 21), now), 'Mon 21 Dec');
      expect(weekdayShort(DateTime(2026, 12, 27)), 'Sun');
      expect(dateMedium(DateTime(2026, 12, 27)), '27 Dec 2026');
      expect(dateShort(DateTime(2026, 12, 24)), '24 Dec');
    });
  });

  group('numbers', () {
    test('numberLabel', () {
      expect(numberLabel(6.0), '6');
      expect(numberLabel(6.4), '6.4');
      expect(numberLabel(0.7000000000000002), '0.7');
      expect(numberLabel(-0.0), '0');
      expect(numberLabel(62.1), '62.1');
    });

    test('signedChange', () {
      expect(signedChange(0.7000000000000002, 'kg'), '+0.7 kg');
      expect(signedChange(-0.1, 'kg'), '−0.1 kg');
      expect(signedChange(0.01, 'kg'), 'No change');
      expect(signedChange(-0.04, 'cm'), 'No change');
    });

    test('grouped', () {
      expect(grouped(0), '0');
      expect(grouped(999), '999');
      expect(grouped(1240), '1,240');
      expect(grouped(1234567), '1,234,567');
      expect(grouped(-4200), '-4,200');
    });
  });
}
