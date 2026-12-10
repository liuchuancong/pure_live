// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_playback.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The queue's storage.

@ProviderFor(musicQueueStore)
final musicQueueStoreProvider = MusicQueueStoreProvider._();

/// The queue's storage.

final class MusicQueueStoreProvider
    extends
        $FunctionalProvider<MusicQueueStore, MusicQueueStore, MusicQueueStore>
    with $Provider<MusicQueueStore> {
  /// The queue's storage.
  MusicQueueStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicQueueStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicQueueStoreHash();

  @$internal
  @override
  $ProviderElement<MusicQueueStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MusicQueueStore create(Ref ref) {
    return musicQueueStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicQueueStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicQueueStore>(value),
    );
  }
}

String _$musicQueueStoreHash() => r'6282434bccf03db2c201c7b4ffeffc2613fa6593';

/// The resume positions' storage.

@ProviderFor(musicProgressStore)
final musicProgressStoreProvider = MusicProgressStoreProvider._();

/// The resume positions' storage.

final class MusicProgressStoreProvider
    extends
        $FunctionalProvider<
          MusicProgressStore,
          MusicProgressStore,
          MusicProgressStore
        >
    with $Provider<MusicProgressStore> {
  /// The resume positions' storage.
  MusicProgressStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicProgressStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicProgressStoreHash();

  @$internal
  @override
  $ProviderElement<MusicProgressStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MusicProgressStore create(Ref ref) {
    return musicProgressStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicProgressStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicProgressStore>(value),
    );
  }
}

String _$musicProgressStoreHash() =>
    r'929142db00641fe001a7f3610901ffd68bf87524';

/// The interrupted song, written by the controller on the way out and taken
/// by its replacement on the way back.

@ProviderFor(musicSwitchResume)
final musicSwitchResumeProvider = MusicSwitchResumeProvider._();

/// The interrupted song, written by the controller on the way out and taken
/// by its replacement on the way back.

final class MusicSwitchResumeProvider
    extends
        $FunctionalProvider<
          MusicSwitchResume,
          MusicSwitchResume,
          MusicSwitchResume
        >
    with $Provider<MusicSwitchResume> {
  /// The interrupted song, written by the controller on the way out and taken
  /// by its replacement on the way back.
  MusicSwitchResumeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSwitchResumeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSwitchResumeHash();

  @$internal
  @override
  $ProviderElement<MusicSwitchResume> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MusicSwitchResume create(Ref ref) {
    return musicSwitchResume(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicSwitchResume value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicSwitchResume>(value),
    );
  }
}

String _$musicSwitchResumeHash() => r'f91c7e8c0ddf847d15e559b2fcd9cd83c89be112';

/// Ties the music player's lifetime to its module: any switch disposes the
/// controller right away — stopping the engine and leaving a resume point —
/// and the module's next read builds its own. Kept alive from the root so an
/// unlistened player (the module's pages are gone) is disposed at the switch
/// instead of lingering until the module comes back.

@ProviderFor(musicModulePlayerGuard)
final musicModulePlayerGuardProvider = MusicModulePlayerGuardProvider._();

/// Ties the music player's lifetime to its module: any switch disposes the
/// controller right away — stopping the engine and leaving a resume point —
/// and the module's next read builds its own. Kept alive from the root so an
/// unlistened player (the module's pages are gone) is disposed at the switch
/// instead of lingering until the module comes back.

final class MusicModulePlayerGuardProvider
    extends $FunctionalProvider<void, void, void>
    with $Provider<void> {
  /// Ties the music player's lifetime to its module: any switch disposes the
  /// controller right away — stopping the engine and leaving a resume point —
  /// and the module's next read builds its own. Kept alive from the root so an
  /// unlistened player (the module's pages are gone) is disposed at the switch
  /// instead of lingering until the module comes back.
  MusicModulePlayerGuardProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicModulePlayerGuardProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[
          selectedModuleProvider,
          musicPlayerProvider,
        ],
        $allTransitiveDependencies: <ProviderOrFamily>{
          MusicModulePlayerGuardProvider.$allTransitiveDependencies0,
          MusicModulePlayerGuardProvider.$allTransitiveDependencies1,
          MusicModulePlayerGuardProvider.$allTransitiveDependencies2,
          MusicModulePlayerGuardProvider.$allTransitiveDependencies3,
        },
      );

  static final $allTransitiveDependencies0 = selectedModuleProvider;
  static final $allTransitiveDependencies1 =
      SelectedModuleControllerProvider.$allTransitiveDependencies0;
  static final $allTransitiveDependencies2 = musicPlayerProvider;
  static final $allTransitiveDependencies3 =
      MusicPlayerControllerProvider.$allTransitiveDependencies2;

  @override
  String debugGetCreateSourceHash() => _$musicModulePlayerGuardHash();

  @$internal
  @override
  $ProviderElement<void> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void create(Ref ref) {
    return musicModulePlayerGuard(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$musicModulePlayerGuardHash() =>
    r'c073dad850aac25c87da2a129070bc2da884be8d';

/// The module's player: a song queue, the audio engine and the module's own
/// preferences.
///
/// The engine work belongs to `media_core_audio`'s controller; this is the
/// module's seam — one queue for the window that owns it, the recently played
/// list fed from it, and the last queue kept for the next run. `AppWindowRoot`
/// scopes it to the window because it holds a kernel: the controller outlives
/// the pages that watch it, so closing the player page keeps the song playing,
/// and closing the window ends it — as it does for a room.

@ProviderFor(MusicPlayerController)
final musicPlayerProvider = MusicPlayerControllerProvider._();

/// The module's player: a song queue, the audio engine and the module's own
/// preferences.
///
/// The engine work belongs to `media_core_audio`'s controller; this is the
/// module's seam — one queue for the window that owns it, the recently played
/// list fed from it, and the last queue kept for the next run. `AppWindowRoot`
/// scopes it to the window because it holds a kernel: the controller outlives
/// the pages that watch it, so closing the player page keeps the song playing,
/// and closing the window ends it — as it does for a room.
final class MusicPlayerControllerProvider
    extends $NotifierProvider<MusicPlayerController, audio.AudioPlaybackState> {
  /// The module's player: a song queue, the audio engine and the module's own
  /// preferences.
  ///
  /// The engine work belongs to `media_core_audio`'s controller; this is the
  /// module's seam — one queue for the window that owns it, the recently played
  /// list fed from it, and the last queue kept for the next run. `AppWindowRoot`
  /// scopes it to the window because it holds a kernel: the controller outlives
  /// the pages that watch it, so closing the player page keeps the song playing,
  /// and closing the window ends it — as it does for a room.
  MusicPlayerControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicPlayerProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[
          selectedModuleProvider,
          playerKernelProvider,
        ],
        $allTransitiveDependencies: <ProviderOrFamily>[
          MusicPlayerControllerProvider.$allTransitiveDependencies0,
          MusicPlayerControllerProvider.$allTransitiveDependencies1,
          MusicPlayerControllerProvider.$allTransitiveDependencies2,
        ],
      );

  static final $allTransitiveDependencies0 = selectedModuleProvider;
  static final $allTransitiveDependencies1 =
      SelectedModuleControllerProvider.$allTransitiveDependencies0;
  static final $allTransitiveDependencies2 = playerKernelProvider;

  @override
  String debugGetCreateSourceHash() => _$musicPlayerControllerHash();

  @$internal
  @override
  MusicPlayerController create() => MusicPlayerController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(audio.AudioPlaybackState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<audio.AudioPlaybackState>(value),
    );
  }
}

String _$musicPlayerControllerHash() =>
    r'aa931cc4f35af1ba7811ef816f1f33b7265fb307';

/// The module's player: a song queue, the audio engine and the module's own
/// preferences.
///
/// The engine work belongs to `media_core_audio`'s controller; this is the
/// module's seam — one queue for the window that owns it, the recently played
/// list fed from it, and the last queue kept for the next run. `AppWindowRoot`
/// scopes it to the window because it holds a kernel: the controller outlives
/// the pages that watch it, so closing the player page keeps the song playing,
/// and closing the window ends it — as it does for a room.

abstract class _$MusicPlayerController
    extends $Notifier<audio.AudioPlaybackState> {
  audio.AudioPlaybackState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<audio.AudioPlaybackState, audio.AudioPlaybackState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<audio.AudioPlaybackState, audio.AudioPlaybackState>,
              audio.AudioPlaybackState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The songs the engine refused this session, keyed like the dislikes
/// (`sourceId:id`). The queue marks them instead of offering a row that fails
/// again with no stated reason; a later successful load clears the mark.

@ProviderFor(MusicFailedTracksController)
final musicFailedTracksProvider = MusicFailedTracksControllerProvider._();

/// The songs the engine refused this session, keyed like the dislikes
/// (`sourceId:id`). The queue marks them instead of offering a row that fails
/// again with no stated reason; a later successful load clears the mark.
final class MusicFailedTracksControllerProvider
    extends $NotifierProvider<MusicFailedTracksController, Set<String>> {
  /// The songs the engine refused this session, keyed like the dislikes
  /// (`sourceId:id`). The queue marks them instead of offering a row that fails
  /// again with no stated reason; a later successful load clears the mark.
  MusicFailedTracksControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicFailedTracksProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicFailedTracksControllerHash();

  @$internal
  @override
  MusicFailedTracksController create() => MusicFailedTracksController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$musicFailedTracksControllerHash() =>
    r'c2e2a65391aeda6e8d62ec51da340f614177a64a';

/// The songs the engine refused this session, keyed like the dislikes
/// (`sourceId:id`). The queue marks them instead of offering a row that fails
/// again with no stated reason; a later successful load clears the mark.

abstract class _$MusicFailedTracksController extends $Notifier<Set<String>> {
  Set<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<String>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<String>, Set<String>>,
              Set<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// A counter for queue rearrangements the engine reports as no state change:
/// a reorder keeps the track, its index and the length, so a view watching
/// only those would keep drawing the old order.

@ProviderFor(MusicQueueRevisionController)
final musicQueueRevisionProvider = MusicQueueRevisionControllerProvider._();

/// A counter for queue rearrangements the engine reports as no state change:
/// a reorder keeps the track, its index and the length, so a view watching
/// only those would keep drawing the old order.
final class MusicQueueRevisionControllerProvider
    extends $NotifierProvider<MusicQueueRevisionController, int> {
  /// A counter for queue rearrangements the engine reports as no state change:
  /// a reorder keeps the track, its index and the length, so a view watching
  /// only those would keep drawing the old order.
  MusicQueueRevisionControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicQueueRevisionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicQueueRevisionControllerHash();

  @$internal
  @override
  MusicQueueRevisionController create() => MusicQueueRevisionController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$musicQueueRevisionControllerHash() =>
    r'3f14fa41cf43b3d8b72f730bb3650a658ed98960';

/// A counter for queue rearrangements the engine reports as no state change:
/// a reorder keeps the track, its index and the length, so a view watching
/// only those would keep drawing the old order.

abstract class _$MusicQueueRevisionController extends $Notifier<int> {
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

/// The active engine's audio output devices; invalidate after a selection or
/// a device plug event to re-read.

@ProviderFor(musicAudioDevices)
final musicAudioDevicesProvider = MusicAudioDevicesProvider._();

/// The active engine's audio output devices; invalidate after a selection or
/// a device plug event to re-read.

final class MusicAudioDevicesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PlayerAudioDevice>>,
          List<PlayerAudioDevice>,
          FutureOr<List<PlayerAudioDevice>>
        >
    with
        $FutureModifier<List<PlayerAudioDevice>>,
        $FutureProvider<List<PlayerAudioDevice>> {
  /// The active engine's audio output devices; invalidate after a selection or
  /// a device plug event to re-read.
  MusicAudioDevicesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicAudioDevicesProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[musicPlayerProvider],
        $allTransitiveDependencies: <ProviderOrFamily>{
          MusicAudioDevicesProvider.$allTransitiveDependencies0,
          MusicAudioDevicesProvider.$allTransitiveDependencies1,
          MusicAudioDevicesProvider.$allTransitiveDependencies2,
          MusicAudioDevicesProvider.$allTransitiveDependencies3,
        },
      );

  static final $allTransitiveDependencies0 = musicPlayerProvider;
  static final $allTransitiveDependencies1 =
      MusicPlayerControllerProvider.$allTransitiveDependencies0;
  static final $allTransitiveDependencies2 =
      MusicPlayerControllerProvider.$allTransitiveDependencies1;
  static final $allTransitiveDependencies3 =
      MusicPlayerControllerProvider.$allTransitiveDependencies2;

  @override
  String debugGetCreateSourceHash() => _$musicAudioDevicesHash();

  @$internal
  @override
  $FutureProviderElement<List<PlayerAudioDevice>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<PlayerAudioDevice>> create(Ref ref) {
    return musicAudioDevices(ref);
  }
}

String _$musicAudioDevicesHash() => r'00af1bb6141df068b5fdda9cf1ad1bf7fe6b28d9';
