import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/design/app_type_scale.dart';
import '../../../design/app_colors.dart';
import '../domain/place_operator.dart';

/// One service inside an operator's card: cover photo, title, a line of
/// summary, then duration, price and what's included. "Ask about this" opens
/// a chat about that service when the operator has WhatsApp.
class OperatorServiceTile extends StatelessWidget {
  const OperatorServiceTile({super.key, required this.service, this.onAsk});

  final OperatorService service;
  final VoidCallback? onAsk;

  static const _meta = TextStyle(
    fontFamily: AppTypeScale.family,
    fontSize: AppTypeScale.smallSize,
    color: AppColors.mutedForeground,
  );

  @override
  Widget build(BuildContext context) {
    final cover = service.coverImageUrl;
    final facts = [
      service.typeLabel,
      if (service.durationText != null) service.durationText!,
      service.priceLabel,
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (cover != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: CachedNetworkImage(
                imageUrl: cover,
                width: 64,
                height: 64,
                fit: BoxFit.cover,
                errorWidget: (_, _, _) => const SizedBox(width: 64, height: 64),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service.title,
                  style: const TextStyle(
                    fontFamily: AppTypeScale.family,
                    fontSize: AppTypeScale.itemTitleSize,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                if (service.summary != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    service.summary!,
                    style: const TextStyle(
                      fontFamily: AppTypeScale.family,
                      fontSize: AppTypeScale.bodySize,
                      color: AppColors.headingText,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(facts, style: _meta),
                if (service.includes.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Includes ${service.includes.take(4).join(', ')}',
                    style: _meta,
                  ),
                ],
                if (onAsk != null)
                  TextButton(
                    onPressed: onAsk,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.accent,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 36),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Ask about this'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
