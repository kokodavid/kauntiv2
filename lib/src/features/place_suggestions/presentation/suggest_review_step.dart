import 'package:flutter/material.dart';

import '../../../core/design/app_type_scale.dart';
import '../../../core/domain/place_type.dart';
import '../../../counties/county_paths.dart';
import '../../../design/app_colors.dart';
import '../domain/place_suggestion.dart';
import 'suggestion_controls.dart';
import 'suggestion_error_banner.dart';

/// Step 3: a summary of what is being sent and the two confirmations.
class SuggestReviewStep extends StatelessWidget {
  const SuggestReviewStep({
    super.key,
    required this.photos,
    required this.name,
    required this.typeKey,
    required this.countyId,
    required this.atPlace,
    required this.consent,
    required this.busy,
    required this.failure,
    required this.onAtPlace,
    required this.onConsent,
    required this.onEdit,
    required this.onOpenPlace,
  });
  final List<SuggestionPhoto> photos;
  final String name, typeKey;
  final int? countyId;
  final bool atPlace, consent, busy;
  final Object? failure;
  final ValueChanged<bool> onAtPlace, onConsent;
  final VoidCallback onEdit;
  final ValueChanged<String> onOpenPlace;

  @override
  Widget build(BuildContext context) {
    final countyName = CountyPaths.byCode[countyId]?.name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        const SuggestionStepHeader(title: 'Check and send'),
        if (failure != null)
          SuggestionErrorBanner(failure: failure!, onOpenPlace: onOpenPlace),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            spacing: 12,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.memory(
                  photos.first.bytes,
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypeScale.cardTitle,
                    ),
                    Text(
                      '${PlaceType.of(typeKey).label} · ${countyName ?? 'County'}'
                      '${photos.length > 1 ? ' · ${photos.length} photos' : ''}',
                      style: AppTypeScale.body.copyWith(
                        color: AppColors.mutedForeground,
                      ),
                    ),
                    TextButton(
                      onPressed: busy ? null : onEdit,
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(44, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        alignment: Alignment.centerLeft,
                      ),
                      child: Text(
                        'Edit details',
                        style: AppTypeScale.itemTitle.copyWith(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SuggestionCheckCard(
          title: "I'm at this place now",
          body:
              'Adds your current location. No GPS? You can still send and we '
              'will verify it.',
          value: atPlace,
          onChanged: busy ? null : onAtPlace,
        ),
        SuggestionCheckCard(
          title: photos.length > 1
              ? 'These photos are mine to share'
              : 'This photo is mine to share',
          body:
              photos.length > 1
              ? 'I took these photos (or have the right to share them) and '
                    'allow Kaunti47 to show them, credited to my username.'
              : 'I took this photo (or have the right to share it) and allow '
                    'Kaunti47 to show it, credited to my username.',
          value: consent,
          onChanged: busy ? null : onConsent,
        ),
        Text(
          'Suggesting a place does not earn Passport credit. Photo location '
          'and capture time, when available, are shared privately with '
          'reviewers. The uploaded photos have their metadata removed.',
          style: AppTypeScale.body.copyWith(
            fontSize: 12,
            height: 1.5,
            color: AppColors.mutedForeground,
          ),
        ),
      ],
    );
  }
}
