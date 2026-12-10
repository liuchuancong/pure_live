// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'random_wallpaper_client.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The random-picture client.

@ProviderFor(randomWallpaperClient)
final randomWallpaperClientProvider = RandomWallpaperClientProvider._();

/// The random-picture client.

final class RandomWallpaperClientProvider
    extends
        $FunctionalProvider<
          RandomWallpaperClient,
          RandomWallpaperClient,
          RandomWallpaperClient
        >
    with $Provider<RandomWallpaperClient> {
  /// The random-picture client.
  RandomWallpaperClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'randomWallpaperClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$randomWallpaperClientHash();

  @$internal
  @override
  $ProviderElement<RandomWallpaperClient> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RandomWallpaperClient create(Ref ref) {
    return randomWallpaperClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RandomWallpaperClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RandomWallpaperClient>(value),
    );
  }
}

String _$randomWallpaperClientHash() =>
    r'592d07428f72dcbde34bc1afc16bac05c9be7c17';
