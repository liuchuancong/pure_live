// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_songlist_handoff.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// An online playlist handed to the module's songlists view from outside a
/// route — a `lxmusic://songlist/open` link's destination.
///
/// The songlists surface is an in-view state of the module page, not a
/// route a link can land on, so the hand walks the same road the toolbar's
/// search word walks: the page takes the playlist once on arrival — the
/// view opens the plaza on it — and clears the hand, so a back-and-forth
/// never replays it.

@ProviderFor(MusicSonglistHandoffController)
final musicSonglistHandoffProvider = MusicSonglistHandoffControllerProvider._();

/// An online playlist handed to the module's songlists view from outside a
/// route — a `lxmusic://songlist/open` link's destination.
///
/// The songlists surface is an in-view state of the module page, not a
/// route a link can land on, so the hand walks the same road the toolbar's
/// search word walks: the page takes the playlist once on arrival — the
/// view opens the plaza on it — and clears the hand, so a back-and-forth
/// never replays it.
final class MusicSonglistHandoffControllerProvider
    extends
        $NotifierProvider<MusicSonglistHandoffController, MusicPlaylistInfo?> {
  /// An online playlist handed to the module's songlists view from outside a
  /// route — a `lxmusic://songlist/open` link's destination.
  ///
  /// The songlists surface is an in-view state of the module page, not a
  /// route a link can land on, so the hand walks the same road the toolbar's
  /// search word walks: the page takes the playlist once on arrival — the
  /// view opens the plaza on it — and clears the hand, so a back-and-forth
  /// never replays it.
  MusicSonglistHandoffControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSonglistHandoffProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSonglistHandoffControllerHash();

  @$internal
  @override
  MusicSonglistHandoffController create() => MusicSonglistHandoffController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicPlaylistInfo? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicPlaylistInfo?>(value),
    );
  }
}

String _$musicSonglistHandoffControllerHash() =>
    r'c14483baf675001b8f0bf17ed915f918cb0d5a9e';

/// An online playlist handed to the module's songlists view from outside a
/// route — a `lxmusic://songlist/open` link's destination.
///
/// The songlists surface is an in-view state of the module page, not a
/// route a link can land on, so the hand walks the same road the toolbar's
/// search word walks: the page takes the playlist once on arrival — the
/// view opens the plaza on it — and clears the hand, so a back-and-forth
/// never replays it.

abstract class _$MusicSonglistHandoffController
    extends $Notifier<MusicPlaylistInfo?> {
  MusicPlaylistInfo? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MusicPlaylistInfo?, MusicPlaylistInfo?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MusicPlaylistInfo?, MusicPlaylistInfo?>,
              MusicPlaylistInfo?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
