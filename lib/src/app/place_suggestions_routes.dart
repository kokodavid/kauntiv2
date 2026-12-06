import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/application/auth_providers.dart';
import '../features/place_photos/application/place_photos_providers.dart';
import '../features/place_suggestions/application/place_suggestions_providers.dart';
import '../features/place_suggestions/presentation/my_suggestions_screen.dart';
import '../features/discover/presentation/explore_suggest.dart';
import '../features/place_suggestions/presentation/suggest_place_entry.dart';
import '../features/place_suggestions/presentation/suggest_place_explore.dart';
import '../features/place_suggestions/presentation/suggest_place_screen.dart';
import '../features/profile/presentation/profile_tiles.dart';
import '../features/profile/presentation/username_change_sheet.dart';
import 'app_routes.dart';

abstract final class PlaceSuggestionsRoutes {
  static const suggestPath = '/suggest-place';
  static const minePath = '/my-suggestions';
  static List<RouteBase> routes() => [
    GoRoute(path: minePath, builder: (context, state) => mine(context)),
    GoRoute(
      path: suggestPath,
      builder: (context, state) => suggest(
        context,
        int.tryParse(state.uri.queryParameters['county'] ?? ''),
        state.uri.queryParameters['name'],
      ),
    ),
  ];
  /// What Explore needs to offer suggesting: the header button and the
  /// prompt under an empty search (which carries the typed name over).
  static ExploreSuggest get explore => ExploreSuggest(
    action: (context) =>
        SuggestPlaceAction(onTap: () => open(context, suggestPath)),
    fromSearch: (context, query) => SuggestFromSearch(
      query: query,
      onTap: () => open(
        context,
        '$suggestPath?name=${Uri.encodeQueryComponent(query.trim())}',
      ),
    ),
  );
  static Widget entry(BuildContext context, {int? countyId}) =>
      SuggestPlaceEntry(
        onTap: () => open(
          context,
          '$suggestPath${countyId == null ? '' : '?county=$countyId'}',
        ),
      );

  /// Opens the suggest flow, asking for a username first when the account
  /// still has a generated one. A failed check is not a refusal: the
  /// database enforces the rule itself.
  static Future<void> open(BuildContext context, String path) async {
    final container = ProviderScope.containerOf(context);
    final chosen = await container
        .read(hasChosenUsernameProvider.future)
        .then((value) => value, onError: (_) => true);
    if (!context.mounted) return;
    if (!chosen) {
      final saved = await UsernameChangeSheet.show(
        context,
        isFirstChoice: true,
      );
      if (!saved || !context.mounted) return;
      container.invalidate(hasChosenUsernameProvider);
    }
    unawaited(context.push(path));
  }

  static Widget profileEntry(BuildContext context) => Consumer(
    builder: (context, ref, _) {
      final enabled = ref.watch(placeSuggestionsEnabledProvider);
      if (enabled.isLoading || enabled.value != true) {
        return const SizedBox.shrink();
      }
      final auth = ref.watch(authUserIdProvider);
      final owner = auth.isLoading ? null : auth.value;
      final rows = owner == null
          ? null
          : ref.watch(mySuggestionsProvider(owner));
      final unseen = rows == null || rows.isLoading
          ? 0
          : rows.value?.where((row) => row.unseen).length ?? 0;
      return Padding(
        padding: const EdgeInsets.only(top: 14),
        child: ProfileTile(
          icon: Icons.add_location_alt_outlined,
          title: 'My suggestions',
          subtitle: unseen > 0
              ? '$unseen new review updates'
              : 'Suggest a place and follow its review',
          style: ProfileTileStyle.surface,
          showDot: unseen > 0,
          onTap: () => context.push(minePath),
        ),
      );
    },
  );
  static Widget mine(BuildContext context) => MySuggestionsScreen(
    onOpenPlace: (id) => context.push(AppRoutes.place(id)),
    onSuggest: () => open(context, suggestPath),
  );
  static Widget suggest(
    BuildContext context,
    int? countyId,
    String? name,
  ) => SuggestPlaceScreen(
        countyId: countyId,
        initialName: name,
        onOpenPlace: (id) => context.push(AppRoutes.place(id)),
        onOpenMine: () => context.pushReplacement(minePath),
        onChooseUsername: () async {
          final container = ProviderScope.containerOf(context);
          if (await UsernameChangeSheet.show(context, isFirstChoice: true)) {
            container.invalidate(hasChosenUsernameProvider);
          }
        },
      );
}
