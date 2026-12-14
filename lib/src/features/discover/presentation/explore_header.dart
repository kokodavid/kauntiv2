import 'package:flutter/material.dart';

import '../../../core/widgets/app_search_field.dart';
import '../../../design/app_colors.dart';
import '../../../design/app_text_styles.dart';
import '../domain/explore_board.dart';
import 'explore_pill.dart';

/// The Field Guide v2 header: the title doubles as the Places / Counties
/// switch (tap it for the menu), with Suggest and Saved on the right.
class ExploreFieldGuideHeader extends StatelessWidget {
  const ExploreFieldGuideHeader({
    super.key,
    required this.mode,
    required this.savedCount,
    required this.onModeChanged,
    required this.onSavedTap,
    this.action,
  });

  final ExploreViewMode mode;
  final int savedCount;
  final ValueChanged<ExploreViewMode> onModeChanged;
  final VoidCallback onSavedTap;

  /// "Suggest a place"; only offered while browsing places.
  final WidgetBuilder? action;

  @override
  Widget build(BuildContext context) {
    final places = mode == ExploreViewMode.places;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: _ExploreTitleMenu(mode: mode, onChanged: onModeChanged),
          ),
        ),
        if (places && action != null) ...[
          action!(context),
          const SizedBox(width: 8),
        ],
        Semantics(
          button: true,
          label: savedCount == 0 ? 'Saved' : 'Saved, $savedCount',
          child: IconButton(
            onPressed: onSavedTap,
            tooltip: 'Saved',
            icon: Icon(
              savedCount == 0
                  ? Icons.bookmark_border_rounded
                  : Icons.bookmark_rounded,
              color: savedCount == 0 ? AppColors.exploreText : AppColors.accent,
            ),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.exploreSurface,
              side: const BorderSide(color: AppColors.exploreBorder),
              fixedSize: const Size(44, 44),
            ),
          ),
        ),
      ],
    );
  }
}

/// "Explore Places" with a chevron; the menu offers Places and Counties.
class _ExploreTitleMenu extends StatelessWidget {
  const _ExploreTitleMenu({required this.mode, required this.onChanged});

  final ExploreViewMode mode;
  final ValueChanged<ExploreViewMode> onChanged;

  static const _labels = {
    ExploreViewMode.places: 'Places',
    ExploreViewMode.counties: 'Counties',
  };

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<ExploreViewMode>(
      tooltip: 'Switch between places and counties',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 4),
      initialValue: mode,
      onSelected: onChanged,
      color: AppColors.exploreSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.exploreBorder),
      ),
      itemBuilder: (_) => [
        for (final entry in _labels.entries)
          PopupMenuItem(
            value: entry.key,
            child: Row(
              spacing: 12,
              children: [
                SizedBox(
                  width: 20,
                  child: entry.key == mode
                      ? const Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: AppColors.accent,
                        )
                      : null,
                ),
                Text(entry.value, style: AppTextStyles.chipLabel),
              ],
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 2,
          children: [
            Flexible(
              child: Text(
                'Explore ${_labels[mode]}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.headingForeground,
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppColors.accent,
            ),
          ],
        ),
      ),
    );
  }
}

/// Explore's title row (v1 `_DiscoverTopBar`). v1's tier pill and avatar
/// were hard-coded placeholders ("Tier 1", a gradient dot), so they wait
/// for real tier and profile data instead of being copied over.
class ExploreTopBar extends StatelessWidget {
  const ExploreTopBar({super.key, this.title = 'Explore Places'});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(title, style: AppTextStyles.headingForeground);
  }
}

/// The rounded search input shared across Explore's tabs.
class ExploreSearchField extends StatefulWidget {
  const ExploreSearchField({
    super.key,
    required this.initialValue,
    required this.onChanged,
  });

  final String initialValue;
  final ValueChanged<String> onChanged;

  @override
  State<ExploreSearchField> createState() => _ExploreSearchFieldState();
}

class _ExploreSearchFieldState extends State<ExploreSearchField> {
  late final _controller = TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      AppSearchField(controller: _controller, onChanged: widget.onChanged);
}

/// MINE / UNCLAIMED / SAVED pills with counts. A missing count shows the
/// label alone.
class ExploreTabChips extends StatelessWidget {
  const ExploreTabChips({
    super.key,
    required this.selected,
    required this.counts,
    required this.onSelected,
  });

  final ExploreTab selected;
  final Map<ExploreTab, int?> counts;
  final ValueChanged<ExploreTab> onSelected;

  static const _labels = {
    ExploreTab.mine: 'Mine',
    ExploreTab.unclaimed: 'Unclaimed',
    ExploreTab.saved: 'Saved',
  };

  // v1 widths: the pills share the row roughly 22 / 45 / 27.
  static const _flex = {
    ExploreTab.mine: 22,
    ExploreTab.unclaimed: 45,
    ExploreTab.saved: 27,
  };

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final tab in ExploreTab.values) ...[
          if (tab != ExploreTab.values.first) const SizedBox(width: 8),
          Expanded(
            flex: _flex[tab]!,
            child: ExplorePill(
              label: switch (counts[tab]) {
                final count? => '${_labels[tab]} · $count',
                null => _labels[tab]!,
              },
              selected: tab == selected,
              onTap: () => onSelected(tab),
            ),
          ),
        ],
      ],
    );
  }
}
