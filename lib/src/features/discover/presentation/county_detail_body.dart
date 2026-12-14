import 'package:flutter/material.dart';

import '../../../core/domain/place_type.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../design/app_text_styles.dart';
import '../application/discover_detail_actions.dart';
import '../domain/county_detail.dart';
import '../domain/county_safety_feed.dart';
import 'county_detail_title_row.dart';
import 'county_news_gate.dart';
import 'county_place_filters.dart';
import 'county_safety_alert_banner.dart';
import 'county_safety_section.dart';
import 'detail_photo_carousel.dart';
import 'detail_widgets.dart';
import 'explore_ad_slot.dart';
import 'explore_place_row.dart';
import 'place_photo_card.dart';

class CountyDetailBody extends StatefulWidget {
  const CountyDetailBody({
    super.key,
    required this.data,
    required this.actions,
    this.onOpenPlace,
    this.operators,
    this.suggestionEntry,
  });

  final CountyDetailData data;
  final DiscoverDetailActions actions;
  final OpenExplorePlace? onOpenPlace;
  final Widget Function(BuildContext, int countyCode)? operators;
  final Widget Function(BuildContext, int countyCode)? suggestionEntry;

  @override
  State<CountyDetailBody> createState() => CountyDetailBodyState();
}

class CountyDetailBodyState extends State<CountyDetailBody> {
  /// The place filter; null is All.
  PlaceType? _category;

  /// Saves made here, so a card filtered out and back shows its latest
  /// state rather than the loaded one.
  final Map<String, bool> _saved = {};

  late Future<bool> _countyNewsEnabled = widget.actions.isCountyNewsEnabled();
  Future<CountySafetyFeed>? _safetyFeed;

  Future<CountySafetyFeed> _loadSafetyFeed() => widget.actions.countySafetyFeed(
    countyName: widget.data.county.name,
    now: DateTime.now(),
  );

  Future<CountySafetyFeed> _getSafetyFeed() =>
      _safetyFeed ??= _loadSafetyFeed();

  @override
  void didUpdateWidget(covariant CountyDetailBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.county.name != widget.data.county.name) {
      _countyNewsEnabled = widget.actions.isCountyNewsEnabled();
      _safetyFeed = null;
      _category = null;
      _saved.clear();
    }
  }

  void _retrySafetyFeed() => setState(() => _safetyFeed = _loadSafetyFeed());

  CountyDetailPlace _withSaved(CountyDetailPlace place) => CountyDetailPlace(
    id: place.id,
    title: place.title,
    description: place.description,
    category: place.category,
    saved: _saved[place.id] ?? place.saved,
    thumbnailUrl: place.thumbnailUrl,
  );

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final actions = widget.actions;
    final category = _category;
    final places = category == null
        ? data.places
        : [
            for (final place in data.places)
              if (place.category == category) place,
          ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(7, 8, 7, 32),
      children: [
        AspectRatio(
          aspectRatio: 382 / 528,
          child: DetailPhotoCarousel(
            images: data.slideshowImages,
            overlay: _CountyPhotoChrome(
              title: data.county.name,
              statusLabel: data.personalStatusLabel,
            ),
          ),
        ),
        CountyNewsGate(
          enabled: _countyNewsEnabled,
          builder: (_) => Padding(
            padding: const EdgeInsets.fromLTRB(9, 8, 9, 0),
            child: CountySafetyAlertBanner(
              countyName: data.county.name,
              countySlug: data.county.slug,
              feed: _getSafetyFeed(),
              actions: actions,
            ),
          ),
        ),
        const SizedBox(height: 19),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CountyDetailTitleRow(data: data),
              const SizedBox(height: 20),
              Text(data.aboutBlurb, style: AppTextStyles.detailBody),
              const SizedBox(height: 11),
              DetailFactCard(
                facts: [
                  ('Governor', data.quickFacts.governorName),
                  ('Headquarters', data.quickFacts.headquarters),
                  ('Source', 'Kaunti47'),
                ],
              ),
              const SizedBox(height: 11),
              CountyNewsGate(
                enabled: _countyNewsEnabled,
                builder: (_) => CountySafetySection(
                  countyName: data.county.name,
                  countySlug: data.county.slug,
                  feed: _getSafetyFeed(),
                  actions: actions,
                  onRetry: _retrySafetyFeed,
                ),
              ),
              if (widget.operators != null)
                widget.operators!(context, data.county.code),
              if (widget.suggestionEntry != null)
                widget.suggestionEntry!(context, data.county.code),
              const SizedBox(height: 18),
              const ExploreAdSlot(),
              const Text(
                'Places to See',
                style: AppTextStyles.detailSectionTitle,
              ),
              const SizedBox(height: 11),
              const Text(
                'Listings marked AD are paid placements. Places to see are '
                'never paid -- they come from KWS, UNESCO and OpenStreetMap.',
                style: AppTextStyles.detailBody,
              ),
              const SizedBox(height: 9),
              if (data.places.isEmpty)
                Text(
                  'No places on file yet for ${data.county.name}.',
                  style: AppTextStyles.detailBody,
                )
              else ...[
                CountyPlaceFilters(
                  places: data.places,
                  selected: category,
                  onSelected: (next) => setState(() => _category = next),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 292,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: places.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final place = places[index];
                      return SizedBox(
                        width: 284,
                        child: PlacePhotoCard(
                          key: ValueKey(place.id),
                          place: _withSaved(place),
                          onTap: () =>
                              widget.onOpenPlace?.call(context, place.id),
                          onSavedChanged: (saved) async {
                            await actions.setPlaceSaved(
                              countyCode: data.county.code,
                              placeId: place.id,
                              saved: saved,
                            );
                            _saved[place.id] = saved;
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Back button left, county name centred on the whole photo width, status
/// chip right, pinned to the top of the photo.
class _CountyPhotoChrome extends StatelessWidget {
  const _CountyPhotoChrome({required this.title, required this.statusLabel});

  final String title;
  final String statusLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          height: 40,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 56),
                  child: Center(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.detailNavTitle,
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: AppBackButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: DetailStatusChip(label: statusLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
