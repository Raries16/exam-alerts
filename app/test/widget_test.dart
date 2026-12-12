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
    expect(find.text('UPCOMING DEADLINES'), findsOneWidget);
    expect(find.text('5 days left'), findsOneWidget);

    await tester.tap(find.byTooltip('Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('Calendar'), findsOneWidget);
    // Today is selected by default; posted == open date, so shown once.
    expect(find.text('Applications open'), findsOneWidget);
    expect(find.text('Posted'), findsNothing);
  });
}
