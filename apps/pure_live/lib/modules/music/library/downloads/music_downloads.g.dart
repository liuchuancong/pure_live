// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_downloads.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The module's download queue: the engine's queue, its tasks kept for the
/// next run, and the post-processing choices the settings carry.
///
/// The queue itself owns transfer, resume and retry; this is the app's seam —
/// it resolves a song through the module's source, applies the viewer's tag
/// and lyric choices, and stores the task list so a restart shows what was
/// queued instead of an empty page.

@ProviderFor(MusicDownloadsController)
final musicDownloadsProvider = MusicDownloadsControllerProvider._();

/// The module's download queue: the engine's queue, its tasks kept for the
/// next run, and the post-processing choices the settings carry.
///
/// The queue itself owns transfer, resume and retry; this is the app's seam —
/// it resolves a song through the module's source, applies the viewer's tag
/// and lyric choices, and stores the task list so a restart shows what was
/// queued instead of an empty page.
final class MusicDownloadsControllerProvider
    extends
        $NotifierProvider<
          MusicDownloadsController,
          List<audio.MusicDownloadTask>
        > {
  /// The module's download queue: the engine's queue, its tasks kept for the
  /// next run, and the post-processing choices the settings carry.
  ///
  /// The queue itself owns transfer, resume and retry; this is the app's seam —
  /// it resolves a song through the module's source, applies the viewer's tag
  /// and lyric choices, and stores the task list so a restart shows what was
  /// queued instead of an empty page.
  MusicDownloadsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicDownloadsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicDownloadsControllerHash();

  @$internal
  @override
  MusicDownloadsController create() => MusicDownloadsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<audio.MusicDownloadTask> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<audio.MusicDownloadTask>>(
        value,
      ),
    );
  }
}

String _$musicDownloadsControllerHash() =>
    r'4201d548a940573f6fa5d9a82d8c86588bc0d733';

/// The module's download queue: the engine's queue, its tasks kept for the
/// next run, and the post-processing choices the settings carry.
///
/// The queue itself owns transfer, resume and retry; this is the app's seam —
/// it resolves a song through the module's source, applies the viewer's tag
/// and lyric choices, and stores the task list so a restart shows what was
/// queued instead of an empty page.

abstract class _$MusicDownloadsController
    extends $Notifier<List<audio.MusicDownloadTask>> {
  List<audio.MusicDownloadTask> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              List<audio.MusicDownloadTask>,
              List<audio.MusicDownloadTask>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                List<audio.MusicDownloadTask>,
                List<audio.MusicDownloadTask>
              >,
              List<audio.MusicDownloadTask>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
