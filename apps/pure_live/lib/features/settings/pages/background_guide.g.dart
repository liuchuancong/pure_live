// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'background_guide.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The native side (tests replace it).

@ProviderFor(backgroundGuideChannel)
final backgroundGuideChannelProvider = BackgroundGuideChannelProvider._();

/// The native side (tests replace it).

final class BackgroundGuideChannelProvider
    extends
        $FunctionalProvider<
          BackgroundGuideChannel,
          BackgroundGuideChannel,
          BackgroundGuideChannel
        >
    with $Provider<BackgroundGuideChannel> {
  /// The native side (tests replace it).
  BackgroundGuideChannelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backgroundGuideChannelProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backgroundGuideChannelHash();

  @$internal
  @override
  $ProviderElement<BackgroundGuideChannel> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BackgroundGuideChannel create(Ref ref) {
    return backgroundGuideChannel(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackgroundGuideChannel value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackgroundGuideChannel>(value),
    );
  }
}

String _$backgroundGuideChannelHash() =>
    r'd0b2e7bb66a826133e0b3a7f984575c58a391110';

/// What the phone says now; read again when the app comes back from a system
/// page.

@ProviderFor(backgroundStatus)
final backgroundStatusProvider = BackgroundStatusProvider._();

/// What the phone says now; read again when the app comes back from a system
/// page.

final class BackgroundStatusProvider
    extends
        $FunctionalProvider<
          AsyncValue<BackgroundStatus?>,
          BackgroundStatus?,
          FutureOr<BackgroundStatus?>
        >
    with
        $FutureModifier<BackgroundStatus?>,
        $FutureProvider<BackgroundStatus?> {
  /// What the phone says now; read again when the app comes back from a system
  /// page.
  BackgroundStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backgroundStatusProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backgroundStatusHash();

  @$internal
  @override
  $FutureProviderElement<BackgroundStatus?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<BackgroundStatus?> create(Ref ref) {
    return backgroundStatus(ref);
  }
}

String _$backgroundStatusHash() => r'fe149088598fb620ab42fbbf9dfe72b92a31f146';
