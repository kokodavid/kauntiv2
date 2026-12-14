import 'package:flutter/material.dart';

import '../../../core/design/app_type_scale.dart';
import '../../../design/app_colors.dart';

/// Three-segment progress with step names, for the suggest-a-place stepper.
class SuggestionProgress extends StatelessWidget {
  const SuggestionProgress({super.key, required this.step});
  final int step;
  static const labels = ['Photo', 'Details', 'Review'];

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Step ${step + 1} of ${labels.length}: ${labels[step]}',
    excludeSemantics: true,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: Column(
        spacing: 8,
        children: [
          Row(
            spacing: 6,
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    height: 4,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      color: i <= step
                          ? AppColors.accent
                          : AppColors.trackInactive,
                    ),
                  ),
                ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < labels.length; i++)
                Text(
                  '${i + 1} ${labels[i]}',
                  style: AppTypeScale.body.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: i <= step
                        ? AppColors.foreground
                        : AppColors.mutedForeground,
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
