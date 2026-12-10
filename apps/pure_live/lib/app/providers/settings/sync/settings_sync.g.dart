// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_sync.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The revision a window is on.

@ProviderFor(SettingsRevisionController)
final settingsRevisionProvider = SettingsRevisionControllerProvider._();

/// The revision a window is on.
final class SettingsRevisionControllerProvider
    extends $NotifierProvider<SettingsRevisionController, int> {
  /// The revision a window is on.
  SettingsRevisionControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'settingsRevisionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsRevisionControllerHash();

  @$internal
  @override
  SettingsRevisionController create() => SettingsRevisionController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$settingsRevisionControllerHash() =>
    r'5dbe5ea743dc5a1c48d0bf1fabaf3fadda743dde';

/// The revision a window is on.

abstract class _$SettingsRevisionController extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
