import 'package:flutter/material.dart';

import '../features/discover/domain/place_detail.dart';
import '../features/place_operators/presentation/place_operators_section.dart';

/// Where Guides and agencies meet the rest of the app. Features don't import
/// each other, so Place Detail's and County Detail's sections are put
/// together here.
abstract final class PlaceOperatorsRoutes {
  /// Place Detail's section, below About.
  static Widget placeSection(BuildContext context, PlaceDetailData place) =>
      PlaceOperatorsSection.place(placeId: place.id);

  /// County Detail's section, above the places list.
  static Widget countySection(BuildContext context, int countyCode) =>
      PlaceOperatorsSection.county(countyCode: countyCode);
}
