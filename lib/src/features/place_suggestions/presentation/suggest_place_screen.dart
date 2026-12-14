import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design/app_colors.dart';
import '../../../widgets/app_progress_indicator.dart';
import '../../auth/application/auth_providers.dart';
import '../../place_photos/application/place_photos_providers.dart';
import '../application/place_suggestions_providers.dart';
import 'suggest_place_form.dart';
import 'suggestion_app_bar.dart';
import 'suggestion_controls.dart';

export 'suggest_place_form.dart' show SuggestionForm;

class SuggestPlaceScreen extends ConsumerWidget {
  const SuggestPlaceScreen({
    super.key,
    required this.onChooseUsername,
    required this.onOpenMine,
    required this.onOpenPlace,
    this.countyId,
    this.initialName,
  });
  final VoidCallback onChooseUsername, onOpenMine;
  final ValueChanged<String> onOpenPlace;
  final int? countyId;
  final String? initialName;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authUserIdProvider);
    final flag = ref.watch(placeSuggestionsEnabledProvider);
    final username = ref.watch(hasChosenUsernameProvider);
    Widget content;
    if (auth.isLoading || flag.isLoading || username.isLoading) {
      content = const Center(child: AppProgressIndicator());
    } else if (auth.value == null) {
      content = const Center(child: Text('Sign in to suggest a place.'));
    } else if (flag.value != true) {
      content = const Center(child: Text("Suggestions aren't open right now."));
    } else if (username.hasError) {
      content = SuggestionButton(
        label: 'Retry account check',
        onPressed: () => ref.invalidate(hasChosenUsernameProvider),
      );
    } else if (username.value != true) {
      content = SuggestionButton(
        label: 'Choose a username to continue',
        onPressed: onChooseUsername,
      );
    } else {
      content = SuggestionForm(
        key: ValueKey(auth.value),
        owner: auth.value!,
        countyId: countyId,
        initialName: initialName,
        onOpenMine: onOpenMine,
        onOpenPlace: onOpenPlace,
      );
    }
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      appBar: suggestionAppBar(context, 'Suggest a place'),
      body: SafeArea(child: content),
    );
  }
}
