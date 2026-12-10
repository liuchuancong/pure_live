// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'floating_window_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the floating window's size.

@ProviderFor(FloatingWindowController)
final floatingWindowSettingsProvider = FloatingWindowControllerProvider._();

/// Owns the floating window's size.
final class FloatingWindowControllerProvider
    extends
        $NotifierProvider<FloatingWindowController, FloatingWindowSettings> {
  /// Owns the floating window's size.
  FloatingWindowControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'floatingWindowSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$floatingWindowControllerHash();

  @$internal
  @override
  FloatingWindowController create() => FloatingWindowController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FloatingWindowSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FloatingWindowSettings>(value),
    );
  }
}

String _$floatingWindowControllerHash() =>
    r'14537713fe188f1606d96bfcd43b3ee55c2ffcab';

/// Owns the floating window's size.

abstract class _$FloatingWindowController
    extends $Notifier<FloatingWindowSettings> {
  FloatingWindowSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<FloatingWindowSettings, FloatingWindowSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FloatingWindowSettings, FloatingWindowSettings>,
              FloatingWindowSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
