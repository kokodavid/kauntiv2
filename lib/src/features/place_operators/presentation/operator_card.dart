import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/design/app_type_scale.dart';
import '../../../design/app_colors.dart';
import '../domain/operator_contact.dart';
import '../domain/place_operator.dart';
import 'operator_service_tile.dart';

/// Which contact button was tapped.
enum OperatorContactKind { whatsapp, call, web }

typedef OperatorContactTap =
    void Function(
      PlaceOperator operator,
      OperatorContactKind kind,
      Uri uri, {
      OperatorService? service,
    });

/// One operator: who they are, the services they offer here, and how to
/// reach them. Kaunti47 lists operators; it doesn't take bookings or money.
class OperatorCard extends StatelessWidget {
  const OperatorCard({super.key, required this.operator, required this.onTap});

  final PlaceOperator operator;
  final OperatorContactTap onTap;

  /// A service row; "Ask about this" opens a chat that names the service.
  Widget _tile(OperatorService service) {
    final ask = OperatorContact.whatsapp(
      operator.whatsapp,
      'Hi ${operator.name}, I found "${service.title}" on Kaunti47 and would '
      'like to know more.',
    );
    return OperatorServiceTile(
      service: service,
      onAsk: ask == null
          ? null
          : () => onTap(
              operator,
              OperatorContactKind.whatsapp,
              ask,
              service: service,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final whatsapp = OperatorContact.whatsapp(
      operator.whatsapp,
      'Hi ${operator.name}, I found you on Kaunti47 and would like to know more.',
    );
    final call = OperatorContact.call(operator.phone);
    final web = OperatorContact.website(operator.website);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(operator: operator),
          if (operator.description != null) ...[
            const SizedBox(height: 8),
            Text(
              operator.description!,
              style: const TextStyle(
                fontFamily: AppTypeScale.family,
                fontSize: AppTypeScale.bodySize,
                color: AppColors.headingText,
              ),
            ),
          ],
          for (final service in operator.services)
            _tile(service),
          if (whatsapp != null || call != null || web != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (whatsapp != null)
                  _ContactButton(
                    label: 'WhatsApp',
                    icon: Icons.chat_bubble_outline,
                    onPressed: () => onTap(
                      operator,
                      OperatorContactKind.whatsapp,
                      whatsapp,
                    ),
                  ),
                if (call != null)
                  _ContactButton(
                    label: 'Call',
                    icon: Icons.call_outlined,
                    onPressed: () =>
                        onTap(operator, OperatorContactKind.call, call),
                  ),
                if (web != null)
                  _ContactButton(
                    label: 'Website',
                    icon: Icons.language,
                    onPressed: () =>
                        onTap(operator, OperatorContactKind.web, web),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.operator});

  final PlaceOperator operator;

  @override
  Widget build(BuildContext context) {
    final logo = operator.logoUrl;
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 40,
            height: 40,
            child: logo == null
                ? const ColoredBox(
                    color: AppColors.secondaryFill,
                    child: Icon(
                      Icons.storefront_outlined,
                      size: 20,
                      color: AppColors.mutedForeground,
                    ),
                  )
                : CachedNetworkImage(
                    imageUrl: logo,
                    fit: BoxFit.cover,
                    errorWidget: (_, _, _) =>
                        const ColoredBox(color: AppColors.secondaryFill),
                  ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                operator.name,
                style: const TextStyle(
                  fontFamily: AppTypeScale.family,
                  fontSize: AppTypeScale.cardTitleSize,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              Text(
                operator.licensed
                    ? '${operator.kindLabel} · Licensed'
                    : operator.kindLabel,
                style: const TextStyle(
                  fontFamily: AppTypeScale.family,
                  fontSize: AppTypeScale.smallSize,
                  color: AppColors.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ContactButton extends StatelessWidget {
  const _ContactButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.accent,
        side: const BorderSide(color: AppColors.cardBorder),
        minimumSize: const Size(0, 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}
