import 'notification_item.dart';

/// One card in the Feed: a single notice, or a group of notices from the
/// same body with the same short heading (agreed grouping rule).
class FeedEntry {
  final List<NotificationItem> items; // newest first
  FeedEntry(this.items);

  bool get isGroup => items.length > 1;
  NotificationItem get newest => items.first;
}

/// Groups a newest-first list. Notices without a short heading (showing
/// their official title) are never grouped. A group sits where its newest
/// notice is, so a group with a new addition moves up.
List<FeedEntry> buildEntries(List<NotificationItem> list) {
  final entries = <FeedEntry>[];
  final byKey = <String, FeedEntry>{};
  for (final i in list) {
    final key = i.heading == null ? null : '${i.body}|${i.heading}';
    final existing = key == null ? null : byKey[key];
    if (existing != null) {
      existing.items.add(i);
    } else {
      final e = FeedEntry([i]);
      entries.add(e);
      if (key != null) byKey[key] = e;
    }
  }
  return entries;
}

/// Search matches the short heading, the official title and the body.
bool matchesSearch(NotificationItem i, String q) =>
    q.isEmpty ||
    (i.heading ?? '').toLowerCase().contains(q) ||
    i.title.toLowerCase().contains(q) ||
    i.body.toLowerCase().contains(q);
