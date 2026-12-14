import 'package:flutter/material.dart';

import '../../../core/design/app_type_scale.dart';
import '../../../design/app_colors.dart';
import '../domain/place_suggestion.dart';

/// Why a send failed. When the place already exists, offers to open it.
class SuggestionErrorBanner extends StatelessWidget {
  const SuggestionErrorBanner({
    super.key,
    required this.failure,
    required this.onOpenPlace,
  });
  final Object failure;
  final ValueChanged<String> onOpenPlace;

  @override
  Widget build(BuildContext context) {
    final known = failure is SuggestionFailure
        ? failure as SuggestionFailure
        : null;
    final placeId = known?.placeId;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.pendingFill.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.pendingFill.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              const Icon(
                Icons.error_outline,
                size: 20,
                color: AppColors.foreground,
              ),
              Expanded(
                child: Text(
                  known?.message ?? 'Check your connection and retry.',
                  style: AppTypeScale.itemTitle.copyWith(height: 1.4),
                ),
              ),
            ],
          ),
          if (placeId != null)
            FilledButton(
              onPressed: () => onOpenPlace(placeId),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.ink,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
                minimumSize: const Size.fromHeight(44),
                textStyle: AppTypeScale.itemTitle,
              ),
              child: const Text('View existing place'),
            ),
        ],
      ),
    );
  }
}
