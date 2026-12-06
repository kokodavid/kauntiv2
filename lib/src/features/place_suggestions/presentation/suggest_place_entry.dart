import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/app_type_scale.dart';
import '../../../design/app_colors.dart';
import '../application/place_suggestions_providers.dart';

class SuggestPlaceEntry extends ConsumerWidget {
  const SuggestPlaceEntry({super.key, required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(placeSuggestionsEnabledProvider);
    if (enabled.isLoading || enabled.value != true) {
      return const SizedBox.shrink();
    }
    return ListTile(
      leading: const Icon(
        Icons.add_location_alt_outlined,
        color: AppColors.accent,
      ),
      title: const Text(
        "Know a place we're missing?",
        style: AppTypeScale.itemTitle,
      ),
      subtitle: const Text('Suggest it for review', style: AppTypeScale.body),
      onTap: onTap,
    );
  }
}
