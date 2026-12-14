import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/design/app_type_scale.dart';
import '../../../core/services/app_media_picker.dart';
import '../../../design/app_colors.dart';
import '../domain/place_suggestion.dart';
import 'suggestion_controls.dart';

/// Step 1: add up to five photos. The first is the cover; tap another to
/// make it the cover.
class SuggestPhotoStep extends StatelessWidget {
  const SuggestPhotoStep({
    super.key,
    required this.photos,
    required this.busy,
    required this.error,
    required this.onAdd,
    required this.onRemove,
    required this.onMakeCover,
  });
  final List<SuggestionPhoto> photos;
  final bool busy;
  final String? error;
  final ValueChanged<AppImageSource> onAdd;
  final ValueChanged<int> onRemove, onMakeCover;

  Future<void> _choose(BuildContext context) async {
    final source = await showModalBottomSheet<AppImageSource>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.of(context).pop(AppImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.of(context).pop(AppImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source != null) onAdd(source);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 14,
    children: [
      const SuggestionStepHeader(
        title: 'Start with photos',
        subtitle:
            'Add up to $maxSuggestionPhotos. The first is the cover, so make '
            'it the clearest shot of the place.',
      ),
      if (photos.isEmpty)
        _AddTile(busy: busy, onTap: () => _choose(context))
      else ...[
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            height: 250,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.memory(photos.first.bytes, fit: BoxFit.cover),
                const Positioned(left: 12, top: 12, child: _Badge('Cover')),
                Positioned(
                  right: 10,
                  top: 10,
                  child: _RemoveButton(
                    label: 'Remove cover photo',
                    onTap: busy ? null : () => onRemove(0),
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(
          height: 76,
          child: ListView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            children: [
              for (var i = 1; i < photos.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: _Thumb(
                    bytes: photos[i].bytes,
                    onMakeCover: busy ? null : () => onMakeCover(i),
                    onRemove: busy ? null : () => onRemove(i),
                  ),
                ),
              if (photos.length < maxSuggestionPhotos)
                _AddSmall(busy: busy, onTap: () => _choose(context)),
            ],
          ),
        ),
        Text(
          '${photos.length} of $maxSuggestionPhotos photos'
          '${photos.length > 1 ? ' · tap a photo to make it the cover' : ''}',
          style: AppTypeScale.body.copyWith(
            fontSize: 12,
            color: AppColors.mutedForeground,
          ),
        ),
      ],
      if (error != null)
        Text(
          error!,
          style: AppTypeScale.body.copyWith(color: AppColors.justUnlockedFill),
        ),
    ],
  );
}

class _Badge extends StatelessWidget {
  const _Badge(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.ink.withValues(alpha: 0.75),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Text(
        text,
        style: AppTypeScale.body.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    ),
  );
}

class _RemoveButton extends StatelessWidget {
  const _RemoveButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onTap,
    style: IconButton.styleFrom(
      backgroundColor: Colors.white.withValues(alpha: 0.95),
      minimumSize: const Size(24, 24),
      maximumSize: const Size(24, 24),
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    ),
    icon: const Icon(Icons.close, size: 14, color: AppColors.foreground),
  );
}

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.bytes,
    required this.onMakeCover,
    required this.onRemove,
  });
  final Uint8List bytes;
  final VoidCallback? onMakeCover, onRemove;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 76,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Semantics(
          button: true,
          label: 'Make this the cover photo',
          child: GestureDetector(
            onTap: onMakeCover,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.memory(bytes, fit: BoxFit.cover),
            ),
          ),
        ),
        Positioned(
          right: 4,
          top: 4,
          child: _RemoveButton(label: 'Remove photo', onTap: onRemove),
        ),
      ],
    ),
  );
}

class _AddSmall extends StatelessWidget {
  const _AddSmall({required this.busy, required this.onTap});
  final bool busy;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Add another photo',
    child: Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.lockedStroke, width: 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: busy ? null : onTap,
        child: const SizedBox.square(
          dimension: 76,
          child: Icon(Icons.add_a_photo_outlined, color: AppColors.accent),
        ),
      ),
    ),
  );
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.busy, required this.onTap});
  final bool busy;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Add a photo',
    child: Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.lockedStroke, width: 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: busy ? null : onTap,
        child: SizedBox(
          height: 250,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 10,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accent.withValues(alpha: 0.1),
                ),
                child: const Icon(
                  Icons.photo_camera_outlined,
                  size: 28,
                  color: AppColors.accent,
                ),
              ),
              const Text('Add a photo', style: AppTypeScale.cardTitle),
              Text(
                'Take one now or pick from your gallery',
                style: AppTypeScale.body.copyWith(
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
