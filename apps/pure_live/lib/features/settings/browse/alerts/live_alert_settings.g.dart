// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'live_alert_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the live-alert switch and its tag filter.

@ProviderFor(LiveAlertSettingsController)
final liveAlertSettingsProvider = LiveAlertSettingsControllerProvider._();

/// Owns the live-alert switch and its tag filter.
final class LiveAlertSettingsControllerProvider
    extends $NotifierProvider<LiveAlertSettingsController, LiveAlertSettings> {
  /// Owns the live-alert switch and its tag filter.
  LiveAlertSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'liveAlertSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$liveAlertSettingsControllerHash();

  @$internal
  @override
  LiveAlertSettingsController create() => LiveAlertSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LiveAlertSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LiveAlertSettings>(value),
    );
  }
}

String _$liveAlertSettingsControllerHash() =>
    r'6586f16010e5317fc9218df97a4afeae889f5ac8';

/// Owns the live-alert switch and its tag filter.

abstract class _$LiveAlertSettingsController
    extends $Notifier<LiveAlertSettings> {
  LiveAlertSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<LiveAlertSettings, LiveAlertSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<LiveAlertSettings, LiveAlertSettings>,
              LiveAlertSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
