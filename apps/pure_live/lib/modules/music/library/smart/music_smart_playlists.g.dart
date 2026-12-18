// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_smart_playlists.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The viewer's smart playlists, newest rule set at the bottom like the
/// reference's own lists — created, edited and deleted here, evaluated where
/// a page asks for their songs.

@ProviderFor(MusicSmartPlaylistsController)
final musicSmartPlaylistsProvider = MusicSmartPlaylistsControllerProvider._();

/// The viewer's smart playlists, newest rule set at the bottom like the
/// reference's own lists — created, edited and deleted here, evaluated where
/// a page asks for their songs.
final class MusicSmartPlaylistsControllerProvider
    extends
        $NotifierProvider<
          MusicSmartPlaylistsController,
          List<MusicSmartPlaylist>
        > {
  /// The viewer's smart playlists, newest rule set at the bottom like the
  /// reference's own lists — created, edited and deleted here, evaluated where
  /// a page asks for their songs.
  MusicSmartPlaylistsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSmartPlaylistsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSmartPlaylistsControllerHash();

  @$internal
  @override
  MusicSmartPlaylistsController create() => MusicSmartPlaylistsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<MusicSmartPlaylist> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<MusicSmartPlaylist>>(value),
    );
  }
}

String _$musicSmartPlaylistsControllerHash() =>
    r'92903b36c75e667c39f43d922fb68cfc6e6212dc';

/// The viewer's smart playlists, newest rule set at the bottom like the
/// reference's own lists — created, edited and deleted here, evaluated where
/// a page asks for their songs.

abstract class _$MusicSmartPlaylistsController
    extends $Notifier<List<MusicSmartPlaylist>> {
  List<MusicSmartPlaylist> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<List<MusicSmartPlaylist>, List<MusicSmartPlaylist>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<MusicSmartPlaylist>, List<MusicSmartPlaylist>>,
              List<MusicSmartPlaylist>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The songs [id]'s rules pick out of the library today — watched, so the list
/// follows a new file, a new collection or an edited rule without a refresh.

@ProviderFor(musicSmartTracks)
final musicSmartTracksProvider = MusicSmartTracksFamily._();

/// The songs [id]'s rules pick out of the library today — watched, so the list
/// follows a new file, a new collection or an edited rule without a refresh.

final class MusicSmartTracksProvider
    extends
        $FunctionalProvider<
          List<audio.MusicTrack>,
          List<audio.MusicTrack>,
          List<audio.MusicTrack>
        >
    with $Provider<List<audio.MusicTrack>> {
  /// The songs [id]'s rules pick out of the library today — watched, so the list
  /// follows a new file, a new collection or an edited rule without a refresh.
  MusicSmartTracksProvider._({
    required MusicSmartTracksFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'musicSmartTracksProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicSmartTracksHash();

  @override
  String toString() {
    return r'musicSmartTracksProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<List<audio.MusicTrack>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<audio.MusicTrack> create(Ref ref) {
    final argument = this.argument as String;
    return musicSmartTracks(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<audio.MusicTrack> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<audio.MusicTrack>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is MusicSmartTracksProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicSmartTracksHash() => r'a73b0809be9b26146b7b753b3f7585dec01ca14d';

/// The songs [id]'s rules pick out of the library today — watched, so the list
/// follows a new file, a new collection or an edited rule without a refresh.

final class MusicSmartTracksFamily extends $Family
    with $FunctionalFamilyOverride<List<audio.MusicTrack>, String> {
  MusicSmartTracksFamily._()
    : super(
        retry: null,
        name: r'musicSmartTracksProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The songs [id]'s rules pick out of the library today — watched, so the list
  /// follows a new file, a new collection or an edited rule without a refresh.

  MusicSmartTracksProvider call(String id) =>
      MusicSmartTracksProvider._(argument: id, from: this);

  @override
  String toString() => r'musicSmartTracksProvider';
}
