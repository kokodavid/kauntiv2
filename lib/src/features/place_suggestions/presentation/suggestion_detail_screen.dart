import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/app_type_scale.dart';
import '../../../core/domain/place_type.dart';
import '../../../core/services/app_external_links.dart';
import '../../../design/app_colors.dart';
import '../application/place_suggestions_providers.dart';
import '../domain/place_suggestion.dart';
import 'suggestion_actions.dart';
import 'suggestion_app_bar.dart';
import 'suggestion_format.dart';
import 'suggestion_gallery.dart';

/// Everything the user submitted, where it stands, and what they can do next.
class SuggestionDetailScreen extends ConsumerStatefulWidget {
  const SuggestionDetailScreen({
    super.key,
    required this.row,
    required this.owner,
    required this.onOpenPlace,
  });
  final PlaceSuggestion row;
  final String owner;
  final ValueChanged<String> onOpenPlace;
  @override
  ConsumerState<SuggestionDetailScreen> createState() => _DetailState();
}

class _DetailState extends ConsumerState<SuggestionDetailScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.row.unseen) unawaited(_markSeen());
  }

  /// Opening a decided suggestion is what reading it means.
  Future<void> _markSeen() async {
    try {
      await ref
          .read(placeSuggestionsRepositoryProvider)
          ?.manage(widget.row.id, 'seen');
      ref.invalidate(mySuggestionsProvider(widget.owner));
    } on Object {
      // Stays unread; it will be marked next time.
    }
  }

  bool get _hasActions =>
      widget.row.placeId != null ||
      widget.row.canWithdraw ||
      widget.row.status == 'rejected';

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final reviewed = row.reviewedAt;
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      appBar: suggestionAppBar(context, 'Your suggestion'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          SuggestionGallery(row: row),
          const SizedBox(height: 16),
          Row(
            spacing: 10,
            children: [
              Expanded(child: Text(row.name, style: AppTypeScale.cardTitle)),
              SuggestionStatusPill(row: row),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            row.reason ?? row.statusHint,
            style: AppTypeScale.body.copyWith(height: 1.45),
          ),
          const SizedBox(height: 20),
          _Card(
            title: 'Progress',
            rows: [
              (
                'Sent',
                row.createdAt == null ? '' : suggestionDate(row.createdAt!),
              ),
              if (row.status == 'pending') ('Review', 'In the queue'),
              if (row.status == 'needs_location')
                ('Review', 'Checking the location'),
              if (reviewed != null && row.status == 'approved')
                ('Published', suggestionDate(reviewed)),
              if (reviewed != null && row.status == 'rejected')
                ('Decided', suggestionDate(reviewed)),
            ],
          ),
          const SizedBox(height: 12),
          _Card(
            title: 'What you sent',
            rows: [
              ('County', row.countyName),
              if (row.type != null) ('Type', PlaceType.of(row.type!).label),
              ('Photos', '${row.photoCount}'),
              if (row.note != null) ('Your note', row.note!),
              if (row.locationHelp != null)
                ('How to find it', row.locationHelp!),
            ],
            footer: row.mapLink == null
                ? null
                : TextButton.icon(
                    onPressed: () => unawaited(
                      AppExternalLinks.open(Uri.parse(row.mapLink!)),
                    ),
                    icon: const Icon(Icons.place_outlined, size: 18),
                    label: const Text('Open the map link you shared'),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: _hasActions
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: SuggestionActions(
                  row: row,
                  owner: widget.owner,
                  onOpenPlace: widget.onOpenPlace,
                  onChanged: () => Navigator.of(context).maybePop(),
                ),
              ),
            )
          : null,
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.rows, this.footer});
  final String title;
  final List<(String, String)> rows;
  final Widget? footer;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(title.toUpperCase(), style: AppTypeScale.sectionLabel),
          for (final (label, value) in rows)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 110,
                  child: Text(
                    label,
                    style: AppTypeScale.body.copyWith(
                      color: AppColors.mutedForeground,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    value,
                    style: AppTypeScale.body.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ?footer,
        ],
      ),
    );
  }
}
