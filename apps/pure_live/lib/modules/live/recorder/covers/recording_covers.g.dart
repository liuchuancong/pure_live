// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recording_covers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The covers cut from the takes on disk: file path → the JPEG holding its
/// frame.
///
/// A recording has no poster of its own — the library's tile is a generic video
/// glyph — so the frame is taken from the file itself with the recording
/// backend's own FFmpeg ([FfmpegKitExecutor] from `media_core_recording_ffmpeg`),
/// rather than opening a decoder or shelling out to a second binary. The kept
/// frame is keyed by the take's path *and* its last write, so a take that grew
/// (or was replaced under the same name) loses the stale picture, and a
/// re-joined MP4 is sampled again.
///
/// A take that cannot answer — a file FFmpeg will not open, a process that
/// failed, a path already tried in this run — keeps the row's placeholder and
/// is not asked again until the library is refreshed.

@ProviderFor(RecordingCovers)
final recordingCoversProvider = RecordingCoversProvider._();

/// The covers cut from the takes on disk: file path → the JPEG holding its
/// frame.
///
/// A recording has no poster of its own — the library's tile is a generic video
/// glyph — so the frame is taken from the file itself with the recording
/// backend's own FFmpeg ([FfmpegKitExecutor] from `media_core_recording_ffmpeg`),
/// rather than opening a decoder or shelling out to a second binary. The kept
/// frame is keyed by the take's path *and* its last write, so a take that grew
/// (or was replaced under the same name) loses the stale picture, and a
/// re-joined MP4 is sampled again.
///
/// A take that cannot answer — a file FFmpeg will not open, a process that
/// failed, a path already tried in this run — keeps the row's placeholder and
/// is not asked again until the library is refreshed.
final class RecordingCoversProvider
    extends $NotifierProvider<RecordingCovers, Map<String, String>> {
  /// The covers cut from the takes on disk: file path → the JPEG holding its
  /// frame.
  ///
  /// A recording has no poster of its own — the library's tile is a generic video
  /// glyph — so the frame is taken from the file itself with the recording
  /// backend's own FFmpeg ([FfmpegKitExecutor] from `media_core_recording_ffmpeg`),
  /// rather than opening a decoder or shelling out to a second binary. The kept
  /// frame is keyed by the take's path *and* its last write, so a take that grew
  /// (or was replaced under the same name) loses the stale picture, and a
  /// re-joined MP4 is sampled again.
  ///
  /// A take that cannot answer — a file FFmpeg will not open, a process that
  /// failed, a path already tried in this run — keeps the row's placeholder and
  /// is not asked again until the library is refreshed.
  RecordingCoversProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recordingCoversProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recordingCoversHash();

  @$internal
  @override
  RecordingCovers create() => RecordingCovers();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, String>>(value),
    );
  }
}

String _$recordingCoversHash() => r'f56387abce7f8aebf3d4a17e8e77c7b1509ade03';

/// The covers cut from the takes on disk: file path → the JPEG holding its
/// frame.
///
/// A recording has no poster of its own — the library's tile is a generic video
/// glyph — so the frame is taken from the file itself with the recording
/// backend's own FFmpeg ([FfmpegKitExecutor] from `media_core_recording_ffmpeg`),
/// rather than opening a decoder or shelling out to a second binary. The kept
/// frame is keyed by the take's path *and* its last write, so a take that grew
/// (or was replaced under the same name) loses the stale picture, and a
/// re-joined MP4 is sampled again.
///
/// A take that cannot answer — a file FFmpeg will not open, a process that
/// failed, a path already tried in this run — keeps the row's placeholder and
/// is not asked again until the library is refreshed.

abstract class _$RecordingCovers extends $Notifier<Map<String, String>> {
  Map<String, String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Map<String, String>, Map<String, String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<String, String>, Map<String, String>>,
              Map<String, String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
