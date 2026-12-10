// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'window_size_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The main window's size, remembered between starts and applied from the
/// General pane.
///
/// The window's place on screen is deliberately not stored here: the shell's
/// own geometry store owns placement, while this setting owns the frame the
/// viewer asked for. Applying a size centers the window on the display it is
/// already on, and a resize by the window's edges updates the stored frame so
/// the next start keeps what the viewer last chose.

@ProviderFor(WindowSizeController)
final windowSizeProvider = WindowSizeControllerProvider._();

/// The main window's size, remembered between starts and applied from the
/// General pane.
///
/// The window's place on screen is deliberately not stored here: the shell's
/// own geometry store owns placement, while this setting owns the frame the
/// viewer asked for. Applying a size centers the window on the display it is
/// already on, and a resize by the window's edges updates the stored frame so
/// the next start keeps what the viewer last chose.
final class WindowSizeControllerProvider
    extends $NotifierProvider<WindowSizeController, Size?> {
  /// The main window's size, remembered between starts and applied from the
  /// General pane.
  ///
  /// The window's place on screen is deliberately not stored here: the shell's
  /// own geometry store owns placement, while this setting owns the frame the
  /// viewer asked for. Applying a size centers the window on the display it is
  /// already on, and a resize by the window's edges updates the stored frame so
  /// the next start keeps what the viewer last chose.
  WindowSizeControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'windowSizeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$windowSizeControllerHash();

  @$internal
  @override
  WindowSizeController create() => WindowSizeController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Size? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Size?>(value),
    );
  }
}

String _$windowSizeControllerHash() =>
    r'3d950257cf39e15d69c13a66cdef9c570ddd8bf8';

/// The main window's size, remembered between starts and applied from the
/// General pane.
///
/// The window's place on screen is deliberately not stored here: the shell's
/// own geometry store owns placement, while this setting owns the frame the
/// viewer asked for. Applying a size centers the window on the display it is
/// already on, and a resize by the window's edges updates the stored frame so
/// the next start keeps what the viewer last chose.

abstract class _$WindowSizeController extends $Notifier<Size?> {
  Size? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Size?, Size?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Size?, Size?>,
              Size?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
