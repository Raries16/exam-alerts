/// One exam notification, as stored in notifications_v2.json.
class NotificationItem {
  final String id;
  final String body; // who issued it, e.g. "UPPSC" (IBPS: hiring organisation)
  final String section; // Latest Job / Admit Card / Answer Key / Result / Other
  final String title; // official title, exactly as on the website
  final String? heading; // short heading built by rules; null = use title
  final DateTime postedDate;
  final bool firstSeen; // true: site gave no date, postedDate = first seen
  final DateTime? lastDate; // optional
  final DateTime? applicationsOpen; // optional
  final String source; // website, e.g. "uppsc.up.nic.in"
  final String link; // official notification URL (required)
  final String? summary; // optional

  NotificationItem({
    required this.id,
    this.body = '',
    this.section = 'Other',
    required this.title,
    this.heading,
    required this.postedDate,
    this.firstSeen = false,
    this.lastDate,
    this.applicationsOpen,
    required this.source,
    required this.link,
    this.summary,
  });

  /// What lists show: the short heading, or the official title (fallback).
  String get displayTitle => heading ?? title;

  static DateTime? _date(dynamic v) =>
      (v is String && v.isNotEmpty) ? DateTime.tryParse(v) : null;

  static String _iso(DateTime d) => d.toIso8601String().substring(0, 10);

  /// Returns null if a required field is missing, so one bad entry
  /// never breaks the whole feed.
  static NotificationItem? fromJson(Map<String, dynamic> j) {
    final posted = _date(j['posted_date']);
    for (final k in ['id', 'title', 'source', 'link']) {
      if (j[k] is! String || (j[k] as String).isEmpty) return null;
    }
    if (posted == null) return null;
    return NotificationItem(
      id: j['id'],
      body: (j['body'] ?? j['category'] ?? '') as String,
      section: (j['section'] ?? 'Other') as String,
      title: j['title'],
      heading: j['heading'] as String?,
      postedDate: posted,
      firstSeen: j['first_seen'] == true,
      lastDate: _date(j['last_date']),
      applicationsOpen: _date(j['applications_open']),
      source: j['source'],
      link: j['link'],
      summary: j['summary'] as String?,
    );
  }

  /// Used to keep a copy of saved notices on the phone.
  Map<String, dynamic> toJson() => {
        'id': id,
        'body': body,
        'section': section,
        'title': title,
        'heading': heading,
        'posted_date': _iso(postedDate),
        'first_seen': firstSeen,
        if (lastDate != null) 'last_date': _iso(lastDate!),
        if (applicationsOpen != null) 'applications_open': _iso(applicationsOpen!),
        'source': source,
        'link': link,
        'summary': summary,
      };
}
