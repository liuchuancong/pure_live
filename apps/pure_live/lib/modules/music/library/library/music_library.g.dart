// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_library.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// A tiny event sink between the local libraries and the sync controller.
///
/// It deliberately owns no library data and has no dependency on sync, so a
/// library edit works unchanged when LX sync is disabled or not built.

@ProviderFor(MusicLibraryMutationSink)
final musicLibraryMutationSinkProvider = MusicLibraryMutationSinkProvider._();

/// A tiny event sink between the local libraries and the sync controller.
///
/// It deliberately owns no library data and has no dependency on sync, so a
/// library edit works unchanged when LX sync is disabled or not built.
final class MusicLibraryMutationSinkProvider
    extends $NotifierProvider<MusicLibraryMutationSink, int> {
  /// A tiny event sink between the local libraries and the sync controller.
  ///
  /// It deliberately owns no library data and has no dependency on sync, so a
  /// library edit works unchanged when LX sync is disabled or not built.
  MusicLibraryMutationSinkProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicLibraryMutationSinkProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicLibraryMutationSinkHash();

  @$internal
  @override
  MusicLibraryMutationSink create() => MusicLibraryMutationSink();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$musicLibraryMutationSinkHash() =>
    r'787ed10fdc2e25f85b233ca8591969d1ffb3bd93';

/// A tiny event sink between the local libraries and the sync controller.
///
/// It deliberately owns no library data and has no dependency on sync, so a
/// library edit works unchanged when LX sync is disabled or not built.

abstract class _$MusicLibraryMutationSink extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The songs the viewer collected, newest first — the reference's 收藏.

@ProviderFor(MusicFavouritesController)
final musicFavouritesProvider = MusicFavouritesControllerProvider._();

/// The songs the viewer collected, newest first — the reference's 收藏.
final class MusicFavouritesControllerProvider
    extends
        $NotifierProvider<MusicFavouritesController, List<audio.MusicTrack>> {
  /// The songs the viewer collected, newest first — the reference's 收藏.
  MusicFavouritesControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicFavouritesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicFavouritesControllerHash();

  @$internal
  @override
  MusicFavouritesController create() => MusicFavouritesController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<audio.MusicTrack> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<audio.MusicTrack>>(value),
    );
  }
}

String _$musicFavouritesControllerHash() =>
    r'99c835242269597a91d2d2e943370bf19f7628de';

/// The songs the viewer collected, newest first — the reference's 收藏.

abstract class _$MusicFavouritesController
    extends $Notifier<List<audio.MusicTrack>> {
  List<audio.MusicTrack> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<List<audio.MusicTrack>, List<audio.MusicTrack>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<audio.MusicTrack>, List<audio.MusicTrack>>,
              List<audio.MusicTrack>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The songs the viewer played, newest first — the reference's 试听.

@ProviderFor(MusicRecentController)
final musicRecentProvider = MusicRecentControllerProvider._();

/// The songs the viewer played, newest first — the reference's 试听.
final class MusicRecentControllerProvider
    extends $NotifierProvider<MusicRecentController, List<audio.MusicTrack>> {
  /// The songs the viewer played, newest first — the reference's 试听.
  MusicRecentControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicRecentProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicRecentControllerHash();

  @$internal
  @override
  MusicRecentController create() => MusicRecentController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<audio.MusicTrack> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<audio.MusicTrack>>(value),
    );
  }
}

String _$musicRecentControllerHash() =>
    r'8e5bc62b7ebaee8368a9ab229faaf5730795b534';

/// The songs the viewer played, newest first — the reference's 试听.

abstract class _$MusicRecentController
    extends $Notifier<List<audio.MusicTrack>> {
  List<audio.MusicTrack> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<List<audio.MusicTrack>, List<audio.MusicTrack>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<audio.MusicTrack>, List<audio.MusicTrack>>,
              List<audio.MusicTrack>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
