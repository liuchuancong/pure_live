// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vod_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The station's starting-quality preference, read at boot and written on
/// every change; the video page asks the source for it when it opens a part.

@ProviderFor(VodQualityController)
final vodQualityProvider = VodQualityControllerProvider._();

/// The station's starting-quality preference, read at boot and written on
/// every change; the video page asks the source for it when it opens a part.
final class VodQualityControllerProvider
    extends $NotifierProvider<VodQualityController, VodQualityChoice> {
  /// The station's starting-quality preference, read at boot and written on
  /// every change; the video page asks the source for it when it opens a part.
  VodQualityControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodQualityProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodQualityControllerHash();

  @$internal
  @override
  VodQualityController create() => VodQualityController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VodQualityChoice value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VodQualityChoice>(value),
    );
  }
}

String _$vodQualityControllerHash() =>
    r'aadea58dfc7a66c80d22a5bc2ee2539cfddeec53';

/// The station's starting-quality preference, read at boot and written on
/// every change; the video page asks the source for it when it opens a part.

abstract class _$VodQualityController extends $Notifier<VodQualityChoice> {
  VodQualityChoice build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VodQualityChoice, VodQualityChoice>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VodQualityChoice, VodQualityChoice>,
              VodQualityChoice,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
