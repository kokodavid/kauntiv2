// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'place_suggestions_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(placeSuggestionsRepository)
const placeSuggestionsRepositoryProvider =
    PlaceSuggestionsRepositoryProvider._();

final class PlaceSuggestionsRepositoryProvider
    extends
        $FunctionalProvider<
          PlaceSuggestionsRepository?,
          PlaceSuggestionsRepository?,
          PlaceSuggestionsRepository?
        >
    with $Provider<PlaceSuggestionsRepository?> {
  const PlaceSuggestionsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'placeSuggestionsRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$placeSuggestionsRepositoryHash();

  @$internal
  @override
  $ProviderElement<PlaceSuggestionsRepository?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PlaceSuggestionsRepository? create(Ref ref) {
    return placeSuggestionsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaceSuggestionsRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlaceSuggestionsRepository?>(value),
    );
  }
}

String _$placeSuggestionsRepositoryHash() =>
    r'03345751a551c24b132d7bae910f40b970edb643';

@ProviderFor(placeSuggestionsEnabled)
const placeSuggestionsEnabledProvider = PlaceSuggestionsEnabledProvider._();

final class PlaceSuggestionsEnabledProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  const PlaceSuggestionsEnabledProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'placeSuggestionsEnabledProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$placeSuggestionsEnabledHash();

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    return placeSuggestionsEnabled(ref);
  }
}

String _$placeSuggestionsEnabledHash() =>
    r'013342346152c06a660d76a61db6e19df5ad3930';

@ProviderFor(suggestionCounties)
const suggestionCountiesProvider = SuggestionCountiesProvider._();

final class SuggestionCountiesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<({int id, String name})>>,
          List<({int id, String name})>,
          FutureOr<List<({int id, String name})>>
        >
    with
        $FutureModifier<List<({int id, String name})>>,
        $FutureProvider<List<({int id, String name})>> {
  const SuggestionCountiesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'suggestionCountiesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$suggestionCountiesHash();

  @$internal
  @override
  $FutureProviderElement<List<({int id, String name})>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<({int id, String name})>> create(Ref ref) {
    return suggestionCounties(ref);
  }
}

String _$suggestionCountiesHash() =>
    r'83b1fa53e1c426858fa166f43bb1035aba47342c';

@ProviderFor(mySuggestions)
const mySuggestionsProvider = MySuggestionsFamily._();

final class MySuggestionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PlaceSuggestion>>,
          List<PlaceSuggestion>,
          FutureOr<List<PlaceSuggestion>>
        >
    with
        $FutureModifier<List<PlaceSuggestion>>,
        $FutureProvider<List<PlaceSuggestion>> {
  const MySuggestionsProvider._({
    required MySuggestionsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'mySuggestionsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$mySuggestionsHash();

  @override
  String toString() {
    return r'mySuggestionsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<PlaceSuggestion>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<PlaceSuggestion>> create(Ref ref) {
    final argument = this.argument as String;
    return mySuggestions(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MySuggestionsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$mySuggestionsHash() => r'3065f9b40e46b34a1e114a42c8ebd0163104cca6';

final class MySuggestionsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<PlaceSuggestion>>, String> {
  const MySuggestionsFamily._()
    : super(
        retry: null,
        name: r'mySuggestionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  MySuggestionsProvider call(String owner) =>
      MySuggestionsProvider._(argument: owner, from: this);

  @override
  String toString() => r'mySuggestionsProvider';
}

@ProviderFor(SuggestPlaceController)
const suggestPlaceControllerProvider = SuggestPlaceControllerFamily._();

final class SuggestPlaceControllerProvider
    extends $NotifierProvider<SuggestPlaceController, AsyncValue<bool>> {
  const SuggestPlaceControllerProvider._({
    required SuggestPlaceControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'suggestPlaceControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$suggestPlaceControllerHash();

  @override
  String toString() {
    return r'suggestPlaceControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  SuggestPlaceController create() => SuggestPlaceController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<bool> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<bool>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is SuggestPlaceControllerProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$suggestPlaceControllerHash() =>
    r'f7f9809dd586139eb9a0c7a6b9a9ec8286b62b39';

final class SuggestPlaceControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          SuggestPlaceController,
          AsyncValue<bool>,
          AsyncValue<bool>,
          AsyncValue<bool>,
          String
        > {
  const SuggestPlaceControllerFamily._()
    : super(
        retry: null,
        name: r'suggestPlaceControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  SuggestPlaceControllerProvider call(String owner) =>
      SuggestPlaceControllerProvider._(argument: owner, from: this);

  @override
  String toString() => r'suggestPlaceControllerProvider';
}

abstract class _$SuggestPlaceController extends $Notifier<AsyncValue<bool>> {
  late final _$args = ref.$arg as String;
  String get owner => _$args;

  AsyncValue<bool> build(String owner);
  @$mustCallSuper
  @override
  void runBuild() {
    final created = build(_$args);
    final ref = this.ref as $Ref<AsyncValue<bool>, AsyncValue<bool>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<bool>, AsyncValue<bool>>,
              AsyncValue<bool>,
              Object?,
              Object?
            >;
    element.handleValue(ref, created);
  }
}
