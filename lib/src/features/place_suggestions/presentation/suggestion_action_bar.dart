import 'package:flutter/material.dart';

import '../../../core/design/app_type_scale.dart';
import '../../../design/app_colors.dart';

/// The stepper's pinned bottom bar: one primary action.
class SuggestionActionBar extends StatelessWidget {
  const SuggestionActionBar({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.hint,
  });
  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final bool busy;
  final String? hint;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: AppColors.cardBorder)),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: busy ? null : onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.accentForeground,
                disabledBackgroundColor: AppColors.accent.withValues(
                  alpha: 0.35,
                ),
                disabledForegroundColor: Colors.white,
                shape: const StadiumBorder(),
                textStyle: AppTypeScale.cardTitle,
              ),
              child: busy
                  ? const SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : Text(label),
            ),
          ),
          if (hint != null)
            Text(
              hint!,
              style: AppTypeScale.body.copyWith(
                fontSize: 12,
                color: AppColors.mutedForeground,
              ),
            ),
        ],
      ),
    ),
  );
}
