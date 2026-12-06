import 'package:flutter/material.dart';

import '../../../core/design/app_type_scale.dart';
import '../../../design/app_colors.dart';
import '../../../design/app_spacing.dart';

class SuggestionButton extends StatelessWidget {
  const SuggestionButton({super.key, required this.label, this.onPressed});
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: AppColors.accent,
      foregroundColor: AppColors.accentForeground,
      textStyle: AppTypeScale.itemTitle,
      padding: const EdgeInsets.all(AppSpacing.sm * 2),
    ),
    child: Text(label),
  );
}

/// Text inside every field on the suggestion steps, typed or picked.
const suggestionFieldStyle = TextStyle(
  fontFamily: AppTypeScale.family,
  fontSize: 15,
  height: 1.3,
  color: AppColors.foreground,
);

/// Text field look shared by the suggestion steps: white, rounded, hint only
/// (the label sits above the field in [SuggestionLabeled]).
InputDecoration suggestionInput(String hint) {
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: color),
  );
  return InputDecoration(
    hintText: hint,
    hintStyle: suggestionFieldStyle.copyWith(color: AppColors.mutedForeground),
    filled: true,
    fillColor: Colors.white,
    counterText: '',
    border: border(AppColors.cardBorder),
    enabledBorder: border(AppColors.cardBorder),
    focusedBorder: border(AppColors.accent),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
  );
}

/// Large heading and one-line helper that open each step.
class SuggestionStepHeader extends StatelessWidget {
  const SuggestionStepHeader({super.key, required this.title, this.subtitle});
  final String title;
  final String? subtitle;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 4,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontFamily: AppTypeScale.family,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          height: 1.25,
          color: AppColors.foreground,
        ),
      ),
      if (subtitle != null)
        Text(
          subtitle!,
          style: AppTypeScale.body.copyWith(
            fontSize: 12.5,
            height: 1.45,
            color: AppColors.mutedForeground,
          ),
        ),
    ],
  );
}

/// A field with its label above it.
class SuggestionLabeled extends StatelessWidget {
  const SuggestionLabeled({
    super.key,
    required this.label,
    required this.child,
    this.optional = false,
  });
  final String label;
  final bool optional;
  final Widget child;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 6,
    children: [
      Text.rich(
        TextSpan(
          text: label,
          children: [
            if (optional)
              const TextSpan(
                text: ' (optional)',
                style: TextStyle(
                  fontWeight: FontWeight.w400,
                  color: AppColors.mutedForeground,
                ),
              ),
          ],
        ),
        style: AppTypeScale.itemTitle.copyWith(fontWeight: FontWeight.w600),
      ),
      child,
    ],
  );
}

/// A tappable card with a checkbox, for the two confirmations on Review.
class SuggestionCheckCard extends StatelessWidget {
  const SuggestionCheckCard({
    super.key,
    required this.title,
    required this.body,
    required this.value,
    required this.onChanged,
  });
  final String title, body;
  final bool value;
  final ValueChanged<bool>? onChanged;
  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return Semantics(
      checked: value,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: value ? AppColors.accent : AppColors.cardBorder,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onChanged == null ? null : () => onChanged!(!value),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(7),
                    color: value ? AppColors.accent : Colors.white,
                    border: Border.all(
                      color: value ? AppColors.accent : AppColors.lockedStroke,
                      width: 1.5,
                    ),
                  ),
                  child: value
                      ? const Icon(Icons.check, size: 15, color: Colors.white)
                      : null,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        title,
                        style: AppTypeScale.itemTitle.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        body,
                        style: AppTypeScale.body.copyWith(
                          fontSize: 12.5,
                          height: 1.45,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                    ],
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
