import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/app_type_scale.dart';
import '../../../design/app_colors.dart';
import '../../../widgets/app_progress_indicator.dart';
import '../../auth/application/auth_providers.dart';
import '../application/place_suggestions_providers.dart';
import 'my_suggestions_empty.dart';
import 'suggestion_app_bar.dart';
import 'suggestion_card.dart';
import 'suggestion_controls.dart';
import 'suggestion_detail_screen.dart';

class MySuggestionsScreen extends ConsumerWidget {
  const MySuggestionsScreen({
    super.key,
    required this.onOpenPlace,
    required this.onSuggest,
  });
  final ValueChanged<String> onOpenPlace;
  final VoidCallback onSuggest;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authUserIdProvider);
    final owner = auth.value;
    final hasRows =
        owner != null &&
        ref.watch(mySuggestionsProvider(owner)).value?.isNotEmpty == true;
    final canSuggest = ref.watch(placeSuggestionsEnabledProvider).value == true;
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      appBar: suggestionAppBar(context, 'My suggestions'),
      floatingActionButton: hasRows && canSuggest
          ? FloatingActionButton(
              onPressed: onSuggest,
              tooltip: 'Suggest a place',
              backgroundColor: AppColors.accent,
              foregroundColor: AppColors.accentForeground,
              shape: const CircleBorder(),
              child: const Icon(Icons.add),
            )
          : null,
      body: auth.isLoading
          ? const Center(child: AppProgressIndicator())
          : auth.value == null
          ? const Center(child: Text('Sign in to view your suggestions.'))
          : _Mine(
              key: ValueKey(auth.value),
              owner: auth.value!,
              onOpenPlace: onOpenPlace,
              onSuggest: onSuggest,
            ),
    );
  }
}

class _Mine extends ConsumerWidget {
  const _Mine({
    super.key,
    required this.owner,
    required this.onOpenPlace,
    required this.onSuggest,
  });
  final String owner;
  final ValueChanged<String> onOpenPlace;
  final VoidCallback onSuggest;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(mySuggestionsProvider(owner));
    final enabled = ref.watch(placeSuggestionsEnabledProvider);
    if (rows.isLoading) return const Center(child: AppProgressIndicator());
    if (rows.hasError) {
      return Center(
        child: SuggestionButton(
          label: 'Retry loading suggestions',
          onPressed: () => ref.invalidate(mySuggestionsProvider(owner)),
        ),
      );
    }
    final canSuggest = enabled.value == true && !enabled.isLoading;
    if (rows.value!.isEmpty) {
      return MySuggestionsEmpty(onSuggest: canSuggest ? onSuggest : null);
    }
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(mySuggestionsProvider(owner));
        await ref.read(mySuggestionsProvider(owner).future);
      },
      color: AppColors.accent,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
        children: [
          for (final status in [
            'pending',
            'needs_location',
            'approved',
            'rejected',
          ])
            if (rows.value!.any((row) => row.status == status)) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 0, 10),
                child: Text(
                  '${rows.value!.firstWhere((row) => row.status == status).statusLabel.toUpperCase()}'
                  ' · ${rows.value!.where((row) => row.status == status).length}',
                  style: AppTypeScale.sectionLabel,
                ),
              ),
              for (final row in rows.value!.where(
                (row) => row.status == status,
              ))
                SuggestionCard(
                  key: ValueKey(row.id),
                  row: row,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SuggestionDetailScreen(
                        row: row,
                        owner: owner,
                        onOpenPlace: onOpenPlace,
                      ),
                    ),
                  ),
                ),
            ],
        ],
      ),
    );
  }
}
