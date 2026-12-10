// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'presentation_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's fullscreen driver: media_core's own, over the current view's
/// multiview window. The per-window scope supplies a fresh driver to every
/// window, so making one window fullscreen never touches another.

@ProviderFor(fullscreenDriver)
final fullscreenDriverProvider = FullscreenDriverProvider._();

/// The app's fullscreen driver: media_core's own, over the current view's
/// multiview window. The per-window scope supplies a fresh driver to every
/// window, so making one window fullscreen never touches another.

final class FullscreenDriverProvider
    extends
        $FunctionalProvider<
          FullscreenDriver,
          FullscreenDriver,
          FullscreenDriver
        >
    with $Provider<FullscreenDriver> {
  /// The app's fullscreen driver: media_core's own, over the current view's
  /// multiview window. The per-window scope supplies a fresh driver to every
  /// window, so making one window fullscreen never touches another.
  FullscreenDriverProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'fullscreenDriverProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fullscreenDriverHash();

  @$internal
  @override
  $ProviderElement<FullscreenDriver> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FullscreenDriver create(Ref ref) {
    return fullscreenDriver(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FullscreenDriver value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FullscreenDriver>(value),
    );
  }
}

String _$fullscreenDriverHash() => r'a9f05b9ad1f4fbfe34606c664b01767a05bede54';

/// The compact window: the placement policy around the multiview backend, with
/// the z-order setting applied on every entry and live while compact.

@ProviderFor(windowsPipWindow)
final windowsPipWindowProvider = WindowsPipWindowProvider._();

/// The compact window: the placement policy around the multiview backend, with
/// the z-order setting applied on every entry and live while compact.

final class WindowsPipWindowProvider
    extends
        $FunctionalProvider<
          DisplayAwarePipWindow?,
          DisplayAwarePipWindow?,
          DisplayAwarePipWindow?
        >
    with $Provider<DisplayAwarePipWindow?> {
  /// The compact window: the placement policy around the multiview backend, with
  /// the z-order setting applied on every entry and live while compact.
  WindowsPipWindowProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'windowsPipWindowProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$windowsPipWindowHash();

  @$internal
  @override
  $ProviderElement<DisplayAwarePipWindow?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DisplayAwarePipWindow? create(Ref ref) {
    return windowsPipWindow(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DisplayAwarePipWindow? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DisplayAwarePipWindow?>(value),
    );
  }
}

String _$windowsPipWindowHash() => r'3b7eba285d9d3d22192392c37f34447991ab092e';

/// The app's picture-in-picture driver: media_core's own, on a desktop and on
/// iOS.
///
/// The watched window becomes a compact, always-shaped window on a desktop.
/// On iOS the system's window lifts the AVPlayerLayer already on screen
/// (`pip_kit`), so the app's engine and player keep running untouched.
///
/// Android's 小窗 is not one of media_core's presentation modes: in the app it
/// is the room's floating player, and over the other apps it is
/// `FloatingOverlay` — both keep this engine and its player. media_core_pip's
/// Android backend (`flutter_overlay_window`) boots a second engine that
/// registers no plugins, so none of the video backends this app ships could
/// render there; it is not offered rather than entered and failed.

@ProviderFor(pipDriver)
final pipDriverProvider = PipDriverProvider._();

/// The app's picture-in-picture driver: media_core's own, on a desktop and on
/// iOS.
///
/// The watched window becomes a compact, always-shaped window on a desktop.
/// On iOS the system's window lifts the AVPlayerLayer already on screen
/// (`pip_kit`), so the app's engine and player keep running untouched.
///
/// Android's 小窗 is not one of media_core's presentation modes: in the app it
/// is the room's floating player, and over the other apps it is
/// `FloatingOverlay` — both keep this engine and its player. media_core_pip's
/// Android backend (`flutter_overlay_window`) boots a second engine that
/// registers no plugins, so none of the video backends this app ships could
/// render there; it is not offered rather than entered and failed.

final class PipDriverProvider
    extends $FunctionalProvider<PipDriver, PipDriver, PipDriver>
    with $Provider<PipDriver> {
  /// The app's picture-in-picture driver: media_core's own, on a desktop and on
  /// iOS.
  ///
  /// The watched window becomes a compact, always-shaped window on a desktop.
  /// On iOS the system's window lifts the AVPlayerLayer already on screen
  /// (`pip_kit`), so the app's engine and player keep running untouched.
  ///
  /// Android's 小窗 is not one of media_core's presentation modes: in the app it
  /// is the room's floating player, and over the other apps it is
  /// `FloatingOverlay` — both keep this engine and its player. media_core_pip's
  /// Android backend (`flutter_overlay_window`) boots a second engine that
  /// registers no plugins, so none of the video backends this app ships could
  /// render there; it is not offered rather than entered and failed.
  PipDriverProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pipDriverProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pipDriverHash();

  @$internal
  @override
  $ProviderElement<PipDriver> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PipDriver create(Ref ref) {
    return pipDriver(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PipDriver value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PipDriver>(value),
    );
  }
}

String _$pipDriverHash() => r'25dd6942ca04b049be40a977e7137254fe2884c9';

/// The kernel's one presentation driver: the chain that routes each mode to
/// the feature driver that owns it. Disposing the chain disposes both.

@ProviderFor(presentationDriver)
final presentationDriverProvider = PresentationDriverProvider._();

/// The kernel's one presentation driver: the chain that routes each mode to
/// the feature driver that owns it. Disposing the chain disposes both.

final class PresentationDriverProvider
    extends
        $FunctionalProvider<
          PresentationDriverChain,
          PresentationDriverChain,
          PresentationDriverChain
        >
    with $Provider<PresentationDriverChain> {
  /// The kernel's one presentation driver: the chain that routes each mode to
  /// the feature driver that owns it. Disposing the chain disposes both.
  PresentationDriverProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'presentationDriverProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$presentationDriverHash();

  @$internal
  @override
  $ProviderElement<PresentationDriverChain> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PresentationDriverChain create(Ref ref) {
    return presentationDriver(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PresentationDriverChain value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PresentationDriverChain>(value),
    );
  }
}

String _$presentationDriverHash() =>
    r'ea0a534cdd45bbd68857aa0b91fb2a763a73dd72';

/// The room's presentation right now, mirrored from the drivers' own state
/// streams so a system-ended PiP or an ESC press is reflected without the
/// page's hand.

@ProviderFor(RoomPresentationController)
final roomPresentationProvider = RoomPresentationControllerProvider._();

/// The room's presentation right now, mirrored from the drivers' own state
/// streams so a system-ended PiP or an ESC press is reflected without the
/// page's hand.
final class RoomPresentationControllerProvider
    extends $NotifierProvider<RoomPresentationController, PresentationMode> {
  /// The room's presentation right now, mirrored from the drivers' own state
  /// streams so a system-ended PiP or an ESC press is reflected without the
  /// page's hand.
  RoomPresentationControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roomPresentationProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$roomPresentationControllerHash();

  @$internal
  @override
  RoomPresentationController create() => RoomPresentationController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PresentationMode value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PresentationMode>(value),
    );
  }
}

String _$roomPresentationControllerHash() =>
    r'8d08f2cea17ca670a34a84a86ab20a9f44fc7d85';

/// The room's presentation right now, mirrored from the drivers' own state
/// streams so a system-ended PiP or an ESC press is reflected without the
/// page's hand.

abstract class _$RoomPresentationController
    extends $Notifier<PresentationMode> {
  PresentationMode build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PresentationMode, PresentationMode>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PresentationMode, PresentationMode>,
              PresentationMode,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Whether the room page is filling its window without a presentation mode.
///
/// The portrait full-screen surface is the page's own layout, not one of
/// media_core's drivers: nothing outside the page can see it, yet the window
/// strip has to give way to it exactly as it does for fullscreen. The page
/// publishes that fact here so the route's chrome can follow.

@ProviderFor(RoomImmersiveController)
final roomImmersiveProvider = RoomImmersiveControllerProvider._();

/// Whether the room page is filling its window without a presentation mode.
///
/// The portrait full-screen surface is the page's own layout, not one of
/// media_core's drivers: nothing outside the page can see it, yet the window
/// strip has to give way to it exactly as it does for fullscreen. The page
/// publishes that fact here so the route's chrome can follow.
final class RoomImmersiveControllerProvider
    extends $NotifierProvider<RoomImmersiveController, bool> {
  /// Whether the room page is filling its window without a presentation mode.
  ///
  /// The portrait full-screen surface is the page's own layout, not one of
  /// media_core's drivers: nothing outside the page can see it, yet the window
  /// strip has to give way to it exactly as it does for fullscreen. The page
  /// publishes that fact here so the route's chrome can follow.
  RoomImmersiveControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roomImmersiveProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$roomImmersiveControllerHash();

  @$internal
  @override
  RoomImmersiveController create() => RoomImmersiveController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$roomImmersiveControllerHash() =>
    r'27d301c569a03edfe2a5b8c9d25bd97b9c101776';

/// Whether the room page is filling its window without a presentation mode.
///
/// The portrait full-screen surface is the page's own layout, not one of
/// media_core's drivers: nothing outside the page can see it, yet the window
/// strip has to give way to it exactly as it does for fullscreen. The page
/// publishes that fact here so the route's chrome can follow.

abstract class _$RoomImmersiveController extends $Notifier<bool> {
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
