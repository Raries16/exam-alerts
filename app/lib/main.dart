import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/app_state.dart';
import 'screens/feed_screen.dart';
import 'screens/saved_screen.dart';
import 'screens/settings_screen.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState()..load();
  runApp(AppStateScope(state: state, child: const ExamAlertsApp()));
}

class ExamAlertsApp extends StatelessWidget {
  const ExamAlertsApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Dark status-bar icons on the light background.
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
    return MaterialApp(
      title: 'Exam Alerts',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          surface: AppColors.background,
        ),
        scaffoldBackgroundColor: AppColors.background,
        textTheme: ThemeData.light().textTheme.apply(
          bodyColor: AppColors.text,
          displayColor: AppColors.text,
        ),
        iconTheme: const IconThemeData(color: AppColors.text),
      ),
      home: const HomeShell(),
    );
  }
}

/// The three tabs with the bottom bar.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// When the user switches back to the app, download the latest data.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) AppStateScope.of(context).refresh();
  }

  Widget _tabButton(int index, IconData icon, String label) {
    final active = _tab == index;
    final color = active ? AppColors.primary : AppColors.textSecondary;
    return InkWell(
      onTap: () => setState(() => _tab = index),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 96, minHeight: 56),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: color,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack keeps each tab's state (e.g. search text) when switching.
      body: IndexedStack(
        index: _tab,
        children: const [FeedScreen(), SavedScreen(), SettingsScreen()],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _tabButton(0, Icons.view_headline, 'Feed'),
                _tabButton(1, Icons.bookmark_border, 'Saved'),
                _tabButton(2, Icons.tune, 'Settings'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
