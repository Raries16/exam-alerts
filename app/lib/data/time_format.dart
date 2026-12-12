import 'package:intl/intl.dart';

/// 12-hour time, e.g. "10:00 AM".
String formatTime(int hour, int minute) =>
    DateFormat('h:mm a').format(DateTime(2000, 1, 1, hour, minute));
