import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/dates.dart';
import '../data/feed_entries.dart';
import '../data/notification_item.dart';
import '../screens/detail_screen.dart';
import '../screens/group_screen.dart';
import '../theme.dart';
import 'common.dart';

/// White rounded tappable card shell used by single and group cards.
class _CardShell extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;
  const _CardShell({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Ink(
              decoration: cardDecoration(),
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
              child: child,
            ),
          ),
        ),
      );
}

/// Tags on the left, "New" badge or date on the right.
Widget _topRow(String body, String section, Widget right) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: NoticeTags(body: body, section: section)),
          const SizedBox(width: 8),
          right,
        ],
      ),
    );

Widget _dateText(String s) => Text(s,
    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary));

Widget _title(String s) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Text(s,
          style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.w600, height: 1.35)),
    );

/// One notification in the Feed or Saved list. Tap opens the detail screen.
class NotificationCard extends StatelessWidget {
  final NotificationItem item;
  const NotificationCard(this.item, {super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final saved = state.isSaved(item.id);
    return _CardShell(
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => DetailScreen(item: item))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _topRow(
            item.body,
            item.section,
            state.isNew(item)
                ? const NewBadge()
                : _dateText(postedLabel(item.postedDate, firstSeen: item.firstSeen)),
          ),
          const SizedBox(height: 10),
          _title(item.displayTitle),
          Row(
            children: [
              if (item.lastDate != null) ...[
                const Icon(Icons.calendar_today_outlined,
                    size: 16, color: AppColors.deadline),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('Last date: ${formatDate(item.lastDate!)}',
                      style: const TextStyle(
                          color: AppColors.deadline,
                          fontSize: 13,
                          fontWeight: FontWeight.w500)),
                ),
              ],
              if (item.lastDate == null) const Spacer(),
              IconButton(
                tooltip: saved ? 'Remove from saved' : 'Save notification',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border,
                    color: saved ? AppColors.primary : AppColors.textSecondary),
                onPressed: () => state.toggleSaved(item),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A group of notices with the same heading (e.g. 22 subject-wise results).
/// No bookmark: users save single notices inside (agreed).
class GroupCard extends StatelessWidget {
  final FeedEntry entry;
  const GroupCard(this.entry, {super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final n = entry.newest;
    return _CardShell(
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => GroupScreen(items: entry.items))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _topRow(
            n.body,
            n.section,
            entry.items.any(state.isNew)
                ? const NewBadge()
                : _dateText(postedLabel(n.postedDate, firstSeen: n.firstSeen)),
          ),
          const SizedBox(height: 10),
          _title(n.displayTitle),
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 6, 8, 8),
            child: Row(children: [
              const Icon(Icons.layers_outlined,
                  size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Text('${entry.items.length} notices',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary)),
              const Spacer(),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ]),
          ),
        ],
      ),
    );
  }
}
