import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:exam_alerts/data/app_state.dart';
import 'package:exam_alerts/main.dart';

void main() {
  testWidgets('Feed loads real data without sample label', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await tester.runAsync(state.load);
    await tester.pumpWidget(
        AppStateScope(state: state, child: const ExamAlertsApp()));
    await tester.pumpAndSettle();
    expect(find.text('Exam Alerts'), findsOneWidget);
    expect(find.text('Sample data'), findsNothing);
    expect(state.items, isNotEmpty);
  });
}
