import 'package:flutter/material.dart';

import '../../design/app_colors.dart';
import '../design/app_type_scale.dart';

/// The two share shapes a share sheet offers: Feed (4:5) and Stories
/// (9:16). Shared by the Trip and Passport share sheets so both size,
/// label and name their images the same way. [width] and [height] are the
/// card's logical size; the image is rendered from them at a higher pixel
/// ratio.
enum ShareShape {
  feed(
    width: 360,
    height: 450,
    label: 'Feed',
    ratioLabel: '4:5',
    cacheSuffix: '_feed',
  ),
  story(
    width: 360,
    height: 640,
    label: 'Story',
    ratioLabel: '9:16',
    cacheSuffix: '_story',
  );

  const ShareShape({
    required this.width,
    required this.height,
    required this.label,
    required this.ratioLabel,
    required this.cacheSuffix,
  });

  final double width;
  final double height;
  final String label;
  final String ratioLabel;

  /// Added to a saved or shared file name so the two shapes never collide.
  final String cacheSuffix;
}

/// The Feed / Story switch at the top of a share sheet.
class ShareShapeToggle extends StatelessWidget {
  const ShareShapeToggle({
    super.key,
    required this.shape,
    required this.onChanged,
  });

  final ShareShape shape;
  final ValueChanged<ShareShape> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    height: 34,
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      color: AppColors.lockedFill,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: [
        for (final option in ShareShape.values)
          Expanded(
            child: _ShapeChip(
              shape: option,
              selected: option == shape,
              onTap: () => onChanged(option),
            ),
          ),
      ],
    ),
  );
}

class _ShapeChip extends StatelessWidget {
  const _ShapeChip({
    required this.shape,
    required this.selected,
    required this.onTap,
  });

  final ShareShape shape;
  final bool selected;
  final VoidCallback onTap;

  static const _label = TextStyle(
    fontFamily: AppTypeScale.family,
    fontSize: 13,
    fontWeight: FontWeight.w600,
  );
  static const _ratio = TextStyle(
    fontFamily: AppTypeScale.family,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColors.toastSubtitle,
  );

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '${shape.label} ${shape.ratioLabel}',
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              shape.label,
              style: _label.copyWith(
                color: selected
                    ? AppColors.buttonForeground
                    : AppColors.mutedForeground,
              ),
            ),
            const SizedBox(width: 6),
            Text(shape.ratioLabel, style: _ratio),
          ],
        ),
      ),
    ),
  );
}
