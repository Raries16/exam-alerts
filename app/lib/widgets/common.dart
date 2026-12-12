import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../theme.dart';

/// Light-blue rounded category label, e.g. "SSC".
class CategoryChip extends StatelessWidget {
  final String label;
  const CategoryChip(this.label, {super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: AppColors.chipBg,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: AppColors.primary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// Outlined tag for the section, e.g. "Admit Card".
class SectionTag extends StatelessWidget {
  final String label;
  const SectionTag(this.label, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(999)),
        child: Text(label,
            style: const TextStyle(
                color: AppColors.text,
                fontSize: 12,
                fontWeight: FontWeight.w600)),
      );
}

/// Body + section tags shown on cards and detail screens (agreed).
class NoticeTags extends StatelessWidget {
  final String body;
  final String section;
  const NoticeTags({super.key, required this.body, required this.section});

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          if (body.isNotEmpty) CategoryChip(body),
          SectionTag(section),
        ],
      );
}

/// Blue "New" badge.
class NewBadge extends StatelessWidget {
  const NewBadge({super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
            color: AppColors.primary, borderRadius: BorderRadius.circular(999)),
        child: const Text('New',
            style: TextStyle(
                color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
      );
}

/// Small label shown while the app uses fake sample data.
class SampleDataLabel extends StatelessWidget {
  const SampleDataLabel({super.key});

  @override
  Widget build(BuildContext context) {
    if (!AppStateScope.of(context).isSampleData) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.deadline),
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text(
        'Sample data',
        style: TextStyle(
          color: AppColors.deadline,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Page title + subtitle used at the top of each tab.
class ScreenHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? trailing;
  const ScreenHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            ),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SampleDataLabel(),
          ],
        ),
      ),
      if (trailing != null) trailing!,
    ],
  );
}

/// Grey uppercase section heading ("TODAY", "EARLIER", ...).
class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4, bottom: 12),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
        letterSpacing: 0.5,
      ),
    ),
  );
}

/// White rounded card with a light border.
BoxDecoration cardDecoration() => BoxDecoration(
  color: AppColors.card,
  border: Border.all(color: AppColors.border),
  borderRadius: BorderRadius.circular(16),
);
