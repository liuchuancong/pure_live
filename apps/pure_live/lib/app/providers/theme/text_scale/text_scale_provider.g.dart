// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'text_scale_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app-wide text multiplier, applied above every route.

@ProviderFor(TextScaleController)
final textScaleFactorProvider = TextScaleControllerProvider._();

/// The app-wide text multiplier, applied above every route.
final class TextScaleControllerProvider
    extends $NotifierProvider<TextScaleController, double> {
  /// The app-wide text multiplier, applied above every route.
  TextScaleControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'textScaleFactorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$textScaleControllerHash();

  @$internal
  @override
  TextScaleController create() => TextScaleController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(double value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<double>(value),
    );
  }
}

String _$textScaleControllerHash() =>
    r'aaa5e36873f5c63b011994bdcf3709afe5b92420';

/// The app-wide text multiplier, applied above every route.

abstract class _$TextScaleController extends $Notifier<double> {
  double build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<double, double>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<double, double>,
              double,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
