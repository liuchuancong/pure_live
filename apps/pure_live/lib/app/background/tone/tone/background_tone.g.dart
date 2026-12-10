// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'background_tone.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The hysteresis carried across rebuilds: the same wallpaper keeps its
/// palette unless the other one scores clearly better.

@ProviderFor(backgroundToneHysteresis)
final backgroundToneHysteresisProvider = BackgroundToneHysteresisProvider._();

/// The hysteresis carried across rebuilds: the same wallpaper keeps its
/// palette unless the other one scores clearly better.

final class BackgroundToneHysteresisProvider
    extends
        $FunctionalProvider<
          BackgroundToneHysteresis,
          BackgroundToneHysteresis,
          BackgroundToneHysteresis
        >
    with $Provider<BackgroundToneHysteresis> {
  /// The hysteresis carried across rebuilds: the same wallpaper keeps its
  /// palette unless the other one scores clearly better.
  BackgroundToneHysteresisProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backgroundToneHysteresisProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backgroundToneHysteresisHash();

  @$internal
  @override
  $ProviderElement<BackgroundToneHysteresis> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BackgroundToneHysteresis create(Ref ref) {
    return backgroundToneHysteresis(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackgroundToneHysteresis value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackgroundToneHysteresis>(value),
    );
  }
}

String _$backgroundToneHysteresisHash() =>
    r'9edade9bc29bc680db9200b64117372bedd94aab';

/// The tone under the pages: null while there is no wallpaper, nothing has
/// been measured yet, or a clip's frame is still on its way — which keeps the
/// viewer's own light/dark choice.

@ProviderFor(backgroundTone)
final backgroundToneProvider = BackgroundToneProvider._();

/// The tone under the pages: null while there is no wallpaper, nothing has
/// been measured yet, or a clip's frame is still on its way — which keeps the
/// viewer's own light/dark choice.

final class BackgroundToneProvider
    extends
        $FunctionalProvider<BackgroundTone?, BackgroundTone?, BackgroundTone?>
    with $Provider<BackgroundTone?> {
  /// The tone under the pages: null while there is no wallpaper, nothing has
  /// been measured yet, or a clip's frame is still on its way — which keeps the
  /// viewer's own light/dark choice.
  BackgroundToneProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backgroundToneProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backgroundToneHash();

  @$internal
  @override
  $ProviderElement<BackgroundTone?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BackgroundTone? create(Ref ref) {
    return backgroundTone(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackgroundTone? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackgroundTone?>(value),
    );
  }
}

String _$backgroundToneHash() => r'5f88dd2aa69f9feaf2111af279949cb9c9aed59f';
