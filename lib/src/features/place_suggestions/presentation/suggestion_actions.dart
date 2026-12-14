import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/app_type_scale.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../design/app_colors.dart';
import '../application/place_suggestions_providers.dart';
import '../domain/place_suggestion.dart';

/// The actions that make sense for a suggestion's status. Runs them against
/// the server and tells the caller when the list should be left behind.
class SuggestionActions extends ConsumerStatefulWidget {
  const SuggestionActions({
    super.key,
    required this.row,
    required this.owner,
    required this.onOpenPlace,
    required this.onChanged,
  });
  final PlaceSuggestion row;
  final String owner;
  final ValueChanged<String> onOpenPlace;
  final VoidCallback onChanged;
  @override
  ConsumerState<SuggestionActions> createState() => _SuggestionActionsState();
}

class _SuggestionActionsState extends ConsumerState<SuggestionActions> {
  bool _busy = false;
  String? _error;

  Future<void> _act(String action) async {
    if (action == 'withdraw') {
      final yes = await showAppConfirmSheet(
        context,
        icon: Icons.undo,
        iconColor: AppColors.accent,
        iconTint: AppColors.secondaryFill,
        title: 'Withdraw suggestion?',
        body:
            'It will leave the review queue. This still counts toward your daily submission limit.',
        primaryLabel: 'Withdraw',
      );
      if (!yes || !mounted) return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(placeSuggestionsRepositoryProvider)!
          .manage(widget.row.id, action);
      ref.invalidate(mySuggestionsProvider(widget.owner));
      if (mounted) widget.onChanged();
    } on Object {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not update. Check your connection and retry.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        if (_error != null)
          Text(
            _error!,
            style: AppTypeScale.body.copyWith(
              color: AppColors.justUnlockedFill,
            ),
          ),
        if (row.placeId != null)
          _Button(
            label: 'View place',
            primary: true,
            onPressed: () => widget.onOpenPlace(row.placeId!),
          ),
        if (row.canWithdraw)
          _Button(
            label: 'Withdraw suggestion',
            onPressed: _busy ? null : () => _act('withdraw'),
          ),
        if (row.status == 'rejected')
          _Button(
            label: 'Remove from my list',
            onPressed: _busy ? null : () => _act('dismiss'),
          ),
      ],
    );
  }
}

class _Button extends StatelessWidget {
  const _Button({
    required this.label,
    required this.onPressed,
    this.primary = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  @override
  Widget build(BuildContext context) {
    const shape = StadiumBorder();
    final text = AppTypeScale.itemTitle.copyWith(fontWeight: FontWeight.w600);
    const size = Size.fromHeight(48);
    return primary
        ? FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: Colors.white,
              minimumSize: size,
              shape: shape,
              textStyle: text,
            ),
            child: Text(label),
          )
        : OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.foreground,
              side: const BorderSide(color: AppColors.cardBorder),
              minimumSize: size,
              shape: shape,
              textStyle: text,
            ),
            child: Text(label),
          );
  }
}
