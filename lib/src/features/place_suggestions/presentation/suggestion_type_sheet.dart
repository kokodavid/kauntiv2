import 'package:flutter/material.dart';

import '../../../core/design/app_type_scale.dart';
import '../../../core/domain/place_type.dart';
import '../../../design/app_colors.dart';
import 'suggestion_controls.dart';

/// Heading a place type is listed under, from its map family.
String suggestionTypeGroup(PlaceType type) => switch (type.family) {
  PlaceTypeFamily.nature => 'Nature',
  PlaceTypeFamily.water => 'Water',
  PlaceTypeFamily.coast => 'Coast',
  PlaceTypeFamily.wildlife => 'Wildlife',
  PlaceTypeFamily.heritage ||
  PlaceTypeFamily.museum ||
  PlaceTypeFamily.culture => 'Heritage and culture',
  PlaceTypeFamily.food || PlaceTypeFamily.stay => 'Food and stay',
  PlaceTypeFamily.other => 'Other',
};

/// Opens the type picker; resolves to the chosen key, or null if dismissed.
Future<String?> showSuggestionTypeSheet(
  BuildContext context, {
  required String selected,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: AppColors.pageBackground,
  builder: (context) => _TypeSheet(selected: selected),
);

class _TypeSheet extends StatefulWidget {
  const _TypeSheet({required this.selected});
  final String selected;
  @override
  State<_TypeSheet> createState() => _TypeSheetState();
}

class _TypeSheetState extends State<_TypeSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final groups = <String, List<PlaceType>>{};
    for (final type in PlaceType.all) {
      if (query.isNotEmpty && !type.label.toLowerCase().contains(query)) {
        continue;
      }
      groups.putIfAbsent(suggestionTypeGroup(type), () => []).add(type);
    }
    final height = MediaQuery.sizeOf(context).height * 0.8;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: height,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  const Text('Place type', style: AppTypeScale.sectionTitle),
                  TextField(
                    decoration: suggestionInput('Search types').copyWith(
                      prefixIcon: const Icon(Icons.search, size: 20),
                    ),
                    textInputAction: TextInputAction.search,
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ],
              ),
            ),
            Expanded(
              child: groups.isEmpty
                  ? Center(
                      child: Text(
                        'No types match "${_query.trim()}"',
                        style: AppTypeScale.body.copyWith(
                          color: AppColors.mutedForeground,
                        ),
                      ),
                    )
                  : ListView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      children: [
                        for (final entry in groups.entries) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 14, bottom: 6),
                            child: Text(
                              entry.key.toUpperCase(),
                              style: AppTypeScale.sectionLabel,
                            ),
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.cardBorder),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Column(
                                children: [
                                  for (final type in entry.value)
                                    ListTile(
                                      dense: true,
                                      title: Text(
                                        type.label,
                                        style: AppTypeScale.itemTitle,
                                      ),
                                      trailing: type.key == widget.selected
                                          ? const Icon(
                                              Icons.check,
                                              size: 20,
                                              color: AppColors.accent,
                                            )
                                          : null,
                                      onTap: () => Navigator.of(
                                        context,
                                      ).pop(type.key),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
