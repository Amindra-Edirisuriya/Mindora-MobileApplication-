/// Small date/time formatting helpers (no extra packages needed).
library;

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// A due date with no time chosen is stored as 23:59 that day.
DateTime endOfDay(DateTime d) => DateTime(d.year, d.month, d.day, 23, 59);

bool hasTime(DateTime d) => !(d.hour == 23 && d.minute == 59);

/// 5:00 PM
String formatTime(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour < 12 ? 'AM' : 'PM'}';
}

/// Mon, 5 Oct
String formatDayMonth(DateTime d) => '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';

/// 5 Oct
String formatShortDate(DateTime d) => '${d.day} ${_months[d.month - 1]}';

String weekdayShort(DateTime d) => _weekdays[d.weekday - 1];

/// "Today 5:00 PM", "Tomorrow", "Wed", "12 Oct", "Overdue · 3 Oct"
String formatDue(DateTime due, {DateTime? now}) {
  final today = dateOnly(now ?? DateTime.now());
  final day = dateOnly(due);
  final diff = day.difference(today).inDays;
  final time = hasTime(due) ? ' ${formatTime(due)}' : '';

  if (diff < 0) return 'Overdue · ${formatShortDate(due)}';
  if (diff == 0) return 'Today$time';
  if (diff == 1) return 'Tomorrow$time';
  if (diff < 7) return '${weekdayShort(due)}$time';
  return formatShortDate(due);
}

/// 85 min, 1h 25m, 6h 20m
String formatMinutes(int totalMinutes) {
  if (totalMinutes < 60) return '$totalMinutes min';
  final h = totalMinutes ~/ 60;
  final m = totalMinutes % 60;
  return m == 0 ? '${h}h' : '${h}h ${m}m';
}
