// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'background_thumbnails.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The stills taken for wallpaper clips.

@ProviderFor(backgroundClipStills)
final backgroundClipStillsProvider = BackgroundClipStillsProvider._();

/// The stills taken for wallpaper clips.

final class BackgroundClipStillsProvider
    extends
        $FunctionalProvider<
          BackgroundClipStills,
          BackgroundClipStills,
          BackgroundClipStills
        >
    with $Provider<BackgroundClipStills> {
  /// The stills taken for wallpaper clips.
  BackgroundClipStillsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backgroundClipStillsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backgroundClipStillsHash();

  @$internal
  @override
  $ProviderElement<BackgroundClipStills> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BackgroundClipStills create(Ref ref) {
    return backgroundClipStills(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackgroundClipStills value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackgroundClipStills>(value),
    );
  }
}

String _$backgroundClipStillsHash() =>
    r'be6c34583a3899333837241bdecc79cf8b934297';
