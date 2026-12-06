import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/roman_numeral.dart';
import '../../../design/app_colors.dart';
import '../application/kenya_rank_providers.dart';

/// "Rank IV": where this person sits on the Kenya board, in Roman numerals.
/// Never shows the size of the board. Nothing at all until they have a rank
/// (under four counties, leaderboards off, offline or still loading).
class ProfileRankChip extends ConsumerWidget {
  const ProfileRankChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rank = ref.watch(kenyaRankProvider).value;
    final numeral = rank == null ? '' : romanNumeral(rank);
    if (numeral.isEmpty) return const SizedBox.shrink();
    return Semantics(
      label: 'Rank $rank in Kenya',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          'Rank $numeral',
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
