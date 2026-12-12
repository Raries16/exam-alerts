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

/// Card/detail date text. Notices the site gave no date for are labelled
/// "First seen ..." so it's never shown as an official posting date.
String postedLabel(DateTime d, {bool firstSeen = false}) {
  final r = relativeDate(d);
  if (!firstSeen) return r;
  return 'First seen ${r == 'Today' || r == 'Yesterday' ? r.toLowerCase() : r}';
}
