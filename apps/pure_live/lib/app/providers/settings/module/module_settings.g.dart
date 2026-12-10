// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'module_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The selected module's settings namespace; rebuilding when the shell moves
/// to another module is what makes every settings provider read its own copy.

@ProviderFor(moduleSettings)
final moduleSettingsProvider = ModuleSettingsProvider._();

/// The selected module's settings namespace; rebuilding when the shell moves
/// to another module is what makes every settings provider read its own copy.

final class ModuleSettingsProvider
    extends $FunctionalProvider<ModuleSettings, ModuleSettings, ModuleSettings>
    with $Provider<ModuleSettings> {
  /// The selected module's settings namespace; rebuilding when the shell moves
  /// to another module is what makes every settings provider read its own copy.
  ModuleSettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'moduleSettingsProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[selectedModuleProvider],
        $allTransitiveDependencies: <ProviderOrFamily>[
          ModuleSettingsProvider.$allTransitiveDependencies0,
          ModuleSettingsProvider.$allTransitiveDependencies1,
        ],
      );

  static final $allTransitiveDependencies0 = selectedModuleProvider;
  static final $allTransitiveDependencies1 =
      SelectedModuleControllerProvider.$allTransitiveDependencies0;

  @override
  String debugGetCreateSourceHash() => _$moduleSettingsHash();

  @$internal
  @override
  $ProviderElement<ModuleSettings> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ModuleSettings create(Ref ref) {
    return moduleSettings(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ModuleSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ModuleSettings>(value),
    );
  }
}

String _$moduleSettingsHash() => r'f94670749bac4caf7332cc14e0fb7ba849db320e';
