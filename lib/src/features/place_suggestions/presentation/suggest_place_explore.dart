import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/app_type_scale.dart';
import '../../../design/app_colors.dart';
import '../application/place_suggestions_providers.dart';

bool _open(AsyncValue<bool> flag) => !flag.isLoading && flag.value == true;

/// Round header button beside Saved on Explore. Hidden while the feature is off.
class SuggestPlaceAction extends ConsumerWidget {
  const SuggestPlaceAction({super.key, required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_open(ref.watch(placeSuggestionsEnabledProvider))) {
      return const SizedBox.shrink();
    }
    return IconButton(
      onPressed: onTap,
      tooltip: 'Suggest a place',
      icon: const Icon(
        Icons.add_location_alt_outlined,
        color: AppColors.accent,
      ),
      style: IconButton.styleFrom(
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppColors.cardBorder),
        fixedSize: const Size(44, 44),
      ),
    );
  }
}

/// Offered under a search that found nothing, with the typed name carried over.
class SuggestFromSearch extends ConsumerWidget {
  const SuggestFromSearch({
    super.key,
    required this.query,
    required this.onTap,
  });
  final String query;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_open(ref.watch(placeSuggestionsEnabledProvider))) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              spacing: 12,
              children: [
                const Icon(
                  Icons.add_location_alt_outlined,
                  color: AppColors.accent,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Can\u2019t find \u201c${query.trim()}\u201d?',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypeScale.itemTitle,
                      ),
                      const Text(
                        'Suggest it for review',
                        style: AppTypeScale.body,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.mutedForeground,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
