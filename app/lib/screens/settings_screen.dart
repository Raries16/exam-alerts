import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final cats = state.allSources; // one switch per website (agreed)

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        children: [
          const ScreenHeader(
            title: 'Settings',
            subtitle: 'Choose what you see',
          ),
          const SizedBox(height: 20),
          const SectionLabel('WEBSITES'),
          // Material (not a plain box) so the switch rows show tap effects.
          Material(
            color: Colors.white,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              side: const BorderSide(color: AppColors.border),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                for (var i = 0; i < cats.length; i++)
                  Column(
                    children: [
                      if (i > 0)
                        const Divider(height: 1, color: AppColors.border),
                      SwitchListTile(
                        title: Text(
                          cats[i],
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        value: !state.hiddenSources.contains(cats[i]),
                        activeTrackColor: AppColors.primary,
                        onChanged: (v) => state.setSourceVisible(cats[i], v),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionLabel('ABOUT'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: cardDecoration(),
            child: Text(
              'Exam Alerts collects exam notifications from official websites '
              'in one place. It is not an official app and is not linked to '
              'any exam body.\n\n'
              'Details may change. Always verify on the official website '
              'before applying.'
              '${state.isSampleData ? '\n\nThis version shows sample data for testing only.' : ''}',
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: AppColors.summaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
