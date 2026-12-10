// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'startup_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the Windows login-entry setting.
///
/// The operating system's registration is the source of truth, not a stored
/// boolean: the row reads the Run key, so an entry removed outside the app
/// shows as off and an entry from an earlier install is compared by target.
/// Other platforms report [StartupCapabilities.supported] false and the pane
/// hides the row.

@ProviderFor(StartupController)
final startupProvider = StartupControllerProvider._();

/// Owns the Windows login-entry setting.
///
/// The operating system's registration is the source of truth, not a stored
/// boolean: the row reads the Run key, so an entry removed outside the app
/// shows as off and an entry from an earlier install is compared by target.
/// Other platforms report [StartupCapabilities.supported] false and the pane
/// hides the row.
final class StartupControllerProvider
    extends $NotifierProvider<StartupController, StartupState> {
  /// Owns the Windows login-entry setting.
  ///
  /// The operating system's registration is the source of truth, not a stored
  /// boolean: the row reads the Run key, so an entry removed outside the app
  /// shows as off and an entry from an earlier install is compared by target.
  /// Other platforms report [StartupCapabilities.supported] false and the pane
  /// hides the row.
  StartupControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'startupProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$startupControllerHash();

  @$internal
  @override
  StartupController create() => StartupController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StartupState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StartupState>(value),
    );
  }
}

String _$startupControllerHash() => r'4a8b96525444978e98da139b12422d75f9a497f7';

/// Owns the Windows login-entry setting.
///
/// The operating system's registration is the source of truth, not a stored
/// boolean: the row reads the Run key, so an entry removed outside the app
/// shows as off and an entry from an earlier install is compared by target.
/// Other platforms report [StartupCapabilities.supported] false and the pane
/// hides the row.

abstract class _$StartupController extends $Notifier<StartupState> {
  StartupState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<StartupState, StartupState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<StartupState, StartupState>,
              StartupState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
