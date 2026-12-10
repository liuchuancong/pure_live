// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'toolbox_controllers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The link tool's requests (the reference's `ToolboxController`, cut to
/// what this codebase can do): a resolve walks every registered site's
/// [LiveLinkResolver] in registration order — a link a site does not own is
/// refused without a request, so the walk costs one real request at most —
/// and the first room wins.
///
/// A newer resolve replaces an older one: answers from a superseded run are
/// dropped, not written over the newer one's state.

@ProviderFor(LinkToolController)
final linkToolProvider = LinkToolControllerProvider._();

/// The link tool's requests (the reference's `ToolboxController`, cut to
/// what this codebase can do): a resolve walks every registered site's
/// [LiveLinkResolver] in registration order — a link a site does not own is
/// refused without a request, so the walk costs one real request at most —
/// and the first room wins.
///
/// A newer resolve replaces an older one: answers from a superseded run are
/// dropped, not written over the newer one's state.
final class LinkToolControllerProvider
    extends $NotifierProvider<LinkToolController, LinkToolState> {
  /// The link tool's requests (the reference's `ToolboxController`, cut to
  /// what this codebase can do): a resolve walks every registered site's
  /// [LiveLinkResolver] in registration order — a link a site does not own is
  /// refused without a request, so the walk costs one real request at most —
  /// and the first room wins.
  ///
  /// A newer resolve replaces an older one: answers from a superseded run are
  /// dropped, not written over the newer one's state.
  LinkToolControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'linkToolProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$linkToolControllerHash();

  @$internal
  @override
  LinkToolController create() => LinkToolController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LinkToolState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LinkToolState>(value),
    );
  }
}

String _$linkToolControllerHash() =>
    r'7a0d379802b2155560dea0fc44d21f9dc4982a97';

/// The link tool's requests (the reference's `ToolboxController`, cut to
/// what this codebase can do): a resolve walks every registered site's
/// [LiveLinkResolver] in registration order — a link a site does not own is
/// refused without a request, so the walk costs one real request at most —
/// and the first room wins.
///
/// A newer resolve replaces an older one: answers from a superseded run are
/// dropped, not written over the newer one's state.

abstract class _$LinkToolController extends $Notifier<LinkToolState> {
  LinkToolState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<LinkToolState, LinkToolState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<LinkToolState, LinkToolState>,
              LinkToolState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Tests the platforms' endpoints the way the network tool does — the
/// discovery feed, else the hot list — for one platform on demand or for
/// every probe-able platform in a bounded sweep.

@ProviderFor(PlatformProbeController)
final platformProbeProvider = PlatformProbeControllerProvider._();

/// Tests the platforms' endpoints the way the network tool does — the
/// discovery feed, else the hot list — for one platform on demand or for
/// every probe-able platform in a bounded sweep.
final class PlatformProbeControllerProvider
    extends $NotifierProvider<PlatformProbeController, PlatformProbeState> {
  /// Tests the platforms' endpoints the way the network tool does — the
  /// discovery feed, else the hot list — for one platform on demand or for
  /// every probe-able platform in a bounded sweep.
  PlatformProbeControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'platformProbeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$platformProbeControllerHash();

  @$internal
  @override
  PlatformProbeController create() => PlatformProbeController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlatformProbeState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlatformProbeState>(value),
    );
  }
}

String _$platformProbeControllerHash() =>
    r'48ad3ecef5dde963fee38ba81c16161830762479';

/// Tests the platforms' endpoints the way the network tool does — the
/// discovery feed, else the hot list — for one platform on demand or for
/// every probe-able platform in a bounded sweep.

abstract class _$PlatformProbeController extends $Notifier<PlatformProbeState> {
  PlatformProbeState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PlatformProbeState, PlatformProbeState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PlatformProbeState, PlatformProbeState>,
              PlatformProbeState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
