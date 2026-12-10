// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'player_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The module's player kernel: the mpv backend registered, the presentation
/// chain attached (fullscreen, window fullscreen and PiP), ready to hand a
/// controller to any page of the module on screen.
///
/// `MediaKitPlayerAdapter.ensureInitialized` runs once at boot (the app's
/// bootstrap calls [primePlayerEngine] before the first frame). The kernel
/// itself is rebuilt when the shell moves to another module: the outgoing
/// kernel is disposed with every handle it owns, so no player survives the
/// sandbox wall, and the incoming module starts a fresh one.

@ProviderFor(playerKernel)
final playerKernelProvider = PlayerKernelProvider._();

/// The module's player kernel: the mpv backend registered, the presentation
/// chain attached (fullscreen, window fullscreen and PiP), ready to hand a
/// controller to any page of the module on screen.
///
/// `MediaKitPlayerAdapter.ensureInitialized` runs once at boot (the app's
/// bootstrap calls [primePlayerEngine] before the first frame). The kernel
/// itself is rebuilt when the shell moves to another module: the outgoing
/// kernel is disposed with every handle it owns, so no player survives the
/// sandbox wall, and the incoming module starts a fresh one.

final class PlayerKernelProvider
    extends $FunctionalProvider<PlayerKernel, PlayerKernel, PlayerKernel>
    with $Provider<PlayerKernel> {
  /// The module's player kernel: the mpv backend registered, the presentation
  /// chain attached (fullscreen, window fullscreen and PiP), ready to hand a
  /// controller to any page of the module on screen.
  ///
  /// `MediaKitPlayerAdapter.ensureInitialized` runs once at boot (the app's
  /// bootstrap calls [primePlayerEngine] before the first frame). The kernel
  /// itself is rebuilt when the shell moves to another module: the outgoing
  /// kernel is disposed with every handle it owns, so no player survives the
  /// sandbox wall, and the incoming module starts a fresh one.
  PlayerKernelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playerKernelProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[selectedModuleProvider],
        $allTransitiveDependencies: <ProviderOrFamily>[
          PlayerKernelProvider.$allTransitiveDependencies0,
          PlayerKernelProvider.$allTransitiveDependencies1,
        ],
      );

  static final $allTransitiveDependencies0 = selectedModuleProvider;
  static final $allTransitiveDependencies1 =
      SelectedModuleControllerProvider.$allTransitiveDependencies0;

  @override
  String debugGetCreateSourceHash() => _$playerKernelHash();

  @$internal
  @override
  $ProviderElement<PlayerKernel> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlayerKernel create(Ref ref) {
    return playerKernel(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlayerKernel value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlayerKernel>(value),
    );
  }
}

String _$playerKernelHash() => r'01a8e55749f221ab19c3984dc5598737e8accd41';

/// The hover previews' own player kernel: one per module, over the same
/// primed engine, deliberately kept apart from the module's room kernel.
///
/// A card's preview plays on [previewKernelProvider] rather than
/// [playerKernelProvider] for two reasons. A playing handle attaches to the
/// process's system media session, so a preview would take the smtc over
/// from what the viewer is actually listening to; this kernel opts out.
/// And the room kernel refuses a create while earlier releases are still
/// draining, so a pointer walked fast across a wall of cards could leave the
/// very player the viewer was about to open waiting on previews it never
/// watched. No pool, no recovery either: a preview that failed has a cover
/// to fall back to, and the next hover starts fresh.

@ProviderFor(previewKernel)
final previewKernelProvider = PreviewKernelProvider._();

/// The hover previews' own player kernel: one per module, over the same
/// primed engine, deliberately kept apart from the module's room kernel.
///
/// A card's preview plays on [previewKernelProvider] rather than
/// [playerKernelProvider] for two reasons. A playing handle attaches to the
/// process's system media session, so a preview would take the smtc over
/// from what the viewer is actually listening to; this kernel opts out.
/// And the room kernel refuses a create while earlier releases are still
/// draining, so a pointer walked fast across a wall of cards could leave the
/// very player the viewer was about to open waiting on previews it never
/// watched. No pool, no recovery either: a preview that failed has a cover
/// to fall back to, and the next hover starts fresh.

final class PreviewKernelProvider
    extends $FunctionalProvider<PlayerKernel, PlayerKernel, PlayerKernel>
    with $Provider<PlayerKernel> {
  /// The hover previews' own player kernel: one per module, over the same
  /// primed engine, deliberately kept apart from the module's room kernel.
  ///
  /// A card's preview plays on [previewKernelProvider] rather than
  /// [playerKernelProvider] for two reasons. A playing handle attaches to the
  /// process's system media session, so a preview would take the smtc over
  /// from what the viewer is actually listening to; this kernel opts out.
  /// And the room kernel refuses a create while earlier releases are still
  /// draining, so a pointer walked fast across a wall of cards could leave the
  /// very player the viewer was about to open waiting on previews it never
  /// watched. No pool, no recovery either: a preview that failed has a cover
  /// to fall back to, and the next hover starts fresh.
  PreviewKernelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'previewKernelProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[selectedModuleProvider],
        $allTransitiveDependencies: <ProviderOrFamily>[
          PreviewKernelProvider.$allTransitiveDependencies0,
          PreviewKernelProvider.$allTransitiveDependencies1,
        ],
      );

  static final $allTransitiveDependencies0 = selectedModuleProvider;
  static final $allTransitiveDependencies1 =
      SelectedModuleControllerProvider.$allTransitiveDependencies0;

  @override
  String debugGetCreateSourceHash() => _$previewKernelHash();

  @$internal
  @override
  $ProviderElement<PlayerKernel> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlayerKernel create(Ref ref) {
    return previewKernel(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlayerKernel value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlayerKernel>(value),
    );
  }
}

String _$previewKernelHash() => r'ba97fa20cfe88740e8a72e88ce590ad912f8d507';

/// The floating mini window's own player kernel: one for the whole app,
/// deliberately outside the module wall.
///
/// A handoff (小窗播放) has to outlive the page that handed its picture
/// over — and that page's module kernel dies the moment the shell moves to
/// another module, taking every handle it owns with it. This kernel watches
/// nothing, so it stands for as long as the app does; the floating window
/// opens its handle here, releases it when it closes, and the provider's
/// `onDispose` sweeps whatever a crash left behind. No presentation chain:
/// the mini window owns no fullscreen modes.

@ProviderFor(floatingVideoKernel)
final floatingVideoKernelProvider = FloatingVideoKernelProvider._();

/// The floating mini window's own player kernel: one for the whole app,
/// deliberately outside the module wall.
///
/// A handoff (小窗播放) has to outlive the page that handed its picture
/// over — and that page's module kernel dies the moment the shell moves to
/// another module, taking every handle it owns with it. This kernel watches
/// nothing, so it stands for as long as the app does; the floating window
/// opens its handle here, releases it when it closes, and the provider's
/// `onDispose` sweeps whatever a crash left behind. No presentation chain:
/// the mini window owns no fullscreen modes.

final class FloatingVideoKernelProvider
    extends $FunctionalProvider<PlayerKernel, PlayerKernel, PlayerKernel>
    with $Provider<PlayerKernel> {
  /// The floating mini window's own player kernel: one for the whole app,
  /// deliberately outside the module wall.
  ///
  /// A handoff (小窗播放) has to outlive the page that handed its picture
  /// over — and that page's module kernel dies the moment the shell moves to
  /// another module, taking every handle it owns with it. This kernel watches
  /// nothing, so it stands for as long as the app does; the floating window
  /// opens its handle here, releases it when it closes, and the provider's
  /// `onDispose` sweeps whatever a crash left behind. No presentation chain:
  /// the mini window owns no fullscreen modes.
  FloatingVideoKernelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'floatingVideoKernelProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$floatingVideoKernelHash();

  @$internal
  @override
  $ProviderElement<PlayerKernel> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlayerKernel create(Ref ref) {
    return floatingVideoKernel(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlayerKernel value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlayerKernel>(value),
    );
  }
}

String _$floatingVideoKernelHash() =>
    r'05bfcf196c59cfefe390cc412e629b985e9d3ef1';

/// The app's one [RoomPlaybackStandby] (one per provider scope, so tests
/// never share one).

@ProviderFor(roomPlaybackStandby)
final roomPlaybackStandbyProvider = RoomPlaybackStandbyProvider._();

/// The app's one [RoomPlaybackStandby] (one per provider scope, so tests
/// never share one).

final class RoomPlaybackStandbyProvider
    extends
        $FunctionalProvider<
          RoomPlaybackStandby,
          RoomPlaybackStandby,
          RoomPlaybackStandby
        >
    with $Provider<RoomPlaybackStandby> {
  /// The app's one [RoomPlaybackStandby] (one per provider scope, so tests
  /// never share one).
  RoomPlaybackStandbyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roomPlaybackStandbyProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[selectedModuleProvider],
        $allTransitiveDependencies: <ProviderOrFamily>[
          RoomPlaybackStandbyProvider.$allTransitiveDependencies0,
          RoomPlaybackStandbyProvider.$allTransitiveDependencies1,
        ],
      );

  static final $allTransitiveDependencies0 = selectedModuleProvider;
  static final $allTransitiveDependencies1 =
      SelectedModuleControllerProvider.$allTransitiveDependencies0;

  @override
  String debugGetCreateSourceHash() => _$roomPlaybackStandbyHash();

  @$internal
  @override
  $ProviderElement<RoomPlaybackStandby> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RoomPlaybackStandby create(Ref ref) {
    return roomPlaybackStandby(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RoomPlaybackStandby value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RoomPlaybackStandby>(value),
    );
  }
}

String _$roomPlaybackStandbyHash() =>
    r'd7ac158efdd2958008ae441679a810e7df1284ad';
