import 'app_state.dart';
import 'dates.dart';
import 'my_entry.dart';
import 'notification_item.dart';

/// One dot on the calendar: either a date of a saved notification
/// or one of the user's own entries.
class SavedDate {
  final DateTime date;
  final String label; // "Posted", "Applications open", "Last date"
  final bool isDeadline;
  final NotificationItem? item; // set for saved notifications
  final MyEntry? entry; // set for the user's own entries
  SavedDate(
    this.date,
    this.label, {
    this.item,
    this.entry,
    this.isDeadline = false,
  });

  bool get isMine => entry != null;
}

/// Dates of saved notifications (only official dates, nothing estimated)
/// plus the user's own entries.
List<SavedDate> savedDates(AppState state) {
  final out = <SavedDate>[];
  for (final i in state.items.where((i) => state.isSaved(i.id))) {
    final open = i.applicationsOpen;
    // Some sources (e.g. IBPS) give no separate posting date, so "posted"
    // equals the opening date: show it once, as "Applications open".
    if (open == null || !isSameDay(open, i.postedDate)) {
      out.add(SavedDate(i.postedDate, 'Posted', item: i));
    }
    if (open != null) out.add(SavedDate(open, 'Applications open', item: i));
    if (i.lastDate != null) {
      out.add(SavedDate(i.lastDate!, 'Last date', item: i, isDeadline: true));
    }
  }
  for (final e in state.myEntries) {
    out.add(SavedDate(e.date, e.type ?? 'My entry', entry: e));
  }
  return out;
}

/// Order for one day's list: own entries first (by time, no time last),
/// then saved notifications.
int byDayOrder(SavedDate a, SavedDate b) {
  if (a.isMine != b.isMine) return a.isMine ? -1 : 1;
  if (a.isMine) return a.entry!.sortMinutes.compareTo(b.entry!.sortMinutes);
  return 0;
}

/// "MY UPCOMING": saved notifications' last dates and own entries,
/// from today on, soonest first.
List<SavedDate> myUpcoming(AppState state) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final list =
      savedDates(state)
          .where((d) => (d.isDeadline || d.isMine) && !d.date.isBefore(today))
          .toList()
        ..sort((a, b) {
          final c = a.date.compareTo(b.date);
          return c != 0 ? c : byDayOrder(a, b);
        });
  return list;
}

/// Deadlines: "Closes today" / "Closes tomorrow" / "Closes in 9 days".
/// Own entries: "Today" / "Tomorrow" / "In 3 days".
String timeLeft(SavedDate d) {
  final now = DateTime.now();
  final n = DateTime(
    d.date.year,
    d.date.month,
    d.date.day,
  ).difference(DateTime(now.year, now.month, now.day)).inDays;
  final when = n == 0
      ? 'today'
      : n == 1
      ? 'tomorrow'
      : 'in $n days';
  if (d.isDeadline) return 'Closes $when';
  return when[0].toUpperCase() + when.substring(1);
}
