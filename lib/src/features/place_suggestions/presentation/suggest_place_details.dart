import 'package:flutter/material.dart';

import '../../../core/domain/place_type.dart';
import '../../../counties/county_paths.dart';
import '../../../design/app_colors.dart';
import '../../../widgets/county_picker_sheet.dart';
import 'suggest_map_link_card.dart';
import 'suggestion_controls.dart';
import 'suggestion_type_sheet.dart';

/// Step 2: name, type chips, county and optional directions.
class SuggestPlaceDetails extends StatelessWidget {
  const SuggestPlaceDetails({
    super.key,
    required this.name,
    required this.note,
    required this.locationHelp,
    required this.mapLink,
    required this.type,
    required this.county,
    required this.onType,
    required this.onCounty,
    required this.onChanged,
  });
  final TextEditingController name, note, locationHelp, mapLink;
  final String type;
  final int? county;
  final ValueChanged<String> onType;
  final ValueChanged<int?> onCounty;
  final VoidCallback onChanged;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        const SuggestionStepHeader(title: 'About the place'),
        SuggestionLabeled(
          label: 'Name',
          child: TextField(
            controller: name,
            maxLength: 120,
            textCapitalization: TextCapitalization.words,
            style: suggestionFieldStyle,
            decoration: suggestionInput('e.g. Karura Waterfall'),
            onChanged: (_) => onChanged(),
          ),
        ),
        SuggestionLabeled(
          label: 'Type',
          child: _PickerField(
            label: PlaceType.of(type).label,
            placeholder: 'Choose a type',
            semantics: 'Place type',
            onTap: () async {
              final picked = await showSuggestionTypeSheet(
                context,
                selected: type,
              );
              if (picked != null) onType(picked);
            },
          ),
        ),
        SuggestionLabeled(
          label: 'County',
          child: _PickerField(
            label: CountyPaths.byCode[county]?.name,
            placeholder: 'Choose a county',
            semantics: 'County',
            onTap: () async {
              final picked = await CountyPickerSheet.show(
                context,
                selectedCounty: CountyPaths.byCode[county],
                title: 'Search for the county',
              );
              if (picked != null) onCounty(picked.code);
            },
          ),
        ),
        SuggestMapLinkCard(controller: mapLink, onChanged: onChanged),
        SuggestionLabeled(
          label: 'How to find it',
          optional: true,
          child: TextField(
            controller: locationHelp,
            maxLength: 500,
            maxLines: 3,
            style: suggestionFieldStyle,
            decoration: suggestionInput(
              'Nearest town, gate, landmark or a map link',
            ),
          ),
        ),
        SuggestionLabeled(
          label: 'Note for the team',
          optional: true,
          child: TextField(
            controller: note,
            maxLength: 280,
            maxLines: 2,
            style: suggestionFieldStyle,
            decoration: suggestionInput('Anything we should know'),
          ),
        ),
      ],
    );
  }
}

/// Looks and measures exactly like the text fields (it is an InputDecorator),
/// but opens a picker sheet instead of typing.
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.placeholder,
    required this.semantics,
    required this.onTap,
  });
  final String? label;
  final String placeholder, semantics;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$semantics, ${label ?? 'not chosen'}',
    excludeSemantics: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: InputDecorator(
        isEmpty: label == null,
        decoration: suggestionInput(placeholder).copyWith(
          suffixIcon: const Icon(
            Icons.keyboard_arrow_down,
            color: AppColors.mutedForeground,
          ),
        ),
        child: label == null ? null : Text(label!, style: suggestionFieldStyle),
      ),
    ),
  );
}
