/// One exam notification, as stored in notifications.json.
class NotificationItem {
  final String id;
  final String category;
  final String title;
  final DateTime postedDate;
  final DateTime? lastDate; // optional
  final DateTime? applicationsOpen; // optional
  final String source;
  final String link; // official notification URL (required)
  final String? summary; // optional

  NotificationItem({
    required this.id,
    required this.category,
    required this.title,
    required this.postedDate,
    this.lastDate,
    this.applicationsOpen,
    required this.source,
    required this.link,
    this.summary,
  });

  static DateTime? _date(dynamic v) =>
      (v is String && v.isNotEmpty) ? DateTime.tryParse(v) : null;

  /// Returns null if a required field is missing, so one bad entry
  /// never breaks the whole feed.
  static NotificationItem? fromJson(Map<String, dynamic> j) {
    final posted = _date(j['posted_date']);
    for (final k in ['id', 'category', 'title', 'source', 'link']) {
      if (j[k] is! String || (j[k] as String).isEmpty) return null;
    }
    if (posted == null) return null;
    return NotificationItem(
      id: j['id'],
      category: j['category'],
      title: j['title'],
      postedDate: posted,
      lastDate: _date(j['last_date']),
      applicationsOpen: _date(j['applications_open']),
      source: j['source'],
      link: j['link'],
      summary: j['summary'],
    );
  }
}
