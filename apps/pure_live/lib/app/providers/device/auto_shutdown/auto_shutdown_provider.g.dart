// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auto_shutdown_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the automatic shutdown countdown and its persisted choice.

@ProviderFor(AutoShutdownController)
final autoShutdownProvider = AutoShutdownControllerProvider._();

/// Owns the automatic shutdown countdown and its persisted choice.
final class AutoShutdownControllerProvider
    extends $NotifierProvider<AutoShutdownController, AutoShutdownState> {
  /// Owns the automatic shutdown countdown and its persisted choice.
  AutoShutdownControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'autoShutdownProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$autoShutdownControllerHash();

  @$internal
  @override
  AutoShutdownController create() => AutoShutdownController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AutoShutdownState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AutoShutdownState>(value),
    );
  }
}

String _$autoShutdownControllerHash() =>
    r'c7ae515f95c6afbe9dcfa5ad301f2ef3e3ba6bfb';

/// Owns the automatic shutdown countdown and its persisted choice.

abstract class _$AutoShutdownController extends $Notifier<AutoShutdownState> {
  AutoShutdownState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AutoShutdownState, AutoShutdownState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AutoShutdownState, AutoShutdownState>,
              AutoShutdownState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
