// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vod_space_extras.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// One space's dynamics feed, cursored — the same posts the maker's own
/// page lists, read with the viewer's cookies (a guest's ask is refused by
/// the station, and lands as the shelf's failed state with the retry).

@ProviderFor(VodSpaceDynamicsController)
final vodSpaceDynamicsProvider = VodSpaceDynamicsControllerProvider._();

/// One space's dynamics feed, cursored — the same posts the maker's own
/// page lists, read with the viewer's cookies (a guest's ask is refused by
/// the station, and lands as the shelf's failed state with the retry).
final class VodSpaceDynamicsControllerProvider
    extends
        $NotifierProvider<VodSpaceDynamicsController, VodSpaceDynamicsState> {
  /// One space's dynamics feed, cursored — the same posts the maker's own
  /// page lists, read with the viewer's cookies (a guest's ask is refused by
  /// the station, and lands as the shelf's failed state with the retry).
  VodSpaceDynamicsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodSpaceDynamicsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodSpaceDynamicsControllerHash();

  @$internal
  @override
  VodSpaceDynamicsController create() => VodSpaceDynamicsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VodSpaceDynamicsState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VodSpaceDynamicsState>(value),
    );
  }
}

String _$vodSpaceDynamicsControllerHash() =>
    r'64a4311e8078980438d3dcc20496dded6a2d2177';

/// One space's dynamics feed, cursored — the same posts the maker's own
/// page lists, read with the viewer's cookies (a guest's ask is refused by
/// the station, and lands as the shelf's failed state with the retry).

abstract class _$VodSpaceDynamicsController
    extends $Notifier<VodSpaceDynamicsState> {
  VodSpaceDynamicsState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VodSpaceDynamicsState, VodSpaceDynamicsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VodSpaceDynamicsState, VodSpaceDynamicsState>,
              VodSpaceDynamicsState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// One space's public favourite folders and the folder being read. The
/// station answers a guest's folders ask with an empty list rather than a
/// refusal — an empty shelf is the honest reading there, the page's own
/// sign-in invitation rides beside it.

@ProviderFor(VodSpaceFavouritesController)
final vodSpaceFavouritesProvider = VodSpaceFavouritesControllerProvider._();

/// One space's public favourite folders and the folder being read. The
/// station answers a guest's folders ask with an empty list rather than a
/// refusal — an empty shelf is the honest reading there, the page's own
/// sign-in invitation rides beside it.
final class VodSpaceFavouritesControllerProvider
    extends
        $NotifierProvider<
          VodSpaceFavouritesController,
          VodSpaceFavouritesState
        > {
  /// One space's public favourite folders and the folder being read. The
  /// station answers a guest's folders ask with an empty list rather than a
  /// refusal — an empty shelf is the honest reading there, the page's own
  /// sign-in invitation rides beside it.
  VodSpaceFavouritesControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodSpaceFavouritesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodSpaceFavouritesControllerHash();

  @$internal
  @override
  VodSpaceFavouritesController create() => VodSpaceFavouritesController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VodSpaceFavouritesState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VodSpaceFavouritesState>(value),
    );
  }
}

String _$vodSpaceFavouritesControllerHash() =>
    r'f8c8d90f77a459c82d9eace4fbf7f567e37e48b4';

/// One space's public favourite folders and the folder being read. The
/// station answers a guest's folders ask with an empty list rather than a
/// refusal — an empty shelf is the honest reading there, the page's own
/// sign-in invitation rides beside it.

abstract class _$VodSpaceFavouritesController
    extends $Notifier<VodSpaceFavouritesState> {
  VodSpaceFavouritesState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<VodSpaceFavouritesState, VodSpaceFavouritesState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VodSpaceFavouritesState, VodSpaceFavouritesState>,
              VodSpaceFavouritesState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// One space's 追番追剧 shelves — the seasons the maker follows, anime on
/// one side and shows on the other, each its own paged reading. The ask is
/// wbi-signed by the client; a space the station treats as private lands
/// as the shelf's failed state with the retry. Switching kinds never asks
/// again: both first pages are in hand from the open.

@ProviderFor(VodSpaceBangumiController)
final vodSpaceBangumiProvider = VodSpaceBangumiControllerProvider._();

/// One space's 追番追剧 shelves — the seasons the maker follows, anime on
/// one side and shows on the other, each its own paged reading. The ask is
/// wbi-signed by the client; a space the station treats as private lands
/// as the shelf's failed state with the retry. Switching kinds never asks
/// again: both first pages are in hand from the open.
final class VodSpaceBangumiControllerProvider
    extends $NotifierProvider<VodSpaceBangumiController, VodSpaceBangumiState> {
  /// One space's 追番追剧 shelves — the seasons the maker follows, anime on
  /// one side and shows on the other, each its own paged reading. The ask is
  /// wbi-signed by the client; a space the station treats as private lands
  /// as the shelf's failed state with the retry. Switching kinds never asks
  /// again: both first pages are in hand from the open.
  VodSpaceBangumiControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodSpaceBangumiProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodSpaceBangumiControllerHash();

  @$internal
  @override
  VodSpaceBangumiController create() => VodSpaceBangumiController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VodSpaceBangumiState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VodSpaceBangumiState>(value),
    );
  }
}

String _$vodSpaceBangumiControllerHash() =>
    r'5236e6eea9cf8487445cfeacf0751373e68d41cf';

/// One space's 追番追剧 shelves — the seasons the maker follows, anime on
/// one side and shows on the other, each its own paged reading. The ask is
/// wbi-signed by the client; a space the station treats as private lands
/// as the shelf's failed state with the retry. Switching kinds never asks
/// again: both first pages are in hand from the open.

abstract class _$VodSpaceBangumiController
    extends $Notifier<VodSpaceBangumiState> {
  VodSpaceBangumiState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VodSpaceBangumiState, VodSpaceBangumiState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VodSpaceBangumiState, VodSpaceBangumiState>,
              VodSpaceBangumiState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
