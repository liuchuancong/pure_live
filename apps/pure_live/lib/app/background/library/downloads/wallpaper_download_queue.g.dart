// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wallpaper_download_queue.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The wallpaper downloads' queue and the history behind it.
///
/// The preview and the library grid hand a job over and keep walking; the
/// manager panel watches this list. Transfers write a `.part` beside the
/// target and rename only once the whole answer arrived, so a broken or
/// stopped download never looks like a usable file. Finished and failed rows
/// are kept for the next run, so the manager reads like a download tool's
/// list rather than whatever happened to be moving.

@ProviderFor(WallpaperDownloadsController)
final wallpaperDownloadsProvider = WallpaperDownloadsControllerProvider._();

/// The wallpaper downloads' queue and the history behind it.
///
/// The preview and the library grid hand a job over and keep walking; the
/// manager panel watches this list. Transfers write a `.part` beside the
/// target and rename only once the whole answer arrived, so a broken or
/// stopped download never looks like a usable file. Finished and failed rows
/// are kept for the next run, so the manager reads like a download tool's
/// list rather than whatever happened to be moving.
final class WallpaperDownloadsControllerProvider
    extends
        $NotifierProvider<
          WallpaperDownloadsController,
          List<WallpaperDownloadTask>
        > {
  /// The wallpaper downloads' queue and the history behind it.
  ///
  /// The preview and the library grid hand a job over and keep walking; the
  /// manager panel watches this list. Transfers write a `.part` beside the
  /// target and rename only once the whole answer arrived, so a broken or
  /// stopped download never looks like a usable file. Finished and failed rows
  /// are kept for the next run, so the manager reads like a download tool's
  /// list rather than whatever happened to be moving.
  WallpaperDownloadsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'wallpaperDownloadsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$wallpaperDownloadsControllerHash();

  @$internal
  @override
  WallpaperDownloadsController create() => WallpaperDownloadsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<WallpaperDownloadTask> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<WallpaperDownloadTask>>(value),
    );
  }
}

String _$wallpaperDownloadsControllerHash() =>
    r'557e7e9dbc728f2b108d4f84c379f2fc12c1d416';

/// The wallpaper downloads' queue and the history behind it.
///
/// The preview and the library grid hand a job over and keep walking; the
/// manager panel watches this list. Transfers write a `.part` beside the
/// target and rename only once the whole answer arrived, so a broken or
/// stopped download never looks like a usable file. Finished and failed rows
/// are kept for the next run, so the manager reads like a download tool's
/// list rather than whatever happened to be moving.

abstract class _$WallpaperDownloadsController
    extends $Notifier<List<WallpaperDownloadTask>> {
  List<WallpaperDownloadTask> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<List<WallpaperDownloadTask>, List<WallpaperDownloadTask>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                List<WallpaperDownloadTask>,
                List<WallpaperDownloadTask>
              >,
              List<WallpaperDownloadTask>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
