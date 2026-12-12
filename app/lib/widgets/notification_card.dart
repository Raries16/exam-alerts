import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/dates.dart';
import '../data/notification_item.dart';
import '../screens/detail_screen.dart';
import '../theme.dart';
import 'common.dart';

/// One notification in the Feed or Saved list. Tap opens the detail screen.
class NotificationCard extends StatelessWidget {
  final NotificationItem item;
  const NotificationCard(this.item, {super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final saved = state.isSaved(item.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => DetailScreen(item: item))),
          child: Ink(
            decoration: cardDecoration(),
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CategoryChip(item.category),
                      // "New" until opened, then the posted date.
                      state.isOpened(item.id)
                          ? Text(
                              relativeDate(item.postedDate),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            )
                          : Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'New',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ),
                Row(
                  children: [
                    if (item.lastDate != null) ...[
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 16,
                        color: AppColors.deadline,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Last date: ${formatDate(item.lastDate!)}',
                          style: const TextStyle(
                            color: AppColors.deadline,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                    if (item.lastDate == null) const Spacer(),
                    IconButton(
                      tooltip: saved
                          ? 'Remove from saved'
                          : 'Save notification',
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      icon: Icon(
                        saved ? Icons.bookmark : Icons.bookmark_border,
                        color: saved
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                      onPressed: () => state.toggleSaved(item.id),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
