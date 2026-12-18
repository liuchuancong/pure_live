// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'module_player_presets.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The recipe each playback scope plays with, persisted per scope.
///
/// First boot seeds every scope from the legacy global tuning's recipe (the
/// value the old kernel page wrote), so an upgrade keeps one behaviour
/// everywhere; from then on the scopes drift independently. A scope without
/// a stored pick reads as balanced.

@ProviderFor(ModulePlayerPresetsController)
final modulePlayerPresetsProvider = ModulePlayerPresetsControllerProvider._();

/// The recipe each playback scope plays with, persisted per scope.
///
/// First boot seeds every scope from the legacy global tuning's recipe (the
/// value the old kernel page wrote), so an upgrade keeps one behaviour
/// everywhere; from then on the scopes drift independently. A scope without
/// a stored pick reads as balanced.
final class ModulePlayerPresetsControllerProvider
    extends
        $NotifierProvider<
          ModulePlayerPresetsController,
          Map<PlayerModuleScope, PlayerPresetId>
        > {
  /// The recipe each playback scope plays with, persisted per scope.
  ///
  /// First boot seeds every scope from the legacy global tuning's recipe (the
  /// value the old kernel page wrote), so an upgrade keeps one behaviour
  /// everywhere; from then on the scopes drift independently. A scope without
  /// a stored pick reads as balanced.
  ModulePlayerPresetsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'modulePlayerPresetsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$modulePlayerPresetsControllerHash();

  @$internal
  @override
  ModulePlayerPresetsController create() => ModulePlayerPresetsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<PlayerModuleScope, PlayerPresetId> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<Map<PlayerModuleScope, PlayerPresetId>>(value),
    );
  }
}

String _$modulePlayerPresetsControllerHash() =>
    r'05c393d35977eabe7287a68afb71fb8dc29a35f9';

/// The recipe each playback scope plays with, persisted per scope.
///
/// First boot seeds every scope from the legacy global tuning's recipe (the
/// value the old kernel page wrote), so an upgrade keeps one behaviour
/// everywhere; from then on the scopes drift independently. A scope without
/// a stored pick reads as balanced.

abstract class _$ModulePlayerPresetsController
    extends $Notifier<Map<PlayerModuleScope, PlayerPresetId>> {
  Map<PlayerModuleScope, PlayerPresetId> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              Map<PlayerModuleScope, PlayerPresetId>,
              Map<PlayerModuleScope, PlayerPresetId>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                Map<PlayerModuleScope, PlayerPresetId>,
                Map<PlayerModuleScope, PlayerPresetId>
              >,
              Map<PlayerModuleScope, PlayerPresetId>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
