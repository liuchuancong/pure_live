// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'background_library.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The library's client.

@ProviderFor(backgroundLibraryClient)
final backgroundLibraryClientProvider = BackgroundLibraryClientProvider._();

/// The library's client.

final class BackgroundLibraryClientProvider
    extends
        $FunctionalProvider<
          BackgroundLibraryClient,
          BackgroundLibraryClient,
          BackgroundLibraryClient
        >
    with $Provider<BackgroundLibraryClient> {
  /// The library's client.
  BackgroundLibraryClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backgroundLibraryClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backgroundLibraryClientHash();

  @$internal
  @override
  $ProviderElement<BackgroundLibraryClient> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BackgroundLibraryClient create(Ref ref) {
    return backgroundLibraryClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackgroundLibraryClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackgroundLibraryClient>(value),
    );
  }
}

String _$backgroundLibraryClientHash() =>
    r'babd1f471328976116e3f361922e1025d7193d88';
