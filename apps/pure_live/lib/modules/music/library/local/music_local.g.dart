// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_local.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The device's own music: the folder the app downloads into, the folders the
/// viewer added, and the files they hold.
///
/// The scan is the engine's [audio.LocalMusicSource], so the local files are
/// ordinary songs in the queue — mixed with streamed ones, with the sidecar
/// `.lrc` read by the same lyric pipeline.
///
/// The download folder is a root whether or not anyone added it: a song the
/// viewer downloaded is a file on their device, and until now it sat outside the
/// library until they pointed at the same folder by hand. It is not a choice, so
/// it is not stored in [kMusicLocalRootsKey] and offers no way to be dropped —
/// and moving the download folder in settings moves the root with it, because
/// this reads it from the storage layout rather than remembering a path.

@ProviderFor(MusicLocalController)
final musicLocalProvider = MusicLocalControllerProvider._();

/// The device's own music: the folder the app downloads into, the folders the
/// viewer added, and the files they hold.
///
/// The scan is the engine's [audio.LocalMusicSource], so the local files are
/// ordinary songs in the queue — mixed with streamed ones, with the sidecar
/// `.lrc` read by the same lyric pipeline.
///
/// The download folder is a root whether or not anyone added it: a song the
/// viewer downloaded is a file on their device, and until now it sat outside the
/// library until they pointed at the same folder by hand. It is not a choice, so
/// it is not stored in [kMusicLocalRootsKey] and offers no way to be dropped —
/// and moving the download folder in settings moves the root with it, because
/// this reads it from the storage layout rather than remembering a path.
final class MusicLocalControllerProvider
    extends $NotifierProvider<MusicLocalController, MusicLocalState> {
  /// The device's own music: the folder the app downloads into, the folders the
  /// viewer added, and the files they hold.
  ///
  /// The scan is the engine's [audio.LocalMusicSource], so the local files are
  /// ordinary songs in the queue — mixed with streamed ones, with the sidecar
  /// `.lrc` read by the same lyric pipeline.
  ///
  /// The download folder is a root whether or not anyone added it: a song the
  /// viewer downloaded is a file on their device, and until now it sat outside the
  /// library until they pointed at the same folder by hand. It is not a choice, so
  /// it is not stored in [kMusicLocalRootsKey] and offers no way to be dropped —
  /// and moving the download folder in settings moves the root with it, because
  /// this reads it from the storage layout rather than remembering a path.
  MusicLocalControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicLocalProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicLocalControllerHash();

  @$internal
  @override
  MusicLocalController create() => MusicLocalController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicLocalState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicLocalState>(value),
    );
  }
}

String _$musicLocalControllerHash() =>
    r'c97d6a39472024358062604b8953455013ee5947';

/// The device's own music: the folder the app downloads into, the folders the
/// viewer added, and the files they hold.
///
/// The scan is the engine's [audio.LocalMusicSource], so the local files are
/// ordinary songs in the queue — mixed with streamed ones, with the sidecar
/// `.lrc` read by the same lyric pipeline.
///
/// The download folder is a root whether or not anyone added it: a song the
/// viewer downloaded is a file on their device, and until now it sat outside the
/// library until they pointed at the same folder by hand. It is not a choice, so
/// it is not stored in [kMusicLocalRootsKey] and offers no way to be dropped —
/// and moving the download folder in settings moves the root with it, because
/// this reads it from the storage layout rather than remembering a path.

abstract class _$MusicLocalController extends $Notifier<MusicLocalState> {
  MusicLocalState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MusicLocalState, MusicLocalState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MusicLocalState, MusicLocalState>,
              MusicLocalState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// A local file's embedded cover, read when a row asks for it.
///
/// Kept as a family so a song's cover is read once per session no matter how
/// often the list rebuilds, and skipped entirely for the streamed tracks that
/// carry a cover URI instead.

@ProviderFor(musicLocalCover)
final musicLocalCoverProvider = MusicLocalCoverFamily._();

/// A local file's embedded cover, read when a row asks for it.
///
/// Kept as a family so a song's cover is read once per session no matter how
/// often the list rebuilds, and skipped entirely for the streamed tracks that
/// carry a cover URI instead.

final class MusicLocalCoverProvider
    extends
        $FunctionalProvider<
          AsyncValue<Uint8List?>,
          Uint8List?,
          FutureOr<Uint8List?>
        >
    with $FutureModifier<Uint8List?>, $FutureProvider<Uint8List?> {
  /// A local file's embedded cover, read when a row asks for it.
  ///
  /// Kept as a family so a song's cover is read once per session no matter how
  /// often the list rebuilds, and skipped entirely for the streamed tracks that
  /// carry a cover URI instead.
  MusicLocalCoverProvider._({
    required MusicLocalCoverFamily super.from,
    required audio.MusicTrack super.argument,
  }) : super(
         retry: null,
         name: r'musicLocalCoverProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicLocalCoverHash();

  @override
  String toString() {
    return r'musicLocalCoverProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Uint8List?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Uint8List?> create(Ref ref) {
    final argument = this.argument as audio.MusicTrack;
    return musicLocalCover(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MusicLocalCoverProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicLocalCoverHash() => r'6123b515dfee8a1217bee0a760fdf6407cab3513';

/// A local file's embedded cover, read when a row asks for it.
///
/// Kept as a family so a song's cover is read once per session no matter how
/// often the list rebuilds, and skipped entirely for the streamed tracks that
/// carry a cover URI instead.

final class MusicLocalCoverFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Uint8List?>, audio.MusicTrack> {
  MusicLocalCoverFamily._()
    : super(
        retry: null,
        name: r'musicLocalCoverProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// A local file's embedded cover, read when a row asks for it.
  ///
  /// Kept as a family so a song's cover is read once per session no matter how
  /// often the list rebuilds, and skipped entirely for the streamed tracks that
  /// carry a cover URI instead.

  MusicLocalCoverProvider call(audio.MusicTrack track) =>
      MusicLocalCoverProvider._(argument: track, from: this);

  @override
  String toString() => r'musicLocalCoverProvider';
}
