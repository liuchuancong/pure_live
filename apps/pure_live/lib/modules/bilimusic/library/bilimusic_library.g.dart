// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bilimusic_library.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the BiliMusic library: 我喜欢的, the viewer's own playlists and the
/// recent plays. Every mutation writes the whole document back under one
/// stored key, so a restart reads exactly what the last action left.

@ProviderFor(BiliMusicLibraryController)
final biliMusicLibraryProvider = BiliMusicLibraryControllerProvider._();

/// Owns the BiliMusic library: 我喜欢的, the viewer's own playlists and the
/// recent plays. Every mutation writes the whole document back under one
/// stored key, so a restart reads exactly what the last action left.
final class BiliMusicLibraryControllerProvider
    extends $NotifierProvider<BiliMusicLibraryController, BiliMusicLibrary> {
  /// Owns the BiliMusic library: 我喜欢的, the viewer's own playlists and the
  /// recent plays. Every mutation writes the whole document back under one
  /// stored key, so a restart reads exactly what the last action left.
  BiliMusicLibraryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biliMusicLibraryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$biliMusicLibraryControllerHash();

  @$internal
  @override
  BiliMusicLibraryController create() => BiliMusicLibraryController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BiliMusicLibrary value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BiliMusicLibrary>(value),
    );
  }
}

String _$biliMusicLibraryControllerHash() =>
    r'9a61de6a67e5ee96cd4993812a3c608aae91c8ed';

/// Owns the BiliMusic library: 我喜欢的, the viewer's own playlists and the
/// recent plays. Every mutation writes the whole document back under one
/// stored key, so a restart reads exactly what the last action left.

abstract class _$BiliMusicLibraryController
    extends $Notifier<BiliMusicLibrary> {
  BiliMusicLibrary build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<BiliMusicLibrary, BiliMusicLibrary>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<BiliMusicLibrary, BiliMusicLibrary>,
              BiliMusicLibrary,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
