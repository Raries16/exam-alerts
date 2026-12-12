import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:exam_alerts/data/app_state.dart';
import 'package:exam_alerts/data/notification_item.dart';
import 'package:exam_alerts/screens/saved_screen.dart';
import 'package:flutter/material.dart';
import 'package:exam_alerts/main.dart';
import 'package:exam_alerts/data/feed_entries.dart';
import 'package:exam_alerts/screens/feed_screen.dart';

void main() {
  testWidgets('Feed loads real data without sample label', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await tester.runAsync(state.load);
    await tester.pumpWidget(
      AppStateScope(state: state, child: const ExamAlertsApp()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Exam Alerts'), findsOneWidget);
    expect(find.text('Sample data'), findsNothing);
    expect(state.items, isNotEmpty);
  });

  testWidgets('Saved item shows in deadlines and on calendar', (tester) async {
    // Phone-sized screen (about 415 x 923 points).
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await tester.runAsync(state.load);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    state.items = [
      NotificationItem(
        id: 't1',
        body: 'RCF',
        section: 'Latest Job',
        title: 'Test recruitment',
        postedDate: today,
        applicationsOpen: today,
        lastDate: today.add(const Duration(days: 5)),
        source: 'ibps.in',
        link: 'https://www.ibps.in/',
      ),
    ];
    state.toggleSaved(state.items.first);
    await tester.pumpWidget(
      AppStateScope(
        state: state,
        child: const MaterialApp(home: Scaffold(body: SavedScreen())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('MY UPCOMING'), findsOneWidget);
    expect(find.text('Closes in 5 days'), findsOneWidget);

    await tester.tap(find.byTooltip('Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('Calendar'), findsOneWidget);
    // Today is selected by default; posted == open date, so shown once.
    expect(find.text('Applications open'), findsOneWidget);
    expect(find.text('Posted'), findsNothing);
  });

  testWidgets('Add, edit and delete own calendar entry', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await tester.runAsync(state.load);
    state.items = []; // nothing saved: MY UPCOMING must still appear
    await tester.pumpWidget(
      AppStateScope(
        state: state,
        child: const MaterialApp(home: Scaffold(body: SavedScreen())),
      ),
    );
    await tester.pumpAndSettle();

    // Add: open calendar, tap "Add exam", Save disabled until name typed.
    await tester.tap(find.byTooltip('Calendar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add exam'));
    await tester.pumpAndSettle();
    FilledButton save() =>
        tester.widget<FilledButton>(find.byType(FilledButton));
    expect(save().onPressed, isNull);
    await tester.enterText(find.byType(TextField).first, 'My SSC exam');
    await tester.tap(find.text('Admit card'));
    await tester.pump();
    expect(save().onPressed, isNotNull);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(state.myEntries.single.name, 'My SSC exam');
    expect(state.myEntries.single.type, 'Admit card');
    expect(find.text('My SSC exam'), findsOneWidget); // in today's list

    // Edit: tap it, change name, save.
    await tester.tap(find.text('My SSC exam'));
    await tester.pumpAndSettle();
    expect(find.text('Edit exam'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'SSC CGL');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(state.myEntries.single.name, 'SSC CGL');

    // Back on Saved tab: MY UPCOMING shows it even with nothing saved.
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('MY UPCOMING'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('No saved notifications yet'), findsOneWidget);

    // Delete: asks first, then removes.
    await tester.tap(find.text('SSC CGL'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this entry?'), findsOneWidget);
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(state.myEntries, isEmpty);
  });

  NotificationItem n(String id, String heading, int daysAgo,
          {String section = 'Result', String body = 'RPSC'}) =>
      NotificationItem(
        id: id,
        body: body,
        section: section,
        title: 'Official $id',
        heading: heading,
        postedDate: DateTime.now().subtract(Duration(days: daysAgo)),
        source: 'rpsc.rajasthan.gov.in',
        link: 'https://rpsc.rajasthan.gov.in/$id.pdf',
      );

  test('Groups same body + heading; never groups official titles', () {
    final list = [
      n('a', 'RPSC School Lecturer Result 2025', 0),
      n('b', 'RPSC Other Result 2025', 1),
      n('c', 'RPSC School Lecturer Result 2025', 2),
      NotificationItem(id: 'd', title: 'Hindi', postedDate: DateTime(2026),
          source: 's', link: 'l'),
      NotificationItem(id: 'e', title: 'Hindi', postedDate: DateTime(2026),
          source: 's', link: 'l'),
    ];
    final e = buildEntries(list);
    expect(e.length, 4);
    expect(e.first.items.map((i) => i.id), ['a', 'c']);
    expect(matchesSearch(list[0], 'official a'), isTrue); // official title
    expect(matchesSearch(list[0], 'rpsc'), isTrue); // body
    expect(matchesSearch(list[0], 'zzz'), isFalse);
  });

  testWidgets('Feed: section chips, groups, This week, group screen',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await tester.runAsync(state.load);
    state.items = [
      n('a', 'RPSC School Lecturer Result 2025', 0),
      n('c', 'RPSC School Lecturer Result 2025', 3),
      n('j', 'RPSC Clerk Recruitment 2026', 3, section: 'Latest Job'),
    ];
    await tester.pumpWidget(AppStateScope(
        state: state,
        child: const MaterialApp(home: Scaffold(body: FeedScreen()))));
    await tester.pumpAndSettle();
    expect(find.text('2 notices'), findsOneWidget);
    expect(find.text('TODAY'), findsOneWidget);
    expect(find.text('THIS WEEK'), findsOneWidget);

    // Latest Job chip shows only the job.
    await tester.tap(find.text('Latest Job').first);
    await tester.pumpAndSettle();
    expect(find.text('RPSC Clerk Recruitment 2026'), findsOneWidget);
    expect(find.text('2 notices'), findsNothing);

    // Back to All, open the group: both official titles listed.
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2 notices'));
    await tester.pumpAndSettle();
    expect(find.text('Official a'), findsOneWidget);
    expect(find.text('Official c'), findsOneWidget);
  });

  testWidgets('Saved notice stays after it leaves the data file',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await tester.runAsync(state.load);
    final item = n('old', 'RPSC Old Result 2025', 200);
    state.items = [item];
    state.toggleSaved(item);
    // Reload as a fresh app start where the data no longer has it.
    final again = AppState();
    await tester.runAsync(again.load);
    again.items = [];
    expect(again.savedItems.map((i) => i.id), ['old']);
    expect(again.savedItems.single.heading, 'RPSC Old Result 2025');
  });
}
