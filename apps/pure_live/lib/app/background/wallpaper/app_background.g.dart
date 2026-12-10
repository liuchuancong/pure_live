// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_background.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// How many wallpaper preview pages are on screen. A count, not a flag: the
/// download manager opens a second preview on top of the first, and the one
/// that closes must not stand the wallpaper back up while its sibling still
/// decodes.

@ProviderFor(BackgroundPreviewOpenController)
final backgroundPreviewOpenProvider =
    BackgroundPreviewOpenControllerProvider._();

/// How many wallpaper preview pages are on screen. A count, not a flag: the
/// download manager opens a second preview on top of the first, and the one
/// that closes must not stand the wallpaper back up while its sibling still
/// decodes.
final class BackgroundPreviewOpenControllerProvider
    extends $NotifierProvider<BackgroundPreviewOpenController, int> {
  /// How many wallpaper preview pages are on screen. A count, not a flag: the
  /// download manager opens a second preview on top of the first, and the one
  /// that closes must not stand the wallpaper back up while its sibling still
  /// decodes.
  BackgroundPreviewOpenControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backgroundPreviewOpenProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backgroundPreviewOpenControllerHash();

  @$internal
  @override
  BackgroundPreviewOpenController create() => BackgroundPreviewOpenController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$backgroundPreviewOpenControllerHash() =>
    r'bfa08407bd377b6c3a9ce266c9113fddb713a167';

/// How many wallpaper preview pages are on screen. A count, not a flag: the
/// download manager opens a second preview on top of the first, and the one
/// that closes must not stand the wallpaper back up while its sibling still
/// decodes.

abstract class _$BackgroundPreviewOpenController extends $Notifier<int> {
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
