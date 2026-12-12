import 'app_state.dart';
import 'dates.dart';
import 'notification_item.dart';

/// One date of a saved notification, shown as a dot on the calendar.
class SavedDate {
  final DateTime date;
  final String label; // "Posted", "Applications open", "Last date"
  final bool isDeadline;
  final NotificationItem item;
  SavedDate(this.date, this.label, this.item, {this.isDeadline = false});
}

/// All known dates of the user's saved notifications. Only dates that
/// came from the official source are used; nothing is estimated.
List<SavedDate> savedDates(AppState state) {
  final out = <SavedDate>[];
  for (final i in state.items.where((i) => state.isSaved(i.id))) {
    final open = i.applicationsOpen;
    // Some sources (e.g. IBPS) give no separate posting date, so "posted"
    // equals the opening date: show it once, as "Applications open".
    if (open == null || !isSameDay(open, i.postedDate)) {
      out.add(SavedDate(i.postedDate, 'Posted', i));
    }
    if (open != null) out.add(SavedDate(open, 'Applications open', i));
    if (i.lastDate != null) {
      out.add(SavedDate(i.lastDate!, 'Last date', i, isDeadline: true));
    }
  }
  out.sort((a, b) => a.date.compareTo(b.date));
  return out;
}

/// Saved items whose last date is today or later, soonest first.
List<NotificationItem> upcomingDeadlines(AppState state) {
  final today = DateTime.now();
  final start = DateTime(today.year, today.month, today.day);
  return state.items
      .where(
        (i) =>
            state.isSaved(i.id) &&
            i.lastDate != null &&
            !i.lastDate!.isBefore(start),
      )
      .toList()
    ..sort((a, b) => a.lastDate!.compareTo(b.lastDate!));
}

/// "Today", "Tomorrow" or "9 days left".
String daysLeft(DateTime d) {
  final now = DateTime.now();
  final n = DateTime(
    d.year,
    d.month,
    d.day,
  ).difference(DateTime(now.year, now.month, now.day)).inDays;
  if (n == 0) return 'Closes today';
  if (n == 1) return 'Closes tomorrow';
  return '$n days left';
}
