// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vod_pgc.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The cinema's catalogues, cached per season type.
///
/// A catalogue is cursored rather than paged: each answer names the cursor
/// the next one asks with, and the walk ends when the catalogue says so or
/// when a cursor repeats (a catalogue cannot be walked in place).

@ProviderFor(VodPgcController)
final vodPgcProvider = VodPgcControllerProvider._();

/// The cinema's catalogues, cached per season type.
///
/// A catalogue is cursored rather than paged: each answer names the cursor
/// the next one asks with, and the walk ends when the catalogue says so or
/// when a cursor repeats (a catalogue cannot be walked in place).
final class VodPgcControllerProvider
    extends $NotifierProvider<VodPgcController, Map<int, VodSeasonFeedState>> {
  /// The cinema's catalogues, cached per season type.
  ///
  /// A catalogue is cursored rather than paged: each answer names the cursor
  /// the next one asks with, and the walk ends when the catalogue says so or
  /// when a cursor repeats (a catalogue cannot be walked in place).
  VodPgcControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodPgcProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodPgcControllerHash();

  @$internal
  @override
  VodPgcController create() => VodPgcController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<int, VodSeasonFeedState> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<int, VodSeasonFeedState>>(value),
    );
  }
}

String _$vodPgcControllerHash() => r'a3a4c1ab85124b2b5bf5cf11a1d0c95c6eafc71f';

/// The cinema's catalogues, cached per season type.
///
/// A catalogue is cursored rather than paged: each answer names the cursor
/// the next one asks with, and the walk ends when the catalogue says so or
/// when a cursor repeats (a catalogue cannot be walked in place).

abstract class _$VodPgcController
    extends $Notifier<Map<int, VodSeasonFeedState>> {
  Map<int, VodSeasonFeedState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<Map<int, VodSeasonFeedState>, Map<int, VodSeasonFeedState>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                Map<int, VodSeasonFeedState>,
                Map<int, VodSeasonFeedState>
              >,
              Map<int, VodSeasonFeedState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// One season's page: blurb, episodes and whether the viewer follows it.

@ProviderFor(vodSeasonDetail)
final vodSeasonDetailProvider = VodSeasonDetailFamily._();

/// One season's page: blurb, episodes and whether the viewer follows it.

final class VodSeasonDetailProvider
    extends
        $FunctionalProvider<
          AsyncValue<VodSeasonDetail>,
          VodSeasonDetail,
          FutureOr<VodSeasonDetail>
        >
    with $FutureModifier<VodSeasonDetail>, $FutureProvider<VodSeasonDetail> {
  /// One season's page: blurb, episodes and whether the viewer follows it.
  VodSeasonDetailProvider._({
    required VodSeasonDetailFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'vodSeasonDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$vodSeasonDetailHash();

  @override
  String toString() {
    return r'vodSeasonDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<VodSeasonDetail> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<VodSeasonDetail> create(Ref ref) {
    final argument = this.argument as int;
    return vodSeasonDetail(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is VodSeasonDetailProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vodSeasonDetailHash() => r'689c44b99b33bd5cf2ceb71ef85d2d98574824da';

/// One season's page: blurb, episodes and whether the viewer follows it.

final class VodSeasonDetailFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<VodSeasonDetail>, int> {
  VodSeasonDetailFamily._()
    : super(
        retry: null,
        name: r'vodSeasonDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One season's page: blurb, episodes and whether the viewer follows it.

  VodSeasonDetailProvider call(int seasonId) =>
      VodSeasonDetailProvider._(argument: seasonId, from: this);

  @override
  String toString() => r'vodSeasonDetailProvider';
}
