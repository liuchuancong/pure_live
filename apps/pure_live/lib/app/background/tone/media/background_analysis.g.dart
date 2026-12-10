// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'background_analysis.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The current wallpaper's media selection.

@ProviderFor(backgroundMedia)
final backgroundMediaProvider = BackgroundMediaProvider._();

/// The current wallpaper's media selection.

final class BackgroundMediaProvider
    extends
        $FunctionalProvider<
          BackgroundMediaSelection,
          BackgroundMediaSelection,
          BackgroundMediaSelection
        >
    with $Provider<BackgroundMediaSelection> {
  /// The current wallpaper's media selection.
  BackgroundMediaProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backgroundMediaProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backgroundMediaHash();

  @$internal
  @override
  $ProviderElement<BackgroundMediaSelection> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BackgroundMediaSelection create(Ref ref) {
    return backgroundMedia(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackgroundMediaSelection value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackgroundMediaSelection>(value),
    );
  }
}

String _$backgroundMediaHash() => r'80013f8fa724aadc7b747ea74d5b15119c25409d';

/// The wallpaper's identity: what the analysis is cached and the tone
/// hysteresis is remembered under. A file carries its modification time, so
/// replacing the file behind a saved path re-measures it.

@ProviderFor(backgroundMediaIdentity)
final backgroundMediaIdentityProvider = BackgroundMediaIdentityProvider._();

/// The wallpaper's identity: what the analysis is cached and the tone
/// hysteresis is remembered under. A file carries its modification time, so
/// replacing the file behind a saved path re-measures it.

final class BackgroundMediaIdentityProvider
    extends $FunctionalProvider<String, String, String>
    with $Provider<String> {
  /// The wallpaper's identity: what the analysis is cached and the tone
  /// hysteresis is remembered under. A file carries its modification time, so
  /// replacing the file behind a saved path re-measures it.
  BackgroundMediaIdentityProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backgroundMediaIdentityProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backgroundMediaIdentityHash();

  @$internal
  @override
  $ProviderElement<String> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String create(Ref ref) {
    return backgroundMediaIdentity(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$backgroundMediaIdentityHash() =>
    r'397f4ceb06126a58be0936f27b6a429e4555e1c3';

/// The process's measurements, so going back to a wallpaper does not decode it
/// again. Bounded and in memory: a new run re-measures once per wallpaper.

@ProviderFor(backgroundAnalysisCache)
final backgroundAnalysisCacheProvider = BackgroundAnalysisCacheProvider._();

/// The process's measurements, so going back to a wallpaper does not decode it
/// again. Bounded and in memory: a new run re-measures once per wallpaper.

final class BackgroundAnalysisCacheProvider
    extends
        $FunctionalProvider<
          BackgroundAnalysisCache,
          BackgroundAnalysisCache,
          BackgroundAnalysisCache
        >
    with $Provider<BackgroundAnalysisCache> {
  /// The process's measurements, so going back to a wallpaper does not decode it
  /// again. Bounded and in memory: a new run re-measures once per wallpaper.
  BackgroundAnalysisCacheProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backgroundAnalysisCacheProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backgroundAnalysisCacheHash();

  @$internal
  @override
  $ProviderElement<BackgroundAnalysisCache> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BackgroundAnalysisCache create(Ref ref) {
    return backgroundAnalysisCache(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackgroundAnalysisCache value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackgroundAnalysisCache>(value),
    );
  }
}

String _$backgroundAnalysisCacheHash() =>
    r'313556fb646aa31587120a38ee0bb1e1b3b464b7';

/// What the wallpaper measures: brightness distribution, 3×3 regions and the
/// representative colours the tone and the scrim are decided from.
///
/// Null while there is nothing to measure — no wallpaper, a broken file, a
/// clip whose still has not been taken — which keeps the viewer's own theme.

@ProviderFor(backgroundAnalysis)
final backgroundAnalysisProvider = BackgroundAnalysisProvider._();

/// What the wallpaper measures: brightness distribution, 3×3 regions and the
/// representative colours the tone and the scrim are decided from.
///
/// Null while there is nothing to measure — no wallpaper, a broken file, a
/// clip whose still has not been taken — which keeps the viewer's own theme.

final class BackgroundAnalysisProvider
    extends
        $FunctionalProvider<
          AsyncValue<BackgroundAnalysisResult?>,
          BackgroundAnalysisResult?,
          FutureOr<BackgroundAnalysisResult?>
        >
    with
        $FutureModifier<BackgroundAnalysisResult?>,
        $FutureProvider<BackgroundAnalysisResult?> {
  /// What the wallpaper measures: brightness distribution, 3×3 regions and the
  /// representative colours the tone and the scrim are decided from.
  ///
  /// Null while there is nothing to measure — no wallpaper, a broken file, a
  /// clip whose still has not been taken — which keeps the viewer's own theme.
  BackgroundAnalysisProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backgroundAnalysisProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backgroundAnalysisHash();

  @$internal
  @override
  $FutureProviderElement<BackgroundAnalysisResult?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<BackgroundAnalysisResult?> create(Ref ref) {
    return backgroundAnalysis(ref);
  }
}

String _$backgroundAnalysisHash() =>
    r'52a351c3e07d7d92ccf4b78880e20cbc010351d5';
