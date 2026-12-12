import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'my_entry.dart';
import 'notification_item.dart';

/// Data file updated hourly by the GitHub job (see .github/workflows).
/// (Older app versions read notifications.json, which still updates.)
const dataUrl =
    'https://raw.githubusercontent.com/Raries16/exam-alerts/main/data/notifications_v2.json';

/// Sections in the Feed chip order (agreed).
const sections = ['Latest Job', 'Admit Card', 'Answer Key', 'Result', 'Other'];

/// Short names for the websites in Settings.
const sourceNames = {
  'ssc.gov.in': 'SSC',
  'ibps.in': 'IBPS',
  'nta.gov.in': 'NTA',
  'uppsc.up.nic.in': 'UPPSC',
  'upsssc.gov.in': 'UPSSSC',
  'upessc.up.gov.in': 'UPESSC',
  'rpsc.rajasthan.gov.in': 'RPSC',
  'rssb.rajasthan.gov.in': 'RSSB',
  'bpsc.bihar.gov.in': 'BPSC',
};

/// Holds the notifications plus what the user did on this device
/// (saved, opened, hidden websites, own entries). Saved to phone storage.

class AppState extends ChangeNotifier {
  List<NotificationItem> items = []; // newest first
  bool isSampleData = false;
  bool loading = true;
  String? error;

  Set<String> savedIds = {};
  Set<String> openedIds = {};
  Set<String> hiddenSources = {}; // websites switched off in Settings
  // Copies of saved notices, so they stay even after leaving the data file.
  Map<String, NotificationItem> _savedCopies = {};
  List<MyEntry> myEntries = []; // user's own calendar entries
  late SharedPreferences _prefs;

  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      savedIds = (_prefs.getStringList('saved') ?? []).toSet();
      openedIds = (_prefs.getStringList('opened') ?? []).toSet();
      // New key: older "hidden categories" choices reset (agreed).
      hiddenSources = (_prefs.getStringList('hidden_sources') ?? []).toSet();
      try {
        final m = jsonDecode(_prefs.getString('saved_items') ?? '{}') as Map;
        _savedCopies = {
          for (final e in m.entries)
            if (NotificationItem.fromJson(e.value as Map<String, dynamic>)
                case final i?)
              e.key as String: i,
        };
      } catch (_) {
        _savedCopies = {};
      }
      try {
        myEntries = (jsonDecode(_prefs.getString('my_entries') ?? '[]') as List)
            .map((e) => MyEntry.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        myEntries = []; // a broken entry list must not block notifications
      }

      // 1. Show the last downloaded copy (works offline), or the copy
      //    bundled inside the app on first launch.
      final cached = _prefs.getString('data_cache_v2');
      _apply(
        cached ?? await rootBundle.loadString('assets/notifications.json'),
      );
    } catch (e) {
      error = 'Could not load notifications.';
    }
    loading = false;
    notifyListeners();
    await refresh();
  }

  /// 2. Download the latest file. If it fails (offline), keep what we have.
  /// Returns true if fresh data was downloaded.
  Future<bool> refresh() async {
    try {
      final res = await http
          .get(Uri.parse(dataUrl))
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return false;
      final body = utf8.decode(res.bodyBytes);
      _apply(body); // throws if the file is broken, so the cache isn't replaced
      await _prefs.setString('data_cache_v2', body);
      error = null;
      notifyListeners();
      return true;
    } catch (_) {
      // Offline or server problem: keep showing the last loaded data.
      return false;
    }
  }

  void _apply(String raw) {
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final list =
        (json['notifications'] as List)
            .whereType<Map<String, dynamic>>()
            .map(NotificationItem.fromJson)
            .whereType<NotificationItem>()
            .toList()
          ..sort((a, b) => b.postedDate.compareTo(a.postedDate));
    isSampleData = json['is_sample'] == true;
    items = list;
    // Keep saved copies up to date with the latest official data.
    var changed = false;
    for (final i in list) {
      if (savedIds.contains(i.id)) {
        _savedCopies[i.id] = i;
        changed = true;
      }
    }
    if (changed) _storeCopies();
  }

  void _storeCopies() => _prefs.setString('saved_items',
      jsonEncode(_savedCopies.map((k, v) => MapEntry(k, v.toJson()))));

  /// Saved notices, newest first: current data if present, else the copy.
  List<NotificationItem> get savedItems {
    final byId = {for (final i in items) i.id: i};
    return [
      for (final id in savedIds)
        if (byId[id] ?? _savedCopies[id] case final i?) i,
    ]..sort((a, b) => b.postedDate.compareTo(a.postedDate));
  }

  /// "New" = not opened yet and posted in the last 7 days (agreed).
  bool isNew(NotificationItem i) {
    final now = DateTime.now();
    final weekAgo = DateTime(now.year, now.month, now.day - 6);
    return !isOpened(i.id) && !i.postedDate.isBefore(weekAgo);
  }

  /// Websites present in the data, in a fixed order, for Settings.
  List<String> get allSources {
    final present = items.map((i) => i.source).toSet();
    return [
      ...sourceNames.keys.where(present.contains),
      ...present.where((s) => !sourceNames.containsKey(s)),
    ];
  }

  bool isSaved(String id) => savedIds.contains(id);
  bool isOpened(String id) => openedIds.contains(id);

  void toggleSaved(NotificationItem item) {
    if (savedIds.remove(item.id)) {
      _savedCopies.remove(item.id);
    } else {
      savedIds.add(item.id);
      _savedCopies[item.id] = item;
    }
    _prefs.setStringList('saved', savedIds.toList());
    _storeCopies();
    notifyListeners();
  }

  void markOpened(String id) {
    if (openedIds.add(id)) {
      _prefs.setStringList('opened', openedIds.toList());
      notifyListeners();
    }
  }

  /// Add a new entry, or replace the one with the same id (edit).
  void saveEntry(MyEntry e) {
    myEntries.removeWhere((x) => x.id == e.id);
    myEntries.add(e);
    _saveEntries();
  }

  void deleteEntry(String id) {
    myEntries.removeWhere((x) => x.id == id);
    _saveEntries();
  }

  void _saveEntries() {
    _prefs.setString(
      'my_entries',
      jsonEncode(myEntries.map((e) => e.toJson()).toList()),
    );
    notifyListeners();
  }

  void setSourceVisible(String source, bool visible) {
    visible ? hiddenSources.remove(source) : hiddenSources.add(source);
    _prefs.setStringList('hidden_sources', hiddenSources.toList());
    notifyListeners();
  }
}

/// Lets any screen read the AppState and rebuild when it changes.
class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState state,
    required super.child,
  }) : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppStateScope>()!.notifier!;
}
