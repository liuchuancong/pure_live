// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_now_playing_bar.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// A window-scoped, one-shot request to open the existing queue sheet.
/// The bar clears the request after consuming it.

@ProviderFor(MusicQueueOpenRequestController)
final musicQueueOpenRequestProvider =
    MusicQueueOpenRequestControllerProvider._();

/// A window-scoped, one-shot request to open the existing queue sheet.
/// The bar clears the request after consuming it.
final class MusicQueueOpenRequestControllerProvider
    extends $NotifierProvider<MusicQueueOpenRequestController, int?> {
  /// A window-scoped, one-shot request to open the existing queue sheet.
  /// The bar clears the request after consuming it.
  MusicQueueOpenRequestControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicQueueOpenRequestProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicQueueOpenRequestControllerHash();

  @$internal
  @override
  MusicQueueOpenRequestController create() => MusicQueueOpenRequestController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int?>(value),
    );
  }
}

String _$musicQueueOpenRequestControllerHash() =>
    r'cfada1b3d924e3ca63fb6e2d0dec9ad2720ddd4c';

/// A window-scoped, one-shot request to open the existing queue sheet.
/// The bar clears the request after consuming it.

abstract class _$MusicQueueOpenRequestController extends $Notifier<int?> {
  int? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int?, int?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int?, int?>,
              int?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
