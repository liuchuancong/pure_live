// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'window_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The windows this process opened. One instance is shared by every view.

@ProviderFor(secondaryWindows)
final secondaryWindowsProvider = SecondaryWindowsProvider._();

/// The windows this process opened. One instance is shared by every view.

final class SecondaryWindowsProvider
    extends
        $FunctionalProvider<
          SecondaryWindows?,
          SecondaryWindows?,
          SecondaryWindows?
        >
    with $Provider<SecondaryWindows?> {
  /// The windows this process opened. One instance is shared by every view.
  SecondaryWindowsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'secondaryWindowsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$secondaryWindowsHash();

  @$internal
  @override
  $ProviderElement<SecondaryWindows?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SecondaryWindows? create(Ref ref) {
    return secondaryWindows(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SecondaryWindows? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SecondaryWindows?>(value),
    );
  }
}

String _$secondaryWindowsHash() => r'41c1b0d77f96bda126d9dc2c0a44e1bf64f77eb3';

/// The process's live window table, shared by every view.

@ProviderFor(desktopWindowRegistry)
final desktopWindowRegistryProvider = DesktopWindowRegistryProvider._();

/// The process's live window table, shared by every view.

final class DesktopWindowRegistryProvider
    extends
        $FunctionalProvider<
          DesktopWindowRegistry,
          DesktopWindowRegistry,
          DesktopWindowRegistry
        >
    with $Provider<DesktopWindowRegistry> {
  /// The process's live window table, shared by every view.
  DesktopWindowRegistryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'desktopWindowRegistryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$desktopWindowRegistryHash();

  @$internal
  @override
  $ProviderElement<DesktopWindowRegistry> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DesktopWindowRegistry create(Ref ref) {
    return desktopWindowRegistry(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DesktopWindowRegistry value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DesktopWindowRegistry>(value),
    );
  }
}

String _$desktopWindowRegistryHash() =>
    r'c8f79a7c96bbdc85fcec9be3f5f1573406a2af2a';

/// Whether this view is the application's primary window. The primary owns
/// the tray, the close policy and the process lifetime.

@ProviderFor(isPrimaryWindow)
final isPrimaryWindowProvider = IsPrimaryWindowProvider._();

/// Whether this view is the application's primary window. The primary owns
/// the tray, the close policy and the process lifetime.

final class IsPrimaryWindowProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether this view is the application's primary window. The primary owns
  /// the tray, the close policy and the process lifetime.
  IsPrimaryWindowProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'isPrimaryWindowProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$isPrimaryWindowHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return isPrimaryWindow(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$isPrimaryWindowHash() => r'737b9c52485e04cb8a7d4811a39892b2f9f9c1c3';

/// This view's id, for diagnostics. Every window shares the isolate, so the
/// id names a view, never a separate engine.

@ProviderFor(windowId)
final windowIdProvider = WindowIdProvider._();

/// This view's id, for diagnostics. Every window shares the isolate, so the
/// id names a view, never a separate engine.

final class WindowIdProvider
    extends $FunctionalProvider<String?, String?, String?>
    with $Provider<String?> {
  /// This view's id, for diagnostics. Every window shares the isolate, so the
  /// id names a view, never a separate engine.
  WindowIdProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'windowIdProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$windowIdHash();

  @$internal
  @override
  $ProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String? create(Ref ref) {
    return windowId(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$windowIdHash() => r'3104ca220b81693f5f53cea9dc55c0113fb2e222';

/// The main window's host, or null where the form factor has no window
/// (a phone, a tablet, a TV). The desktop caption and every window verb
/// route through this; only the bootstrap can build one, so `main`
/// overrides this.

@ProviderFor(windowHost)
final windowHostProvider = WindowHostProvider._();

/// The main window's host, or null where the form factor has no window
/// (a phone, a tablet, a TV). The desktop caption and every window verb
/// route through this; only the bootstrap can build one, so `main`
/// overrides this.

final class WindowHostProvider
    extends $FunctionalProvider<WindowHost?, WindowHost?, WindowHost?>
    with $Provider<WindowHost?> {
  /// The main window's host, or null where the form factor has no window
  /// (a phone, a tablet, a TV). The desktop caption and every window verb
  /// route through this; only the bootstrap can build one, so `main`
  /// overrides this.
  WindowHostProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'windowHostProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$windowHostHash();

  @$internal
  @override
  $ProviderElement<WindowHost?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  WindowHost? create(Ref ref) {
    return windowHost(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WindowHost? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WindowHost?>(value),
    );
  }
}

String _$windowHostHash() => r'f18b83174e74eb25e5e55666c411ba2388f35bdd';

/// The host, non-null: only the desktop shell reads this, and a desktop
/// run always boots with one.

@ProviderFor(desktopWindowHost)
final desktopWindowHostProvider = DesktopWindowHostProvider._();

/// The host, non-null: only the desktop shell reads this, and a desktop
/// run always boots with one.

final class DesktopWindowHostProvider
    extends $FunctionalProvider<WindowHost, WindowHost, WindowHost>
    with $Provider<WindowHost> {
  /// The host, non-null: only the desktop shell reads this, and a desktop
  /// run always boots with one.
  DesktopWindowHostProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'desktopWindowHostProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$desktopWindowHostHash();

  @$internal
  @override
  $ProviderElement<WindowHost> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  WindowHost create(Ref ref) {
    return desktopWindowHost(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WindowHost value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WindowHost>(value),
    );
  }
}

String _$desktopWindowHostHash() => r'f5d18c19825eeadc4704d15637adc47f8d554b7c';

/// Tracks the window's maximised state so the caption can swap its glyph.

@ProviderFor(MaximizedController)
final maximizedProvider = MaximizedControllerProvider._();

/// Tracks the window's maximised state so the caption can swap its glyph.
final class MaximizedControllerProvider
    extends $NotifierProvider<MaximizedController, bool> {
  /// Tracks the window's maximised state so the caption can swap its glyph.
  MaximizedControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'maximizedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$maximizedControllerHash();

  @$internal
  @override
  MaximizedController create() => MaximizedController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$maximizedControllerHash() =>
    r'65ea4f2dedb4307074174dfe3cf60122352d8bb2';

/// Tracks the window's maximised state so the caption can swap its glyph.

abstract class _$MaximizedController extends $Notifier<bool> {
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
