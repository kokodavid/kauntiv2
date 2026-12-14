import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../domain/place_suggestion.dart';

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String suggestionDate(DateTime d) =>
    '${d.day} ${_months[d.month - 1]} ${d.year}';

/// Pill fill and text colours for a suggestion status.
(Color, Color) suggestionPillColors(String status) => switch (status) {
  'approved' => (AppColors.green.withValues(alpha: 0.12), AppColors.green),
  'needs_location' => (
    AppColors.accent.withValues(alpha: 0.12),
    AppColors.accent,
  ),
  'rejected' => (AppColors.secondaryFill, AppColors.mutedForeground),
  _ => (AppColors.pendingFill.withValues(alpha: 0.16), const Color(0xFF92400E)),
};

class SuggestionStatusPill extends StatelessWidget {
  const SuggestionStatusPill({super.key, required this.row});
  final PlaceSuggestion row;
  @override
  Widget build(BuildContext context) {
    final (fill, text) = suggestionPillColors(row.status);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          row.statusLabel,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: text,
          ),
        ),
      ),
    );
  }
}
