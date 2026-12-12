import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/dates.dart';
import '../data/feed_entries.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/notification_card.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final _search = TextEditingController();
  String? _selected; // null = "All"

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: Material(
      color: selected ? AppColors.text : Colors.white,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? AppColors.text : AppColors.border),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: selected ? Colors.white : AppColors.text,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    const cats = sections; // fixed chip order (agreed)
    final selected = _selected;
    final q = _search.text.trim().toLowerCase();

    // Filter: websites on in Settings, selected section chip, then search
    // (short heading + official title + body). Then group same headings.
    final shown = state.items.where((i) {
      if (state.hiddenSources.contains(i.source)) return false;
      if (selected != null && i.section != selected) return false;
      return true;
    }).toList();
    // A group shows if any notice inside matches the search (agreed), so
    // group first, then keep the groups with a match.
    final entries = buildEntries(shown)
        .where((e) => e.items.any((i) => matchesSearch(i, q)))
        .toList();
    final allOff = state.items.isNotEmpty &&
        state.items.every((i) => state.hiddenSources.contains(i.source));

    // Today / This week (last 7 days) / Earlier, by each card's newest notice.
    final now = DateTime.now();
    final weekAgo = DateTime(now.year, now.month, now.day - 6);
    bool isToday(FeedEntry e) => isSameDay(e.newest.postedDate, now);
    bool inWeek(FeedEntry e) =>
        !isToday(e) && !e.newest.postedDate.isBefore(weekAgo);
    final today = entries.where(isToday).toList();
    final week = entries.where(inWeek).toList();
    final earlier = entries.where((e) => !isToday(e) && !inWeek(e)).toList();
    Widget card(FeedEntry e) =>
        e.isGroup ? GroupCard(e) : NotificationCard(e.newest);

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(
              children: [
                ScreenHeader(
                  title: 'Exam Alerts',
                  subtitle: 'All notifications, one place',
                  trailing: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: IconButton(
                      tooltip: 'Notification settings',
                      icon: const Icon(
                        Icons.notifications_none,
                        size: 22,
                        color: AppColors.text,
                      ),
                      // Push alerts arrive in Phase 3.
                      onPressed: () => ScaffoldMessenger.of(context)
                          .showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Alerts will be added in a later version.',
                              ),
                            ),
                          ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 44,
                  child: TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Search exams, bodies or notices',
                      hintStyle: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                      ),
                      suffixIcon: q.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close, size: 20),
                              onPressed: () => setState(() => _search.clear()),
                            ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.primary),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _chip(
                  'All',
                  selected == null,
                  () => setState(() => _selected = null),
                ),
                for (final c in cats)
                  _chip(c, selected == c, () => setState(() => _selected = c)),
              ],
            ),
          ),
          Expanded(
            child: state.loading
                ? const Center(child: CircularProgressIndicator())
                // Pull down to download the latest notifications.
                : RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async {
                      final ok = await state.refresh();
                      if (!ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Could not refresh. Showing the last loaded data.',
                            ),
                          ),
                        );
                      }
                    },
                    child: ListView(
                      // Always scrollable, so pull-down works even when empty.
                      physics: const AlwaysScrollableScrollPhysics(),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                      children: [
                        if (state.error != null || entries.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(32),
                            child: Text(
                              state.error ??
                                  (allOff
                                      ? 'All websites are turned off in Settings.'
                                      : 'No notifications match your search.'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        if (today.isNotEmpty) ...[
                          const SectionLabel('TODAY'),
                          ...today.map(card),
                        ],
                        if (week.isNotEmpty) ...[
                          const SectionLabel('THIS WEEK'),
                          ...week.map(card),
                        ],
                        if (earlier.isNotEmpty) ...[
                          const SectionLabel('EARLIER'),
                          ...earlier.map(card),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
