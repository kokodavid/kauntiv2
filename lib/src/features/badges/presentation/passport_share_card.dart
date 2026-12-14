import 'package:flutter/material.dart';

import '../../../core/domain/roman_numeral.dart';
import '../../../core/widgets/app_share_watermark.dart';
import '../../../design/app_colors.dart';
import '../domain/passport_book.dart';
import '../domain/passport_county.dart';
import '../domain/passport_level.dart';
import 'passport_dates.dart';
import 'passport_kenya_map.dart';
import 'passport_level_bar.dart';
import 'passport_medallion.dart';
import 'passport_palette.dart';
import 'passport_stamp_art.dart';
import 'passport_text.dart';
import 'passport_traveller_card.dart';

part 'passport_share_card_bits.dart';
part 'passport_share_card_paper.dart';
part 'passport_share_card_photo.dart';

/// The two looks a Passport share image comes in.
enum PassportShareStyle {
  /// The paper look of the Traveller card, with the mountain line art.
  passport,

  /// The map and count over a photo the traveller picked.
  photo,
}

/// The shareable Passport image (Claude-Design "Passport Share Card"):
/// the traveller, the count, a legend, the Kenya map, the 47-segment bar
/// and the latest stamp. Story (9:16) or Feed (4:5) size,
/// chosen by [width] and [height]; the Feed one is a tighter layout.
///
/// The @username sits small in the bottom corner, beside kaunti47.com, so
/// a shared Passport points back to its owner without taking room;
/// [showUsername] turns it off. [showName] hides the display name.
///
/// Pure layout from resolved data; rasterizing it is `captureShareCard`'s
/// job. Lays out at its logical [width] x [height] only.
class PassportShareCard extends StatelessWidget {
  const PassportShareCard({
    super.key,
    required this.style,
    required this.book,
    required this.username,
    this.holderName,
    this.showName = true,
    this.showUsername = true,
    this.showArt = true,
    this.photo,
    this.rank,
    this.width = 360,
    this.height = 640,
  });

  final PassportShareStyle style;
  final PassportBook book;

  /// The handle without the "@".
  final String username;
  final String? holderName;
  final bool showName;
  final bool showUsername;

  /// Passport style only: the mountain line art along the bottom.
  final bool showArt;

  /// Photo style only; null draws a plain dark background.
  final ImageProvider? photo;

  /// The traveller's Kenya rank, drawn as a "RANK IV" label in place of
  /// "MY PASSPORT"; null keeps "MY PASSPORT".
  final int? rank;
  final double width;
  final double height;

  /// Stories safe zone: clear of the strips where Instagram and WhatsApp
  /// draw their own UI (same as the Trip share card).
  static const padding = EdgeInsets.fromLTRB(20, 72, 20, 104);

  /// The Feed (4:5) card has no such strips, so it spends the room on
  /// content instead.
  static const feedPadding = EdgeInsets.fromLTRB(20, 18, 20, 16);

  /// True for the shorter Feed shape, which draws a tighter layout.
  bool get compact => height < 560;

  /// The name to draw, or null when it's hidden or empty.
  String? get _name {
    final name = holderName?.trim();
    return showName && name != null && name.isNotEmpty ? name : null;
  }

  /// "RANK IV", or null when there is no rank to show.
  String? get _rankLabel {
    final value = rank;
    if (value == null) return null;
    final numeral = romanNumeral(value);
    return numeral.isEmpty ? null : 'RANK $numeral';
  }

  /// The handle to draw in the corner, or null when it's turned off.
  String? get _username => showUsername ? username : null;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: ClipRect(
      child: switch (style) {
        PassportShareStyle.passport => _PaperCard(
          book: book,
          username: _username,
          name: _name,
          showArt: showArt,
          rankLabel: _rankLabel,
          compact: compact,
        ),
        PassportShareStyle.photo => _PhotoCard(
          book: book,
          username: _username,
          name: _name,
          photo: photo,
          rankLabel: _rankLabel,
          compact: compact,
        ),
      },
    ),
  );
}
