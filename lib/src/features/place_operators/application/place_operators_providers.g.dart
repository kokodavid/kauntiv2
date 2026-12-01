// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'place_operators_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Null when the build has no Supabase. Tests override it.

@ProviderFor(placeOperatorsRepository)
const placeOperatorsRepositoryProvider = PlaceOperatorsRepositoryProvider._();

/// Null when the build has no Supabase. Tests override it.

final class PlaceOperatorsRepositoryProvider
    extends
        $FunctionalProvider<
          PlaceOperatorsRepository?,
          PlaceOperatorsRepository?,
          PlaceOperatorsRepository?
        >
    with $Provider<PlaceOperatorsRepository?> {
  /// Null when the build has no Supabase. Tests override it.
  const PlaceOperatorsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'placeOperatorsRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$placeOperatorsRepositoryHash();

  @$internal
  @override
  $ProviderElement<PlaceOperatorsRepository?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PlaceOperatorsRepository? create(Ref ref) {
    return placeOperatorsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaceOperatorsRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlaceOperatorsRepository?>(value),
    );
  }
}

String _$placeOperatorsRepositoryHash() =>
    r'3f1d8a0b6c2e47959a1be5d04c7f2a8e6b1c9d30';

/// Operators offering something at one place. A failed load counts as none,
/// so the section stays hidden rather than showing an error for a listing.

@ProviderFor(placeOperatorsForPlace)
const placeOperatorsForPlaceProvider = PlaceOperatorsForPlaceFamily._();

/// Operators offering something at one place. A failed load counts as none,
/// so the section stays hidden rather than showing an error for a listing.

final class PlaceOperatorsForPlaceProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PlaceOperator>>,
          List<PlaceOperator>,
          FutureOr<List<PlaceOperator>>
        >
    with
        $FutureModifier<List<PlaceOperator>>,
        $FutureProvider<List<PlaceOperator>> {
  /// Operators offering something at one place. A failed load counts as none,
  /// so the section stays hidden rather than showing an error for a listing.
  const PlaceOperatorsForPlaceProvider._({
    required PlaceOperatorsForPlaceFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'placeOperatorsForPlaceProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$placeOperatorsForPlaceHash();

  @override
  String toString() {
    return r'placeOperatorsForPlaceProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<PlaceOperator>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<PlaceOperator>> create(Ref ref) {
    final argument = this.argument as String;
    return placeOperatorsForPlace(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PlaceOperatorsForPlaceProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$placeOperatorsForPlaceHash() =>
    r'7a2c94e1d5b830f6c4a19e7b2d6f08c35e9a1b47';

/// Operators offering something at one place. A failed load counts as none,
/// so the section stays hidden rather than showing an error for a listing.

final class PlaceOperatorsForPlaceFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<PlaceOperator>>, String> {
  const PlaceOperatorsForPlaceFamily._()
    : super(
        retry: null,
        name: r'placeOperatorsForPlaceProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Operators offering something at one place. A failed load counts as none,
  /// so the section stays hidden rather than showing an error for a listing.

  PlaceOperatorsForPlaceProvider call(String placeId) =>
      PlaceOperatorsForPlaceProvider._(argument: placeId, from: this);

  @override
  String toString() => r'placeOperatorsForPlaceProvider';
}

/// Operators offering something anywhere in one county.

@ProviderFor(placeOperatorsForCounty)
const placeOperatorsForCountyProvider = PlaceOperatorsForCountyFamily._();

/// Operators offering something anywhere in one county.

final class PlaceOperatorsForCountyProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PlaceOperator>>,
          List<PlaceOperator>,
          FutureOr<List<PlaceOperator>>
        >
    with
        $FutureModifier<List<PlaceOperator>>,
        $FutureProvider<List<PlaceOperator>> {
  /// Operators offering something anywhere in one county.
  const PlaceOperatorsForCountyProvider._({
    required PlaceOperatorsForCountyFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'placeOperatorsForCountyProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$placeOperatorsForCountyHash();

  @override
  String toString() {
    return r'placeOperatorsForCountyProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<PlaceOperator>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<PlaceOperator>> create(Ref ref) {
    final argument = this.argument as int;
    return placeOperatorsForCounty(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PlaceOperatorsForCountyProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$placeOperatorsForCountyHash() =>
    r'c18e5f7a3b2d4906a7e1f48c9d05b6a2e3f71d08';

/// Operators offering something anywhere in one county.

final class PlaceOperatorsForCountyFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<PlaceOperator>>, int> {
  const PlaceOperatorsForCountyFamily._()
    : super(
        retry: null,
        name: r'placeOperatorsForCountyProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Operators offering something anywhere in one county.

  PlaceOperatorsForCountyProvider call(int countyCode) =>
      PlaceOperatorsForCountyProvider._(argument: countyCode, from: this);

  @override
  String toString() => r'placeOperatorsForCountyProvider';
}
