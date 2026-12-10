// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bilimusic_downloads.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The module's download queue: the transfers, their folder and their
/// persistence, modelled on the vod module's proven streamer — a fresh
/// address per attempt, the part file carried on with a range request, and
/// the row kept in step every quarter second.
///
/// Audio's shape keeps this simpler than video's: one essence per task, no
/// merge, no post-processing — the finished file plays as it is.

@ProviderFor(BiliMusicDownloadsController)
final biliMusicDownloadsProvider = BiliMusicDownloadsControllerProvider._();

/// The module's download queue: the transfers, their folder and their
/// persistence, modelled on the vod module's proven streamer — a fresh
/// address per attempt, the part file carried on with a range request, and
/// the row kept in step every quarter second.
///
/// Audio's shape keeps this simpler than video's: one essence per task, no
/// merge, no post-processing — the finished file plays as it is.
final class BiliMusicDownloadsControllerProvider
    extends
        $NotifierProvider<
          BiliMusicDownloadsController,
          List<BiliDownloadTask>
        > {
  /// The module's download queue: the transfers, their folder and their
  /// persistence, modelled on the vod module's proven streamer — a fresh
  /// address per attempt, the part file carried on with a range request, and
  /// the row kept in step every quarter second.
  ///
  /// Audio's shape keeps this simpler than video's: one essence per task, no
  /// merge, no post-processing — the finished file plays as it is.
  BiliMusicDownloadsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biliMusicDownloadsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$biliMusicDownloadsControllerHash();

  @$internal
  @override
  BiliMusicDownloadsController create() => BiliMusicDownloadsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<BiliDownloadTask> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<BiliDownloadTask>>(value),
    );
  }
}

String _$biliMusicDownloadsControllerHash() =>
    r'889f038358673655579f87dbc8faeff2a3021efe';

/// The module's download queue: the transfers, their folder and their
/// persistence, modelled on the vod module's proven streamer — a fresh
/// address per attempt, the part file carried on with a range request, and
/// the row kept in step every quarter second.
///
/// Audio's shape keeps this simpler than video's: one essence per task, no
/// merge, no post-processing — the finished file plays as it is.

abstract class _$BiliMusicDownloadsController
    extends $Notifier<List<BiliDownloadTask>> {
  List<BiliDownloadTask> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<List<BiliDownloadTask>, List<BiliDownloadTask>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<BiliDownloadTask>, List<BiliDownloadTask>>,
              List<BiliDownloadTask>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
