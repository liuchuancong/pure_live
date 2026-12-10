// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tv_preferences.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the TV menu switch.

@ProviderFor(TvMenuExpandedController)
final tvMenuExpandedProvider = TvMenuExpandedControllerProvider._();

/// Owns the TV menu switch.
final class TvMenuExpandedControllerProvider
    extends $NotifierProvider<TvMenuExpandedController, bool> {
  /// Owns the TV menu switch.
  TvMenuExpandedControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tvMenuExpandedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tvMenuExpandedControllerHash();

  @$internal
  @override
  TvMenuExpandedController create() => TvMenuExpandedController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$tvMenuExpandedControllerHash() =>
    r'646f21ba23097def5f7c2c912d136c72267c7503';

/// Owns the TV menu switch.

abstract class _$TvMenuExpandedController extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
