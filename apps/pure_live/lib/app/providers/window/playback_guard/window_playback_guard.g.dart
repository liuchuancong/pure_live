// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'window_playback_guard.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The guard instance in the root container; window scopes read it without
/// overriding it.

@ProviderFor(windowPlaybackGuard)
final windowPlaybackGuardProvider = WindowPlaybackGuardProvider._();

/// The guard instance in the root container; window scopes read it without
/// overriding it.

final class WindowPlaybackGuardProvider
    extends
        $FunctionalProvider<
          WindowPlaybackGuard,
          WindowPlaybackGuard,
          WindowPlaybackGuard
        >
    with $Provider<WindowPlaybackGuard> {
  /// The guard instance in the root container; window scopes read it without
  /// overriding it.
  WindowPlaybackGuardProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'windowPlaybackGuardProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$windowPlaybackGuardHash();

  @$internal
  @override
  $ProviderElement<WindowPlaybackGuard> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WindowPlaybackGuard create(Ref ref) {
    return windowPlaybackGuard(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WindowPlaybackGuard value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WindowPlaybackGuard>(value),
    );
  }
}

String _$windowPlaybackGuardHash() =>
    r'189a1b822d6b0cd73b6d5aa1cb5fcbc1712ed349';
