// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_playlists.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The viewer's playlists — lx-music's 我的歌单.
///
/// A playlist is local: it stores enough of each song to draw its row and
/// resolve it again, so a list survives a search that found the song. A song
/// already in a list is not added twice; reordering is a move inside it.

@ProviderFor(MusicPlaylistsController)
final musicPlaylistsProvider = MusicPlaylistsControllerProvider._();

/// The viewer's playlists — lx-music's 我的歌单.
///
/// A playlist is local: it stores enough of each song to draw its row and
/// resolve it again, so a list survives a search that found the song. A song
/// already in a list is not added twice; reordering is a move inside it.
final class MusicPlaylistsControllerProvider
    extends $NotifierProvider<MusicPlaylistsController, List<MusicPlaylist>> {
  /// The viewer's playlists — lx-music's 我的歌单.
  ///
  /// A playlist is local: it stores enough of each song to draw its row and
  /// resolve it again, so a list survives a search that found the song. A song
  /// already in a list is not added twice; reordering is a move inside it.
  MusicPlaylistsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicPlaylistsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicPlaylistsControllerHash();

  @$internal
  @override
  MusicPlaylistsController create() => MusicPlaylistsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<MusicPlaylist> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<MusicPlaylist>>(value),
    );
  }
}

String _$musicPlaylistsControllerHash() =>
    r'673e123fe72c43abc20cbb16259714eb1c3bb39f';

/// The viewer's playlists — lx-music's 我的歌单.
///
/// A playlist is local: it stores enough of each song to draw its row and
/// resolve it again, so a list survives a search that found the song. A song
/// already in a list is not added twice; reordering is a move inside it.

abstract class _$MusicPlaylistsController
    extends $Notifier<List<MusicPlaylist>> {
  List<MusicPlaylist> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<MusicPlaylist>, List<MusicPlaylist>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<MusicPlaylist>, List<MusicPlaylist>>,
              List<MusicPlaylist>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
