// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'thumbnail_refresh_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Periodically invalidates the live-room cover cache, so the next draw of a
/// cover asks the site again.
///
/// Only covers are touched: avatars, emotes, icons and wallpapers keep their
/// long TTLs, which is the point of the per-category cache. The timer is
/// process-wide and belongs to the primary window. Turning the choice off or
/// changing the interval reschedules it immediately.

@ProviderFor(ThumbnailRefreshController)
final thumbnailRefreshProvider = ThumbnailRefreshControllerProvider._();

/// Periodically invalidates the live-room cover cache, so the next draw of a
/// cover asks the site again.
///
/// Only covers are touched: avatars, emotes, icons and wallpapers keep their
/// long TTLs, which is the point of the per-category cache. The timer is
/// process-wide and belongs to the primary window. Turning the choice off or
/// changing the interval reschedules it immediately.
final class ThumbnailRefreshControllerProvider
    extends $NotifierProvider<ThumbnailRefreshController, ThumbnailRefresh> {
  /// Periodically invalidates the live-room cover cache, so the next draw of a
  /// cover asks the site again.
  ///
  /// Only covers are touched: avatars, emotes, icons and wallpapers keep their
  /// long TTLs, which is the point of the per-category cache. The timer is
  /// process-wide and belongs to the primary window. Turning the choice off or
  /// changing the interval reschedules it immediately.
  ThumbnailRefreshControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'thumbnailRefreshProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$thumbnailRefreshControllerHash();

  @$internal
  @override
  ThumbnailRefreshController create() => ThumbnailRefreshController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ThumbnailRefresh value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ThumbnailRefresh>(value),
    );
  }
}

String _$thumbnailRefreshControllerHash() =>
    r'532cabbe273dc52e6e8ec1d7baa0656141b82105';

/// Periodically invalidates the live-room cover cache, so the next draw of a
/// cover asks the site again.
///
/// Only covers are touched: avatars, emotes, icons and wallpapers keep their
/// long TTLs, which is the point of the per-category cache. The timer is
/// process-wide and belongs to the primary window. Turning the choice off or
/// changing the interval reschedules it immediately.

abstract class _$ThumbnailRefreshController
    extends $Notifier<ThumbnailRefresh> {
  ThumbnailRefresh build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ThumbnailRefresh, ThumbnailRefresh>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ThumbnailRefresh, ThumbnailRefresh>,
              ThumbnailRefresh,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
