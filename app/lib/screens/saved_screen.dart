import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/dates.dart';
import '../data/notification_item.dart';
import '../data/saved_dates.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/notification_card.dart';
import 'calendar_screen.dart';
import 'detail_screen.dart';

class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final saved = state.items.where((i) => state.isSaved(i.id)).toList();
    final deadlines = upcomingDeadlines(state);

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: ScreenHeader(
              title: 'Saved',
              subtitle: 'Notifications you bookmarked',
              // Opens the calendar of saved dates.
              trailing: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
                ),
                child: IconButton(
                  tooltip: 'Calendar',
                  icon: const Icon(
                    Icons.calendar_month_outlined,
                    size: 22,
                    color: AppColors.text,
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CalendarScreen()),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: saved.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.bookmark_border,
                            size: 40,
                            color: AppColors.textSecondary,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'No saved notifications yet',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Tap the bookmark on any notification to keep it here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    children: [
                      if (deadlines.isNotEmpty) ...[
                        const SectionLabel('UPCOMING DEADLINES'),
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: cardDecoration(),
                          child: Column(
                            children: [
                              for (var k = 0; k < deadlines.length; k++)
                                _DeadlineRow(deadlines[k], first: k == 0),
                            ],
                          ),
                        ),
                        const SectionLabel('ALL SAVED'),
                      ],
                      ...saved.map(NotificationCard.new),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// One line in "Upcoming deadlines": title, last date and days left.
class _DeadlineRow extends StatelessWidget {
  final NotificationItem item;
  final bool first;
  const _DeadlineRow(this.item, {required this.first});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () =>
        Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => DetailScreen(item: item))),
    child: Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: first
            ? null
            : const Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Last date: ${formatDate(item.lastDate!)}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.deadline,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            daysLeft(item.lastDate!),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.deadline,
            ),
          ),
        ],
      ),
    ),
  );
}
