// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shield_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the danmaku shield's rules: every edit moves the state first and
/// then writes through, so the pane answers at once and a closed store
/// only loses the persistence (the refresh settings' pattern).

@ProviderFor(ShieldRulesController)
final shieldRulesProvider = ShieldRulesControllerProvider._();

/// Owns the danmaku shield's rules: every edit moves the state first and
/// then writes through, so the pane answers at once and a closed store
/// only loses the persistence (the refresh settings' pattern).
final class ShieldRulesControllerProvider
    extends $NotifierProvider<ShieldRulesController, ShieldRules> {
  /// Owns the danmaku shield's rules: every edit moves the state first and
  /// then writes through, so the pane answers at once and a closed store
  /// only loses the persistence (the refresh settings' pattern).
  ShieldRulesControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shieldRulesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shieldRulesControllerHash();

  @$internal
  @override
  ShieldRulesController create() => ShieldRulesController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ShieldRules value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ShieldRules>(value),
    );
  }
}

String _$shieldRulesControllerHash() =>
    r'dab7309623479d7bea8e6972784c445d12aad4e4';

/// Owns the danmaku shield's rules: every edit moves the state first and
/// then writes through, so the pane answers at once and a closed store
/// only loses the persistence (the refresh settings' pattern).

abstract class _$ShieldRulesController extends $Notifier<ShieldRules> {
  ShieldRules build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ShieldRules, ShieldRules>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ShieldRules, ShieldRules>,
              ShieldRules,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
