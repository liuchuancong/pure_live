// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'iptv_browse_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the browse switches, one preference each.

@ProviderFor(IptvBrowseSettingsController)
final iptvBrowseSettingsProvider = IptvBrowseSettingsControllerProvider._();

/// Owns the browse switches, one preference each.
final class IptvBrowseSettingsControllerProvider
    extends
        $NotifierProvider<IptvBrowseSettingsController, IptvBrowseSettings> {
  /// Owns the browse switches, one preference each.
  IptvBrowseSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'iptvBrowseSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$iptvBrowseSettingsControllerHash();

  @$internal
  @override
  IptvBrowseSettingsController create() => IptvBrowseSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IptvBrowseSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IptvBrowseSettings>(value),
    );
  }
}

String _$iptvBrowseSettingsControllerHash() =>
    r'ae4dff79ca6821ea564cdc074c5d34116fdf70c0';

/// Owns the browse switches, one preference each.

abstract class _$IptvBrowseSettingsController
    extends $Notifier<IptvBrowseSettings> {
  IptvBrowseSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<IptvBrowseSettings, IptvBrowseSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<IptvBrowseSettings, IptvBrowseSettings>,
              IptvBrowseSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The library's groups with their hidden flags, so a whole group can be
/// switched off without opening the browser.
///
/// The library owns the fact ([IptvLibrary.setGroupHidden]); this mirrors it
/// and writes through the same seam, which is why un-hiding a group gives
/// back exactly the line-up that was there before.

@ProviderFor(IptvGroupsController)
final iptvGroupsProvider = IptvGroupsControllerProvider._();

/// The library's groups with their hidden flags, so a whole group can be
/// switched off without opening the browser.
///
/// The library owns the fact ([IptvLibrary.setGroupHidden]); this mirrors it
/// and writes through the same seam, which is why un-hiding a group gives
/// back exactly the line-up that was there before.
final class IptvGroupsControllerProvider
    extends $NotifierProvider<IptvGroupsController, List<IptvGroupRow>> {
  /// The library's groups with their hidden flags, so a whole group can be
  /// switched off without opening the browser.
  ///
  /// The library owns the fact ([IptvLibrary.setGroupHidden]); this mirrors it
  /// and writes through the same seam, which is why un-hiding a group gives
  /// back exactly the line-up that was there before.
  IptvGroupsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'iptvGroupsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$iptvGroupsControllerHash();

  @$internal
  @override
  IptvGroupsController create() => IptvGroupsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<IptvGroupRow> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<IptvGroupRow>>(value),
    );
  }
}

String _$iptvGroupsControllerHash() =>
    r'260e93c9d156a18f080a65b6df7964da883aee2e';

/// The library's groups with their hidden flags, so a whole group can be
/// switched off without opening the browser.
///
/// The library owns the fact ([IptvLibrary.setGroupHidden]); this mirrors it
/// and writes through the same seam, which is why un-hiding a group gives
/// back exactly the line-up that was there before.

abstract class _$IptvGroupsController extends $Notifier<List<IptvGroupRow>> {
  List<IptvGroupRow> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<IptvGroupRow>, List<IptvGroupRow>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<IptvGroupRow>, List<IptvGroupRow>>,
              List<IptvGroupRow>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
