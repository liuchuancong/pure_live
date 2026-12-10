// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recorder_engine.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The engine (one per app; the sessions live inside it).

@ProviderFor(recorderEngine)
final recorderEngineProvider = RecorderEngineProvider._();

/// The engine (one per app; the sessions live inside it).

final class RecorderEngineProvider
    extends $FunctionalProvider<RecorderEngine, RecorderEngine, RecorderEngine>
    with $Provider<RecorderEngine> {
  /// The engine (one per app; the sessions live inside it).
  RecorderEngineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recorderEngineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recorderEngineHash();

  @$internal
  @override
  $ProviderElement<RecorderEngine> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  RecorderEngine create(Ref ref) {
    return recorderEngine(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RecorderEngine value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RecorderEngine>(value),
    );
  }
}

String _$recorderEngineHash() => r'74d4c61af2d00e5144b0f68d496c188a04d3abd2';
