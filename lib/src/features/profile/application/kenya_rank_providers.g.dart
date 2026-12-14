// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'kenya_rank_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(kenyaRankRepository)
const kenyaRankRepositoryProvider = KenyaRankRepositoryProvider._();

final class KenyaRankRepositoryProvider
    extends
        $FunctionalProvider<
          KenyaRankRepository?,
          KenyaRankRepository?,
          KenyaRankRepository?
        >
    with $Provider<KenyaRankRepository?> {
  const KenyaRankRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'kenyaRankRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$kenyaRankRepositoryHash();

  @$internal
  @override
  $ProviderElement<KenyaRankRepository?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  KenyaRankRepository? create(Ref ref) {
    return kenyaRankRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(KenyaRankRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<KenyaRankRepository?>(value),
    );
  }
}

String _$kenyaRankRepositoryHash() =>
    r'17e0bc839307e2c16a07353e0bca7f7945ca3e50';

/// The signed-in account's Kenya rank, or null when none should show.
/// A failed or offline load also gives null: the chip is a bonus, so it
/// simply stays hidden rather than showing an error.

@ProviderFor(kenyaRank)
const kenyaRankProvider = KenyaRankProvider._();

/// The signed-in account's Kenya rank, or null when none should show.
/// A failed or offline load also gives null: the chip is a bonus, so it
/// simply stays hidden rather than showing an error.

final class KenyaRankProvider
    extends $FunctionalProvider<AsyncValue<int?>, int?, FutureOr<int?>>
    with $FutureModifier<int?>, $FutureProvider<int?> {
  /// The signed-in account's Kenya rank, or null when none should show.
  /// A failed or offline load also gives null: the chip is a bonus, so it
  /// simply stays hidden rather than showing an error.
  const KenyaRankProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'kenyaRankProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$kenyaRankHash();

  @$internal
  @override
  $FutureProviderElement<int?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<int?> create(Ref ref) {
    return kenyaRank(ref);
  }
}

String _$kenyaRankHash() => r'169ec64ef59d03d14536d04c9d60dd234dd4c7ac';
