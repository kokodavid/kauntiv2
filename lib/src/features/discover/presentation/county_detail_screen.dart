import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';
import '../application/discover_detail_actions.dart';
import '../domain/county_detail.dart';
import 'county_detail_body.dart';
import 'detail_async_body.dart';
import 'explore_place_row.dart';

/// County Detail (v2 Figma node 235:7261, ported from v1): photo carousel
/// with back button, centred county name and the traveller's status chip;
/// title, stats and the county shape; a short blurb; a Governor /
/// Headquarters / Source card; and "Places to See".
class CountyDetailScreen extends StatelessWidget {
  const CountyDetailScreen({
    super.key,
    required this.countyCode,
    required this.actions,
    this.onOpenPlace,
    this.operators,
    this.suggestionEntry,
  });

  final int countyCode;
  final DiscoverDetailActions actions;

  /// "Guides and agencies" for this county, supplied from `app/`.
  final Widget Function(BuildContext, int countyCode)? operators;
  final Widget Function(BuildContext, int countyCode)? suggestionEntry;

  /// Place Detail for a tapped place, supplied from `app/` (the
  /// `/place/:id` route). Null leaves the cards inert.
  final OpenExplorePlace? onOpenPlace;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: SafeArea(
        child: DetailAsyncBody<CountyDetailData>(
          load: () => actions.countyDetail(countyCode),
          builder: (context, data) => CountyDetailBody(
            data: data,
            actions: actions,
            onOpenPlace: onOpenPlace,
            operators: operators,
            suggestionEntry: suggestionEntry,
          ),
        ),
      ),
    );
  }
}
