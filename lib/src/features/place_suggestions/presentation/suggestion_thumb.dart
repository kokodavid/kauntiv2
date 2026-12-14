import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design/app_colors.dart';
import '../application/place_suggestions_providers.dart';
import '../domain/place_suggestion.dart';

/// The user's cover photo: their private thumbnail while it is in review,
/// the published image once approved, otherwise a quiet placeholder.
class SuggestionThumb extends ConsumerStatefulWidget {
  const SuggestionThumb({super.key, required this.row});
  final PlaceSuggestion row;

  @override
  ConsumerState<SuggestionThumb> createState() => _SuggestionThumbState();
}

class _SuggestionThumbState extends ConsumerState<SuggestionThumb> {
  late final Future<String?> _url = _load();

  Future<String?> _load() async {
    final path = widget.row.thumbPath;
    if (path == null) return widget.row.imageUrl;
    return ref.read(placeSuggestionsRepositoryProvider)?.signedThumb(path);
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox.square(
        dimension: 56,
        child: FutureBuilder<String?>(
          future: _url,
          builder: (context, snap) {
            final url = snap.data;
            if (url == null) {
              return const ColoredBox(
                color: AppColors.secondaryFill,
                child: Icon(
                  Icons.photo_outlined,
                  color: AppColors.mutedForeground,
                ),
              );
            }
            return CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              errorWidget: (_, _, _) =>
                  const ColoredBox(color: AppColors.secondaryFill),
            );
          },
        ),
      ),
    );
  }
}
