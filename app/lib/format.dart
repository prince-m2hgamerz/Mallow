/// Small, dependency-free formatting and calendar helpers. All times are local.
library;

String two(int n) => n.toString().padLeft(2, '0');

DateTime dateOnly(DateTime t) => DateTime(t.year, t.month, t.day);

/// Drops seconds and milliseconds.
DateTime floorMinute(DateTime t) =>
    DateTime(t.year, t.month, t.day, t.hour, t.minute);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Calendar-day arithmetic that stays on midnight across DST changes.
DateTime addCalendarDays(DateTime d, int days) =>
    DateTime(d.year, d.month, d.day + days);

/// Whole calendar days from [from] to [to] (positive when [to] is later).
int calendarDaysBetween(DateTime from, DateTime to) => DateTime.utc(
      to.year,
      to.month,
      to.day,
    ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

/// Adds calendar months, clamping the day to the target month's last day.
/// 31 Jan + 1 month = 28/29 Feb.
DateTime addMonths(DateTime d, int months) {
  final total = d.year * 12 + (d.month - 1) + months;
  final year = total ~/ 12;
  final month = total % 12 + 1;
  final lastDay = DateTime(year, month + 1, 0).day;
  return DateTime(year, month, d.day > lastDay ? lastDay : d.day);
}

DateTime minusMonths(DateTime d, int months) => addMonths(d, -months);

bool isYesterday(DateTime t, DateTime now) =>
    isSameDay(t, addCalendarDays(dateOnly(now), -1));

/// "just now", "35m ago", "2h 10m ago", "Yesterday", "4d ago".
String timeAgo(DateTime t, DateTime now) {
  final diff = now.difference(t);
  if (diff.isNegative || diff.inSeconds < 45) return 'just now';
  final minutes = diff.inMinutes;
  if (minutes < 1) return 'just now';
  if (minutes < 60) return '${minutes}m ago';
  final hours = minutes ~/ 60;
  if (hours < 24) return '${hours}h ${two(minutes % 60)}m ago';
  final days = calendarDaysBetween(dateOnly(t), dateOnly(now));
  if (days <= 1) return 'Yesterday';
  return '${days}d ago';
}

/// "45m", "1h", "1h 05m", "9h 30m".
String durationShort(int totalMinutes) {
  final m = totalMinutes < 0 ? 0 : totalMinutes;
  if (m < 60) return '${m}m';
  final h = m ~/ 60;
  final rem = m % 60;
  if (rem == 0) return '${h}h';
  return '${h}h ${two(rem)}m';
}

/// Compact chart label: "45m", "9h", "11h40".
String durationCompact(int totalMinutes) {
  final m = totalMinutes < 0 ? 0 : totalMinutes;
  if (m < 60) return '${m}m';
  final h = m ~/ 60;
  final rem = m % 60;
  if (rem == 0) return '${h}h';
  return '${h}h${two(rem)}';
}

/// "4:12am" — lower-case, no space, matching the marketing clock rail.
String clock12(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${two(t.minute)}${t.hour < 12 ? 'am' : 'pm'}';
}

/// "10:40" — used inside the nap prediction range.
String clockShort(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${two(t.minute)}';
}

/// Rounds up to the nearest 5 minutes, seconds cleared.
DateTime roundUpToFive(DateTime t) {
  final base = floorMinute(t);
  final add = (5 - (base.minute % 5)) % 5;
  return base.add(Duration(minutes: add == 0 && t.second > 0 ? 5 : add));
}

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// "Mon" … "Sun".
String weekdayShort(DateTime t) => _weekdays[t.weekday - 1];

/// "Today", "Yesterday", "Sat 26 Dec".
String dayLabel(DateTime t, DateTime now) {
  if (isSameDay(t, now)) return 'Today';
  if (isYesterday(t, now)) return 'Yesterday';
  final wd = _weekdays[t.weekday - 1];
  return '$wd ${t.day} ${_months[t.month - 1]}';
}

/// "26 Dec 2026".
String dateMedium(DateTime t) => '${t.day} ${_months[t.month - 1]} ${t.year}';

/// "26 Dec" for chart x-axis labels.
String dateShort(DateTime t) => '${t.day} ${_months[t.month - 1]}';

/// Absolute age in completed calendar months (never negative).
int completedMonths(DateTime birth, DateTime now) {
  var months = (now.year - birth.year) * 12 + (now.month - birth.month);
  if (now.day < birth.day) {
    months -= 1;
  } else if (now.day == birth.day &&
      (now.hour < birth.hour ||
          (now.hour == birth.hour &&
              (now.minute < birth.minute ||
                  (now.minute == birth.minute && now.second < birth.second))))) {
    months -= 1;
  }
  return months < 0 ? 0 : months;
}

/// "4 months old", "3 weeks old", "1 year 4 months old".
String ageLabel(DateTime birth, DateTime now) {
  final days = calendarDaysBetween(dateOnly(birth), dateOnly(now));
  if (days <= 0) return 'newborn';
  if (days < 14) return days == 1 ? '1 day old' : '$days days old';
  final months = completedMonths(birth, now);
  if (months < 2) {
    final weeks = days ~/ 7;
    return weeks == 1 ? '1 week old' : '$weeks weeks old';
  }
  if (months < 24) return '$months months old';
  final years = months ~/ 12;
  final rem = months % 12;
  final base = years == 1 ? '1 year' : '$years years';
  if (rem == 0) return '$base old';
  return '$base $rem ${rem == 1 ? 'month' : 'months'} old';
}

/// Drops a trailing ".0" and keeps at most one decimal.
String numberLabel(double value) {
  if ((value - value.roundToDouble()).abs() < 0.001) {
    return value.round().toString();
  }
  return value.toStringAsFixed(1);
}

/// "+0.6 kg", "−0.1 kg", or "No change".
String signedChange(double delta, String unit) {
  if (delta.abs() < 0.05) return 'No change';
  final sign = delta > 0 ? '+' : '−';
  return '$sign${numberLabel(delta.abs())} $unit';
}

/// Comma-grouped integer, e.g. 1,240.
String grouped(int value) {
  final s = value.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return value < 0 ? '-$b' : b.toString();
}

/// "08:23" style 24-hour clock.
String clock24(DateTime t) => '${two(t.hour)}:${two(t.minute)}';

bool sameMinute(DateTime a, DateTime b) =>
    a.year == b.year &&
    a.month == b.month &&
    a.day == b.day &&
    a.hour == b.hour &&
    a.minute == b.minute;
