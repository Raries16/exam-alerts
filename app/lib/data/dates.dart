import 'package:intl/intl.dart';

/// "4 Jan 2027"
String formatDate(DateTime d) => DateFormat('d MMM y').format(d);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// "Today", "Yesterday" or "2 Dec 2026" — used on cards once opened.
String relativeDate(DateTime d) {
  final now = DateTime.now();
  if (isSameDay(d, now)) return 'Today';
  if (isSameDay(d, now.subtract(const Duration(days: 1)))) return 'Yesterday';
  return formatDate(d);
}
