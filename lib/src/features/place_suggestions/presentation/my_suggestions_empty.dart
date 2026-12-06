import 'package:flutter/material.dart';

import '../../../core/design/app_type_scale.dart';
import '../../../design/app_colors.dart';
import 'suggestion_controls.dart';

/// My suggestions before the user has sent anything.
class MySuggestionsEmpty extends StatelessWidget {
  const MySuggestionsEmpty({super.key, this.onSuggest});

  /// Null while suggestions are closed: the explanation stays, the button goes.
  final VoidCallback? onSuggest;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(40, 0, 40, 120),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: const Icon(
              Icons.add_location_alt_outlined,
              color: AppColors.accent,
            ),
          ),
          const Text(
            "You haven't suggested a place yet",
            textAlign: TextAlign.center,
            style: AppTypeScale.sectionTitle,
          ),
          const Text(
            'Know a spot Kaunti47 is missing? Send it with a photo and we '
            "will review it. You'll see the outcome here.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTypeScale.family,
              fontSize: 13,
              height: 1.5,
              color: AppColors.mutedForeground,
            ),
          ),
          if (onSuggest != null) ...[
            const SizedBox(height: 6),
            IntrinsicWidth(
              child: SuggestionButton(
                label: 'Suggest a place',
                onPressed: onSuggest,
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
