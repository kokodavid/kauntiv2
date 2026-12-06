import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design/app_colors.dart';
import '../application/place_suggestions_providers.dart';
import '../domain/place_suggestion.dart';

/// Swipeable photos of a submission: the user's private thumbnails while it
/// is in review, the published image once approved, nothing after a rejection.
class SuggestionGallery extends ConsumerStatefulWidget {
  const SuggestionGallery({super.key, required this.row});
  final PlaceSuggestion row;
  @override
  ConsumerState<SuggestionGallery> createState() => _SuggestionGalleryState();
}

class _SuggestionGalleryState extends ConsumerState<SuggestionGallery> {
  late final Future<List<String>> _urls = _load();
  int _page = 0;

  Future<List<String>> _load() async {
    final row = widget.row;
    if (row.imageUrl != null) return [row.imageUrl!];
    final repo = ref.read(placeSuggestionsRepositoryProvider);
    final paths = [?row.thumbPath, ...row.extraThumbs];
    if (repo == null || paths.isEmpty) return const [];
    final signed = await Future.wait(paths.map(repo.signedThumb));
    return [for (final url in signed) ?url];
  }

  final _controller = PageController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<String>>(
      future: _urls,
      builder: (context, snap) {
        final urls = snap.data ?? const <String>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            AspectRatio(
              aspectRatio: 4 / 3,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: urls.isEmpty
                    ? const ColoredBox(
                        color: AppColors.secondaryFill,
                        child: Icon(
                          Icons.photo_outlined,
                          size: 36,
                          color: AppColors.mutedForeground,
                        ),
                      )
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          PageView.builder(
                            controller: _controller,
                            itemCount: urls.length,
                            onPageChanged: (i) => setState(() => _page = i),
                            itemBuilder: (_, i) => _Photo(url: urls[i]),
                          ),
                          if (urls.length > 1)
                            Positioned(
                              right: 12,
                              bottom: 12,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.6),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  child: Text(
                                    '${_page + 1} / ${urls.length}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
            ),
            if (urls.length > 1)
              SizedBox(
                height: 64,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: urls.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => _controller.animateToPage(
                      i,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    ),
                    child: Container(
                      width: 64,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          width: 2,
                          color: i == _page
                              ? AppColors.accent
                              : Colors.transparent,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: _Photo(url: urls[i]),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.url});
  final String url;
  @override
  Widget build(BuildContext context) => CachedNetworkImage(
    imageUrl: url,
    fit: BoxFit.cover,
    errorWidget: (_, _, _) => const ColoredBox(color: AppColors.secondaryFill),
  );
}
