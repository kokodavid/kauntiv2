import 'package:flutter/material.dart';

import '../../../core/design/app_type_scale.dart';
import '../../../design/app_colors.dart';

/// Shown after a suggestion is sent: what happens next.
class SuggestSuccess extends StatelessWidget {
  const SuggestSuccess({
    super.key,
    required this.name,
    this.missedPhotos = 0,
    required this.onOpenMine,
    required this.onDone,
  });
  final String name;

  /// Extra photos that failed to upload after the suggestion was sent.
  final int missedPhotos;
  final VoidCallback onOpenMine, onDone;

  static const _steps = [
    ('We check it', 'Location, county and whether it is already listed.'),
    (
      'You get the result',
      'Follow it in My suggestions. We may ask you to confirm the location.',
    ),
    ('It goes live', 'Your photo is credited to your username.'),
  ];

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 40, 28, 16),
          child: Column(
            spacing: 12,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.green.withValues(alpha: 0.12),
                ),
                child: const Icon(
                  Icons.check,
                  size: 36,
                  color: AppColors.green,
                ),
              ),
              const Text(
                "Thanks! We'll review it",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTypeScale.family,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.foreground,
                ),
              ),
              Text(
                name.isEmpty
                    ? 'Your suggestion is with our team now.'
                    : '$name is with our team now.',
                textAlign: TextAlign.center,
                style: AppTypeScale.body.copyWith(
                  fontSize: 14,
                  color: AppColors.mutedForeground,
                ),
              ),
              if (missedPhotos > 0)
                Text(
                  missedPhotos == 1
                      ? 'One extra photo could not be uploaded. The rest were sent.'
                      : '$missedPhotos extra photos could not be uploaded. '
                            'The rest were sent.',
                  textAlign: TextAlign.center,
                  style: AppTypeScale.body.copyWith(
                    color: AppColors.mutedForeground,
                  ),
                ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  spacing: 14,
                  children: [
                    for (var i = 0; i < _steps.length; i++)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 12,
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i == 0
                                  ? AppColors.accent
                                  : AppColors.trackInactive,
                            ),
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(
                                fontFamily: AppTypeScale.family,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: i == 0
                                    ? Colors.white
                                    : AppColors.mutedForeground,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _steps[i].$1,
                                  style: AppTypeScale.itemTitle.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  _steps[i].$2,
                                  style: AppTypeScale.body.copyWith(
                                    color: AppColors.mutedForeground,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      DecoratedBox(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.cardBorder)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            spacing: 4,
            children: [
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: onOpenMine,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.accentForeground,
                    shape: const StadiumBorder(),
                    textStyle: AppTypeScale.cardTitle,
                  ),
                  child: const Text('View My suggestions'),
                ),
              ),
              TextButton(
                onPressed: onDone,
                child: Text(
                  'Done',
                  style: AppTypeScale.cardTitle.copyWith(fontSize: 15),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
