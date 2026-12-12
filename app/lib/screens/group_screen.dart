import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/dates.dart';
import '../data/notification_item.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'detail_screen.dart';

/// Lists every notice in a group with its official title and date.
/// Tap one to open its detail screen; each can be saved on its own.
class GroupScreen extends StatelessWidget {
  final List<NotificationItem> items; // newest first
  const GroupScreen({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final first = items.first;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                tooltip: 'Back',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                icon: const Icon(Icons.arrow_back_ios_new),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NoticeTags(body: first.body, section: first.section),
                  const SizedBox(height: 12),
                  Text(first.displayTitle,
                      style: const TextStyle(
                          fontSize: 24, fontWeight: FontWeight.w700, height: 1.3)),
                  const SizedBox(height: 8),
                  Text('${items.length} notices · Source: ${first.source}',
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textSecondary)),
                ],
              ),
            ),
            for (final i in items)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
                child: Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                      side: const BorderSide(color: AppColors.border),
                      borderRadius: BorderRadius.circular(16)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => DetailScreen(item: i))),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                      child: Row(children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(i.title, // official title
                                  style: const TextStyle(
                                      fontSize: 14, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 4),
                              Row(children: [
                                if (state.isNew(i)) ...[
                                  const NewBadge(),
                                  const SizedBox(width: 8),
                                ],
                                Text(postedLabel(i.postedDate, firstSeen: i.firstSeen),
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary)),
                              ]),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: state.isSaved(i.id)
                              ? 'Remove from saved'
                              : 'Save notification',
                          constraints:
                              const BoxConstraints(minWidth: 44, minHeight: 44),
                          icon: Icon(
                              state.isSaved(i.id)
                                  ? Icons.bookmark
                                  : Icons.bookmark_border,
                              color: state.isSaved(i.id)
                                  ? AppColors.primary
                                  : AppColors.textSecondary),
                          onPressed: () => state.toggleSaved(i),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
