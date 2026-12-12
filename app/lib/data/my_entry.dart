/// An exam or date the user typed in themselves (stored only on the phone).
class MyEntry {
  final String id;
  final DateTime date;
  final String name; // required
  final String? type; // "Exam", "Admit card", "Result", "Other" or null
  final int? hour; // time is optional; 24h values, shown as 12h
  final int? minute;
  final String? centre;
  final String? notes;

  MyEntry({
    required this.id,
    required this.date,
    required this.name,
    this.type,
    this.hour,
    this.minute,
    this.centre,
    this.notes,
  });

  bool get hasTime => hour != null && minute != null;

  /// Minutes since midnight, for sorting; entries without a time go last.
  int get sortMinutes => hasTime ? hour! * 60 + minute! : 24 * 60;

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date.toIso8601String().substring(0, 10),
    'name': name,
    'type': type,
    'hour': hour,
    'minute': minute,
    'centre': centre,
    'notes': notes,
  };

  static MyEntry fromJson(Map<String, dynamic> j) => MyEntry(
    id: j['id'],
    date: DateTime.parse(j['date']),
    name: j['name'],
    type: j['type'],
    hour: j['hour'],
    minute: j['minute'],
    centre: j['centre'],
    notes: j['notes'],
  );
}
