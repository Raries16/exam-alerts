import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/dates.dart';
import '../data/time_format.dart';
import '../data/saved_dates.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/notification_card.dart';
import 'calendar_screen.dart';
import 'detail_screen.dart';
import 'entry_form_screen.dart';

class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final saved = state.items.where((i) => state.isSaved(i.id)).toList();
    final upcoming = myUpcoming(state);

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
            child: saved.isEmpty && upcoming.isEmpty
                ? const Center(child: _EmptySaved())
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    children: [
                      if (upcoming.isNotEmpty) ...[
                        const SectionLabel('MY UPCOMING'),
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: cardDecoration(),
                          child: Column(
                            children: [
                              for (var k = 0; k < upcoming.length; k++)
                                _UpcomingRow(upcoming[k], first: k == 0),
                            ],
                          ),
                        ),
                        if (saved.isNotEmpty) const SectionLabel('ALL SAVED'),
                      ],
                      // Own entries but nothing saved: still show the message.
                      if (saved.isEmpty) const _EmptySaved(),
                      ...saved.map(NotificationCard.new),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _EmptySaved extends StatelessWidget {
  const _EmptySaved();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(32),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.bookmark_border, size: 40, color: AppColors.textSecondary),
        SizedBox(height: 12),
        Text(
          'No saved notifications yet',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        SizedBox(height: 4),
        Text(
          'Tap the bookmark on any notification to keep it here.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}

/// One line in "MY UPCOMING": a saved notification's last date, or the
/// user's own entry. Tapping opens the notice or the edit form.
class _UpcomingRow extends StatelessWidget {
  final SavedDate d;
  final bool first;
  const _UpcomingRow(this.d, {required this.first});

  @override
  Widget build(BuildContext context) {
    final e = d.entry;
    final color = d.isMine ? AppColors.mine : AppColors.deadline;
    final title = e?.name ?? d.item!.title;
    final sub = e == null
        ? 'Last date: ${formatDate(d.date)}'
        : [
            formatDate(d.date),
            if (e.type != null) e.type!,
            if (e.hasTime) formatTime(e.hour!, e.minute!),
          ].join(' · ');
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => e == null
              ? DetailScreen(item: d.item!)
              : EntryFormScreen(date: e.date, existing: e),
        ),
      ),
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
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(sub, style: TextStyle(fontSize: 13, color: color)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              timeLeft(d),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
