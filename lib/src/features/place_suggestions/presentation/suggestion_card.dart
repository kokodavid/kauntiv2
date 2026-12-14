import 'package:flutter/material.dart';

import '../../../core/design/app_type_scale.dart';
import '../../../core/domain/place_type.dart';
import '../../../design/app_colors.dart';
import '../domain/place_suggestion.dart';
import 'suggestion_format.dart';
import 'suggestion_thumb.dart';

/// One suggestion in My suggestions. Tap it for the full submission.
class SuggestionCard extends StatelessWidget {
  const SuggestionCard({super.key, required this.row, required this.onTap});
  final PlaceSuggestion row;
  final VoidCallback onTap;

  String get _meta => [
    row.countyName,
    if (row.type != null) PlaceType.of(row.type!).label,
  ].join(' · ');

  String get _sent {
    final sent = row.createdAt;
    final photos =
        '${row.photoCount} ${row.photoCount == 1 ? 'photo' : 'photos'}';
    return [
      if (sent != null) 'Sent ${suggestionDate(sent)}',
      photos,
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                SuggestionThumb(row: row),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      Row(
                        spacing: 8,
                        children: [
                          if (row.unseen)
                            const CircleAvatar(
                              radius: 4,
                              backgroundColor: AppColors.accent,
                            ),
                          Expanded(
                            child: Text(
                              row.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypeScale.cardTitle,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        _meta,
                        style: AppTypeScale.body.copyWith(
                          color: AppColors.mutedForeground,
                        ),
                      ),
                      Text(
                        _sent,
                        style: AppTypeScale.body.copyWith(
                          color: AppColors.mutedForeground,
                        ),
                      ),
                      SuggestionStatusPill(row: row),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 18),
                  child: Icon(
                    Icons.chevron_right,
                    color: AppColors.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
