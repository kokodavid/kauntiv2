import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/app_type_scale.dart';
import '../../../core/services/app_external_links.dart';
import '../../../design/app_colors.dart';
import '../application/place_operators_providers.dart';
import '../domain/place_operator.dart';
import 'operator_card.dart';

/// "Guides and agencies" on Place Detail and County Detail: verified
/// operators and what they offer here. It draws nothing while loading, when
/// there is none, or when the dashboard has the feature off, so the page
/// never jumps or shows an empty heading.
class PlaceOperatorsSection extends ConsumerWidget {
  const PlaceOperatorsSection.place({super.key, required String placeId})
    : _placeId = placeId,
      _countyCode = null;

  const PlaceOperatorsSection.county({super.key, required int countyCode})
    : _placeId = null,
      _countyCode = countyCode;

  final String? _placeId;
  final int? _countyCode;

  String get _surface => _placeId != null ? 'place' : 'county';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final placeId = _placeId;
    final operators = placeId != null
        ? ref.watch(placeOperatorsForPlaceProvider(placeId))
        : ref.watch(placeOperatorsForCountyProvider(_countyCode!));
    final list = operators.value ?? const <PlaceOperator>[];
    if (list.isEmpty) return const SizedBox.shrink();

    void onTap(
      PlaceOperator operator,
      OperatorContactKind kind,
      Uri uri, {
      OperatorService? service,
    }) {
      unawaited(
        ref
            .read(placeOperatorsRepositoryProvider)
            ?.logTap(
              operatorId: operator.id,
              serviceId: service?.id,
              kind: kind.name,
              surface: _surface,
            ),
      );
      unawaited(AppExternalLinks.open(uri));
    }

    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Guides and agencies',
            style: AppTypeScale.sectionTitle.copyWith(
              fontSize: AppTypeScale.cardTitleSize,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Listings from verified operators. Contact them directly to '
            'book: Kaunti47 does not take bookings or payments.',
            style: TextStyle(
              fontFamily: AppTypeScale.family,
              fontSize: AppTypeScale.smallSize,
              color: AppColors.mutedForeground,
            ),
          ),
          const SizedBox(height: 12),
          for (final operator in list)
            OperatorCard(operator: operator, onTap: onTap),
        ],
      ),
    );
  }
}
