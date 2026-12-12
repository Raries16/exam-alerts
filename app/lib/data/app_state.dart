import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'my_entry.dart';
import 'notification_item.dart';

/// Holds the notifications plus what the user did on this device
/// (saved, opened, hidden categories). Saved to phone storage.
/// Data file updated daily by the GitHub job (see .github/workflows).
const dataUrl =
    'https://raw.githubusercontent.com/Raries16/exam-alerts/main/data/notifications.json';

class AppState extends ChangeNotifier {
  List<NotificationItem> items = []; // newest first
  bool isSampleData = false;
  bool loading = true;
  String? error;

  Set<String> savedIds = {};
  Set<String> openedIds = {};
  Set<String> hiddenCategories = {};
  List<MyEntry> myEntries = []; // user's own calendar entries
  late SharedPreferences _prefs;

  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      savedIds = (_prefs.getStringList('saved') ?? []).toSet();
      openedIds = (_prefs.getStringList('opened') ?? []).toSet();
      hiddenCategories = (_prefs.getStringList('hidden') ?? []).toSet();
      try {
        myEntries = (jsonDecode(_prefs.getString('my_entries') ?? '[]') as List)
            .map((e) => MyEntry.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        myEntries = []; // a broken entry list must not block notifications
      }

      // 1. Show the last downloaded copy (works offline), or the copy
      //    bundled inside the app on first launch.
      final cached = _prefs.getString('data_cache');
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
      await _prefs.setString('data_cache', body);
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
  }

  /// Categories in the order they first appear in the (newest-first) data.
  List<String> get allCategories {
    final seen = <String>[];
    for (final i in items) {
      if (!seen.contains(i.category)) seen.add(i.category);
    }
    return seen;
  }

  List<String> get visibleCategories =>
      allCategories.where((c) => !hiddenCategories.contains(c)).toList();

  bool isSaved(String id) => savedIds.contains(id);
  bool isOpened(String id) => openedIds.contains(id);

  void toggleSaved(String id) {
    savedIds.contains(id) ? savedIds.remove(id) : savedIds.add(id);
    _prefs.setStringList('saved', savedIds.toList());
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

  void setCategoryVisible(String c, bool visible) {
    visible ? hiddenCategories.remove(c) : hiddenCategories.add(c);
    _prefs.setStringList('hidden', hiddenCategories.toList());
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
