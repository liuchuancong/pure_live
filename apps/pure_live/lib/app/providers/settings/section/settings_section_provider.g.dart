// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_section_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The settings section on screen: the shell's sidebar shows the sections
/// as its own menu while the settings destination is selected, and the
/// settings page renders this one beside it.
///
/// One provider rather than the page's own state, because the menu and the
/// pane live on opposite sides of the shell now — the sidebar picks, the
/// page follows.

@ProviderFor(SettingsSectionController)
final settingsSectionProvider = SettingsSectionControllerProvider._();

/// The settings section on screen: the shell's sidebar shows the sections
/// as its own menu while the settings destination is selected, and the
/// settings page renders this one beside it.
///
/// One provider rather than the page's own state, because the menu and the
/// pane live on opposite sides of the shell now — the sidebar picks, the
/// page follows.
final class SettingsSectionControllerProvider
    extends $NotifierProvider<SettingsSectionController, SettingsSection> {
  /// The settings section on screen: the shell's sidebar shows the sections
  /// as its own menu while the settings destination is selected, and the
  /// settings page renders this one beside it.
  ///
  /// One provider rather than the page's own state, because the menu and the
  /// pane live on opposite sides of the shell now — the sidebar picks, the
  /// page follows.
  SettingsSectionControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'settingsSectionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsSectionControllerHash();

  @$internal
  @override
  SettingsSectionController create() => SettingsSectionController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SettingsSection value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SettingsSection>(value),
    );
  }
}

String _$settingsSectionControllerHash() =>
    r'6617e31a40fb3fadad4f232398f65d612f09efd3';

/// The settings section on screen: the shell's sidebar shows the sections
/// as its own menu while the settings destination is selected, and the
/// settings page renders this one beside it.
///
/// One provider rather than the page's own state, because the menu and the
/// pane live on opposite sides of the shell now — the sidebar picks, the
/// page follows.

abstract class _$SettingsSectionController extends $Notifier<SettingsSection> {
  SettingsSection build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SettingsSection, SettingsSection>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SettingsSection, SettingsSection>,
              SettingsSection,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The settings category on screen: the desktop sidebar and the phone's
/// settings page list these first, and a category's page lists its sections.

@ProviderFor(SettingsCategoryController)
final settingsCategoryProvider = SettingsCategoryControllerProvider._();

/// The settings category on screen: the desktop sidebar and the phone's
/// settings page list these first, and a category's page lists its sections.
final class SettingsCategoryControllerProvider
    extends $NotifierProvider<SettingsCategoryController, String> {
  /// The settings category on screen: the desktop sidebar and the phone's
  /// settings page list these first, and a category's page lists its sections.
  SettingsCategoryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'settingsCategoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsCategoryControllerHash();

  @$internal
  @override
  SettingsCategoryController create() => SettingsCategoryController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$settingsCategoryControllerHash() =>
    r'90f9e51acebd4b2738d94b15956c2e7e8ea612a5';

/// The settings category on screen: the desktop sidebar and the phone's
/// settings page list these first, and a category's page lists its sections.

abstract class _$SettingsCategoryController extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String, String>,
              String,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Whether the settings surface is showing a section below its category:
/// false means the category's own page, true one of its section pages.

@ProviderFor(SettingsSectionOpenController)
final settingsSectionOpenProvider = SettingsSectionOpenControllerProvider._();

/// Whether the settings surface is showing a section below its category:
/// false means the category's own page, true one of its section pages.
final class SettingsSectionOpenControllerProvider
    extends $NotifierProvider<SettingsSectionOpenController, bool> {
  /// Whether the settings surface is showing a section below its category:
  /// false means the category's own page, true one of its section pages.
  SettingsSectionOpenControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'settingsSectionOpenProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsSectionOpenControllerHash();

  @$internal
  @override
  SettingsSectionOpenController create() => SettingsSectionOpenController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$settingsSectionOpenControllerHash() =>
    r'8c8c5932ca03de47280914ac7956d128c7202496';

/// Whether the settings surface is showing a section below its category:
/// false means the category's own page, true one of its section pages.

abstract class _$SettingsSectionOpenController extends $Notifier<bool> {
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
