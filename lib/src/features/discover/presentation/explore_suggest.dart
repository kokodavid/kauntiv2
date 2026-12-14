import 'package:flutter/widgets.dart';

/// How Explore offers "suggest a place" without knowing about that feature:
/// a header action, and a prompt under a search that found nothing.
class ExploreSuggest {
  const ExploreSuggest({required this.action, required this.fromSearch});
  final WidgetBuilder action;
  final Widget Function(BuildContext context, String query) fromSearch;
}
