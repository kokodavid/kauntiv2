import 'package:flutter/material.dart';

import '../../../core/widgets/app_back_button.dart';
import '../../../design/app_colors.dart';

/// App bar shared by the suggestion screens. Matches Settings: the Align
/// gives the back button loose constraints so it keeps its own 40x40 size
/// instead of stretching to the AppBar's tight leading box.
AppBar suggestionAppBar(
  BuildContext context,
  String title, {
  List<Widget>? actions,
}) => AppBar(
  title: Text(
    title,
    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
  ),
  centerTitle: false,
  titleSpacing: 12,
  backgroundColor: AppColors.pageBackground,
  foregroundColor: AppColors.foreground,
  surfaceTintColor: AppColors.pageBackground,
  elevation: 0,
  leadingWidth: 68,
  leading: Align(
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: const EdgeInsets.only(left: 16),
      child: AppBackButton(onPressed: () => Navigator.of(context).maybePop()),
    ),
  ),
  actions: actions,
);
