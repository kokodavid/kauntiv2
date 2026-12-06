import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/design/app_type_scale.dart';
import '../../../core/services/app_external_links.dart';
import '../../../design/app_colors.dart';
import '../domain/place_suggestion.dart';
import 'suggestion_controls.dart';

/// The Google Maps link field. It sits in its own highlighted card because a
/// pin is the quickest way for a reviewer to find the place.
class SuggestMapLinkCard extends StatelessWidget {
  const SuggestMapLinkCard({
    super.key,
    required this.controller,
    required this.onChanged,
  });
  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final text = controller.text.trim();
    final invalid = text.isNotEmpty && !isGoogleMapsLink(text);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          const Row(
            spacing: 8,
            children: [
              Icon(Icons.place_outlined, size: 20, color: AppColors.accent),
              Expanded(
                child: Text(
                  'Pin it on Google Maps',
                  style: AppTypeScale.cardTitle,
                ),
              ),
            ],
          ),
          Text(
            'This is the fastest way for us to find and publish your place. '
            'In Google Maps, find it, tap Share, then Copy link.',
            style: AppTypeScale.body.copyWith(
              fontSize: 12.5,
              height: 1.45,
              color: AppColors.mutedForeground,
            ),
          ),
          TextField(
            controller: controller,
            maxLength: 500,
            keyboardType: TextInputType.url,
            autocorrect: false,
            style: suggestionFieldStyle,
            decoration: suggestionInput('Paste the Google Maps link').copyWith(
              errorText: invalid
                  ? 'That is not a Google Maps link. Copy it from Share.'
                  : null,
            ),
            onChanged: (_) => onChanged(),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => unawaited(
                AppExternalLinks.open(Uri.parse('https://www.google.com/maps')),
              ),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text('Open Google Maps'),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(44, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: AppTypeScale.itemTitle.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
