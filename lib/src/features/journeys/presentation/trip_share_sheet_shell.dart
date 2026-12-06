part of 'trip_share_sheet.dart';

/// A Feed/Story preview sheet for sharing a Trip (Claude-Design "Share
/// Sheet 3a" reference): a fixed-height preview (so the photo strip and
/// Share button always have room below it regardless of shape), the
/// Trip's own synced photos as a tappable strip - "From phone" at the
/// end opens the system picker for anything else - and Save/Share
/// actions side by side. Opened from the Replay screen's share button.
void showTripShareSheet(
  BuildContext context, {
  required JourneySummary summary,
  required JourneyRoute route,
}) {
  unawaited(
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      barrierColor: AppColors.sheetBarrier,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) =>
          _TripShareSheet(journeyId: summary.id, route: route),
    ),
  );
}

class _TripShareSheet extends ConsumerStatefulWidget {
  const _TripShareSheet({required this.journeyId, required this.route});

  final String journeyId;
  final JourneyRoute route;

  @override
  ConsumerState<_TripShareSheet> createState() => _TripShareSheetState();
}
