import 'package:intl/intl.dart';

/// Bangladesh has no daylight saving, so a fixed +6 offset is exact.
const dhakaOffset = Duration(hours: 6);

/// Wall-clock time in Dhaka (as a UTC-flagged DateTime, so day maths is safe).
DateTime toDhaka(DateTime t) => t.toUtc().add(dhakaOffset);

DateTime fromDhaka(DateTime wall) =>
    DateTime.utc(wall.year, wall.month, wall.day, wall.hour, wall.minute, wall.second)
        .subtract(dhakaOffset);

DateTime dhakaNow() => toDhaka(DateTime.now());

/// Start of the Dhaka day that contains [t], as a real instant.
DateTime dayStart(DateTime t) {
  final w = toDhaka(t);
  return fromDhaka(DateTime.utc(w.year, w.month, w.day));
}

DateTime nextDayStart(DateTime t) => dayStart(t).add(const Duration(days: 1));

bool sameDay(DateTime a, DateTime b) => dayStart(a) == dayStart(b);

String timeLabel(DateTime t) => DateFormat('h:mm a').format(toDhaka(t));

/// "Tuesday, 22 December"
String longDayLabel(DateTime t) => DateFormat('EEEE, d MMMM').format(toDhaka(t));

/// "Today", "Yesterday" or "Mon, 21 Dec".
String dayGroupLabel(DateTime t, {DateTime? now}) {
  final today = dayStart(now ?? DateTime.now());
  final d = dayStart(t);
  if (d == today) return 'Today';
  if (d == today.subtract(const Duration(days: 1))) return 'Yesterday';
  return DateFormat('EEE, d MMM').format(toDhaka(t));
}

/// "7:03 PM" today, "Sunday" this week, "18 December" before that.
String updatedLabel(DateTime t, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final days = dayStart(n).difference(dayStart(t)).inDays;
  if (days <= 0) return timeLabel(t);
  if (days < 7) return DateFormat('EEEE').format(toDhaka(t));
  return DateFormat('d MMMM').format(toDhaka(t));
}
