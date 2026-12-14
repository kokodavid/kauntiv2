part of 'passport_share_card.dart';

/// Passport style: the Traveller card's paper look, stretched to a Story.
class _PaperCard extends StatelessWidget {
  const _PaperCard({
    required this.book,
    required this.username,
    required this.name,
    required this.showArt,
    required this.rankLabel,
    required this.compact,
  });

  final PassportBook book;

  /// Null when the traveller turned it off.
  final String? username;
  final String? name;
  final bool showArt;

  /// "RANK IV" in place of "MY PASSPORT"; null keeps "MY PASSPORT".
  final String? rankLabel;

  /// The Feed (4:5) layout: smaller map, tighter gaps.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final latest = book.latestStamp;
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFEAF3FC), Color(0xFFF4F8FC), Color(0xFFF8F1EA)],
            ),
          ),
        ),
        if (showArt)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 340,
            // Fades in from nothing at the top so the art never cuts off
            // in a hard line behind the map.
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x00000000), Color(0xFF000000)],
                stops: [0, 0.38],
              ).createShader(bounds),
              child: Image.asset(
                PassportTravellerCard.artAsset,
                fit: BoxFit.cover,
                alignment: const Alignment(0, 0.44),
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
        // A soft wash keeps the text readable over the fine line work.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xB3FFFFFF), Color(0x4DFFFFFF), Color(0x00FFFFFF)],
              stops: [0, 0.55, 1],
            ),
          ),
        ),
        Padding(
          padding: compact
              ? PassportShareCard.feedPadding
              : PassportShareCard.padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppShareWatermark(
                    textStyle: passportText(15, weight: FontWeight.w700),
                  ),
                  const Spacer(),
                  // The rank takes the label's place when there is one.
                  _Pill(onPhoto: false, text: rankLabel ?? 'MY PASSPORT'),
                ],
              ),
              SizedBox(height: compact ? 10 : 22),
              _Holder(name: name, firstStampAt: book.firstStampAt),
              SizedBox(height: compact ? 10 : 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Count(book: book, compact: compact),
                          SizedBox(height: compact ? 6 : 10),
                          _Legend(book: book, dense: compact),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: compact ? 132 : 167,
                    height: compact ? 150 : 190,
                    child: PassportKenyaMap(levels: _levels(book)),
                  ),
                ],
              ),
              SizedBox(height: compact ? 10 : 14),
              PassportLevelBar(levels: book.barLevels),
              const Spacer(),
              if (latest != null) ...[
                _LatestStamp(county: latest),
                SizedBox(height: compact ? 6 : 8),
              ],
              _Footer(username: username, onPhoto: false),
            ],
          ),
        ),
      ],
    );
  }
}

Map<int, PassportLevel> _levels(PassportBook book) => {
  for (final county in book.counties) county.code: county.level,
};

/// TRAVELLER, the name (when shown) and the first stamp date.
class _Holder extends StatelessWidget {
  const _Holder({required this.name, required this.firstStampAt});

  final String? name;
  final DateTime? firstStampAt;

  @override
  Widget build(BuildContext context) {
    final first = firstStampAt == null
        ? null
        : 'First stamp ${passportDate(firstStampAt!)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'TRAVELLER',
          style: passportText(
            10.5,
            weight: FontWeight.w600,
            color: PassportInk.tertiary,
            letterSpacing: 1.4,
          ),
        ),
        if (name != null) ...[
          const SizedBox(height: 5),
          Text(
            name!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: passportText(
              25,
              weight: FontWeight.w700,
              height: 1.12,
              letterSpacing: -0.3,
            ),
          ),
        ],
        if (first != null) ...[
          const SizedBox(height: 5),
          Text(first, style: passportText(13, color: PassportInk.secondary)),
        ],
      ],
    );
  }
}

/// "11 / 47" and COUNTIES EXPLORED.
class _Count extends StatelessWidget {
  const _Count({required this.book, this.compact = false});

  final PassportBook book;
  final bool compact;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text.rich(
        TextSpan(
          text: '${book.claimedCount}',
          style: passportText(
            compact ? 48 : 60,
            weight: FontWeight.w800,
            color: AppColors.accent,
            height: 1,
            letterSpacing: -1.5,
          ),
          children: [
            TextSpan(
              text: ' / ${book.total}',
              style: passportText(
                24,
                weight: FontWeight.w500,
                color: PassportInk.tertiary,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'COUNTIES EXPLORED',
        style: passportText(
          10,
          weight: FontWeight.w600,
          color: PassportInk.tertiary,
          letterSpacing: 1.2,
        ),
      ),
    ],
  );
}
