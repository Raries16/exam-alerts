import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/app_state.dart';
import '../data/dates.dart';
import '../data/notification_item.dart';
import '../theme.dart';
import '../widgets/common.dart';

class DetailScreen extends StatefulWidget {
  final NotificationItem item;
  const DetailScreen({super.key, required this.item});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  @override
  void initState() {
    super.initState();
    // Opening the detail removes the "New" badge.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => AppStateScope.of(context).markOpened(widget.item.id),
    );
  }

  Future<void> _openLink() async {
    final ok = await launchUrl(
      Uri.parse(widget.item.link),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not open the link.')));
    }
  }

  Widget _row(String label, String value, {bool last = false, Color? color}) =>
      Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: last
              ? null
              : const Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final state = AppStateScope.of(context);
    final saved = state.isSaved(item.id);

    // Only show rows we actually have data for.
    final rows = <(String, String, Color?)>[
      (item.firstSeen ? 'First seen' : 'Notification date',
          formatDate(item.postedDate), null),
      if (item.applicationsOpen != null)
        ('Applications open', formatDate(item.applicationsOpen!), null),
      if (item.lastDate != null)
        ('Last date to apply', formatDate(item.lastDate!), AppColors.deadline),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: 'Back',
                    iconSize: 24,
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    icon: const Icon(Icons.arrow_back_ios_new),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  IconButton(
                    tooltip: saved ? 'Remove from saved' : 'Save notification',
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    icon: Icon(
                      saved ? Icons.bookmark : Icons.bookmark_border,
                      color: saved ? AppColors.primary : AppColors.text,
                    ),
                    onPressed: () => state.toggleSaved(item),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NoticeTags(body: item.body, section: item.section),
                    const SizedBox(height: 12),
                    Text(
                      item.displayTitle,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                    // Official title below the short heading (agreed).
                    if (item.heading != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Official title: ${item.title}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.summaryText,
                          height: 1.4,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      'Source: ${item.source} · ${item.firstSeen ? 'First seen' : 'Posted'} ${formatDate(item.postedDate)}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SampleDataLabel(),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      decoration: cardDecoration(),
                      child: Column(
                        children: [
                          for (var i = 0; i < rows.length; i++)
                            _row(
                              rows[i].$1,
                              rows[i].$2,
                              color: rows[i].$3,
                              last: i == rows.length - 1,
                            ),
                        ],
                      ),
                    ),
                    if (item.summary != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        item.summary!,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          color: AppColors.summaryText,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onPressed: _openLink,
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: const Text('Open official notification'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Details may change. Verify on the official website.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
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
    );
  }
}
