import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/app_state.dart';
import '../data/dates.dart';
import '../data/saved_dates.dart';
import '../data/time_format.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'detail_screen.dart';
import 'entry_form_screen.dart';

/// Month calendar with dots on the dates of saved notifications.
/// Blue dot = posted / applications open. Orange dot = last date.
/// Green dot = the user's own entry.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _month; // first day of the month on screen
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _selected = DateTime(now.year, now.month, now.day);
  }

  void _changeMonth(int delta) =>
      setState(() => _month = DateTime(_month.year, _month.month + delta));

  @override
  Widget build(BuildContext context) {
    final events = savedDates(AppStateScope.of(context));
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final leadingBlanks = _month.weekday - 1; // week starts on Monday
    final dayEvents = events
        .where((e) => isSameDay(e.date, _selected))
        .toList();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          children: [
            // Top bar: back button + title.
            Row(
              children: [
                IconButton(
                  tooltip: 'Back',
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  icon: const Icon(Icons.arrow_back_ios_new),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const SizedBox(width: 4),
                const Text(
                  'Calendar',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(8, 4, 8, 16),
              child: Text(
                'Dates of the notifications you saved',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
              decoration: cardDecoration(),
              child: Column(
                children: [
                  // Month name with previous / next arrows.
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Previous month',
                        icon: const Icon(Icons.chevron_left),
                        onPressed: () => _changeMonth(-1),
                      ),
                      Expanded(
                        child: Text(
                          DateFormat('MMMM y').format(_month),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Next month',
                        icon: const Icon(Icons.chevron_right),
                        onPressed: () => _changeMonth(1),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      for (final d in [
                        'Mon',
                        'Tue',
                        'Wed',
                        'Thu',
                        'Fri',
                        'Sat',
                        'Sun',
                      ])
                        Expanded(
                          child: Center(
                            child: Text(
                              d,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  GridView.count(
                    crossAxisCount: 7,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      for (var i = 0; i < leadingBlanks; i++) const SizedBox(),
                      for (var day = 1; day <= daysInMonth; day++)
                        _dayCell(
                          DateTime(_month.year, _month.month, day),
                          events,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Colour key; wraps to two lines on narrow screens.
                  const Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 16,
                    runSpacing: 4,
                    children: [
                      _KeyItem(AppColors.primary, 'Posted / applications open'),
                      _KeyItem(AppColors.deadline, 'Last date'),
                      _KeyItem(AppColors.mine, 'My entries'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: SectionLabel(formatDate(_selected).toUpperCase()),
            ),
            if (dayEvents.isEmpty)
              _note('Nothing on this day.')
            else
              for (final e in dayEvents) _eventRow(e),
            // Add your own exam on the selected date.
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => EntryFormScreen(date: _selected),
                    ),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text(
                    'Add exam',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// One day in the grid: number, highlight if selected/today, dots below.
  Widget _dayCell(DateTime date, List<SavedDate> events) {
    final onDay = events.where((e) => isSameDay(e.date, date));
    final hasStart = onDay.any((e) => !e.isDeadline && !e.isMine);
    final hasDeadline = onDay.any((e) => e.isDeadline);
    final hasMine = onDay.any((e) => e.isMine);
    final selected = isSameDay(date, _selected);
    final today = isSameDay(date, DateTime.now());

    return InkWell(
      customBorder: const CircleBorder(),
      onTap: () => setState(() => _selected = date),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? AppColors.text : null,
              border: today && !selected
                  ? Border.all(color: AppColors.primary)
                  : null,
            ),
            child: Text(
              '${date.day}',
              style: TextStyle(
                fontSize: 14,
                color: selected ? Colors.white : AppColors.text,
                fontWeight: today ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(height: 3),
          SizedBox(
            height: 6,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (hasStart) const _Dot(AppColors.primary),
                if (hasStart && hasDeadline) const SizedBox(width: 3),
                if (hasDeadline) const _Dot(AppColors.deadline),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _note(String text) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    child: Text(text, style: const TextStyle(color: AppColors.textSecondary)),
  );

  /// One item on the selected day. Tap opens the notice, or the edit
  /// form for the user's own entry.
  Widget _eventRow(SavedDate d) {
    final e = d.entry;
    final color = d.isMine
        ? AppColors.mine
        : d.isDeadline
        ? AppColors.deadline
        : AppColors.primary;
    final details = e == null
        ? d.item!.source
        : [
            if (e.hasTime) formatTime(e.hour!, e.minute!),
            if (e.centre != null) e.centre!,
          ].join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: AppColors.border),
          borderRadius: BorderRadius.circular(16),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => e == null
                  ? DetailScreen(item: d.item!)
                  : EntryFormScreen(date: e.date, existing: e),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                _Dot(color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        e?.name ?? d.item!.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (details.isNotEmpty)
                        Text(
                          details,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  const _Dot(this.color);

  @override
  Widget build(BuildContext context) => Container(
    width: 6,
    height: 6,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _KeyItem extends StatelessWidget {
  final Color color;
  final String label;
  const _KeyItem(this.color, this.label);

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _Dot(color),
      const SizedBox(width: 6),
      Text(
        label,
        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
      ),
    ],
  );
}
