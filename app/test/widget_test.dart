import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:exam_alerts/data/app_state.dart';
import 'package:exam_alerts/data/notification_item.dart';
import 'package:exam_alerts/screens/saved_screen.dart';
import 'package:flutter/material.dart';
import 'package:exam_alerts/main.dart';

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
        category: 'IBPS',
        title: 'Test recruitment',
        postedDate: today,
        applicationsOpen: today,
        lastDate: today.add(const Duration(days: 5)),
        source: 'ibps.in',
        link: 'https://www.ibps.in/',
      ),
    ];
    state.toggleSaved('t1');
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
}
