// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'multiview_playback.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The walls' playback owner.
///
/// One `LivePlaybackController` per assigned pane, all over the room's own
/// site lines; every pane plays, and only the selected one is unmuted. Each
/// pane keeps its own quality, line and volume: the selected pane's controls
/// switch them, the wall-level switches mute or pause every pane at once.
/// The page says when it is on screen: leaving it releases every engine (a
/// branch keeps its widgets, so disposal alone would not), coming back opens
/// the wall's rooms again. The arrangement itself stays in
/// [multiviewProvider]; this controller only follows it.

@ProviderFor(MultiviewPlaybackController)
final multiviewPlaybackProvider = MultiviewPlaybackControllerProvider._();

/// The walls' playback owner.
///
/// One `LivePlaybackController` per assigned pane, all over the room's own
/// site lines; every pane plays, and only the selected one is unmuted. Each
/// pane keeps its own quality, line and volume: the selected pane's controls
/// switch them, the wall-level switches mute or pause every pane at once.
/// The page says when it is on screen: leaving it releases every engine (a
/// branch keeps its widgets, so disposal alone would not), coming back opens
/// the wall's rooms again. The arrangement itself stays in
/// [multiviewProvider]; this controller only follows it.
final class MultiviewPlaybackControllerProvider
    extends
        $NotifierProvider<MultiviewPlaybackController, MultiviewPlaybackState> {
  /// The walls' playback owner.
  ///
  /// One `LivePlaybackController` per assigned pane, all over the room's own
  /// site lines; every pane plays, and only the selected one is unmuted. Each
  /// pane keeps its own quality, line and volume: the selected pane's controls
  /// switch them, the wall-level switches mute or pause every pane at once.
  /// The page says when it is on screen: leaving it releases every engine (a
  /// branch keeps its widgets, so disposal alone would not), coming back opens
  /// the wall's rooms again. The arrangement itself stays in
  /// [multiviewProvider]; this controller only follows it.
  MultiviewPlaybackControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'multiviewPlaybackProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[playerKernelProvider],
        $allTransitiveDependencies: <ProviderOrFamily>[
          MultiviewPlaybackControllerProvider.$allTransitiveDependencies0,
          MultiviewPlaybackControllerProvider.$allTransitiveDependencies1,
          MultiviewPlaybackControllerProvider.$allTransitiveDependencies2,
        ],
      );

  static final $allTransitiveDependencies0 = playerKernelProvider;
  static final $allTransitiveDependencies1 =
      PlayerKernelProvider.$allTransitiveDependencies0;
  static final $allTransitiveDependencies2 =
      PlayerKernelProvider.$allTransitiveDependencies1;

  @override
  String debugGetCreateSourceHash() => _$multiviewPlaybackControllerHash();

  @$internal
  @override
  MultiviewPlaybackController create() => MultiviewPlaybackController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MultiviewPlaybackState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MultiviewPlaybackState>(value),
    );
  }
}

String _$multiviewPlaybackControllerHash() =>
    r'2573eb1dcef7b55f8e66da305555474f5abb3256';

/// The walls' playback owner.
///
/// One `LivePlaybackController` per assigned pane, all over the room's own
/// site lines; every pane plays, and only the selected one is unmuted. Each
/// pane keeps its own quality, line and volume: the selected pane's controls
/// switch them, the wall-level switches mute or pause every pane at once.
/// The page says when it is on screen: leaving it releases every engine (a
/// branch keeps its widgets, so disposal alone would not), coming back opens
/// the wall's rooms again. The arrangement itself stays in
/// [multiviewProvider]; this controller only follows it.

abstract class _$MultiviewPlaybackController
    extends $Notifier<MultiviewPlaybackState> {
  MultiviewPlaybackState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<MultiviewPlaybackState, MultiviewPlaybackState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MultiviewPlaybackState, MultiviewPlaybackState>,
              MultiviewPlaybackState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The wall's structural playback projection.

@ProviderFor(multiviewPlaybackShell)
final multiviewPlaybackShellProvider = MultiviewPlaybackShellProvider._();

/// The wall's structural playback projection.

final class MultiviewPlaybackShellProvider
    extends
        $FunctionalProvider<
          MultiviewPlaybackShell,
          MultiviewPlaybackShell,
          MultiviewPlaybackShell
        >
    with $Provider<MultiviewPlaybackShell> {
  /// The wall's structural playback projection.
  MultiviewPlaybackShellProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'multiviewPlaybackShellProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[multiviewPlaybackProvider],
        $allTransitiveDependencies: <ProviderOrFamily>{
          MultiviewPlaybackShellProvider.$allTransitiveDependencies0,
          MultiviewPlaybackShellProvider.$allTransitiveDependencies1,
          MultiviewPlaybackShellProvider.$allTransitiveDependencies2,
          MultiviewPlaybackShellProvider.$allTransitiveDependencies3,
        },
      );

  static final $allTransitiveDependencies0 = multiviewPlaybackProvider;
  static final $allTransitiveDependencies1 =
      MultiviewPlaybackControllerProvider.$allTransitiveDependencies0;
  static final $allTransitiveDependencies2 =
      MultiviewPlaybackControllerProvider.$allTransitiveDependencies1;
  static final $allTransitiveDependencies3 =
      MultiviewPlaybackControllerProvider.$allTransitiveDependencies2;

  @override
  String debugGetCreateSourceHash() => _$multiviewPlaybackShellHash();

  @$internal
  @override
  $ProviderElement<MultiviewPlaybackShell> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MultiviewPlaybackShell create(Ref ref) {
    return multiviewPlaybackShell(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MultiviewPlaybackShell value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MultiviewPlaybackShell>(value),
    );
  }
}

String _$multiviewPlaybackShellHash() =>
    r'c746fe99ebf4609e71a8a9caf69165eee8120c7f';

/// One pane's complete playback, subscribed by that pane alone.

@ProviderFor(multiviewPanePlayback)
final multiviewPanePlaybackProvider = MultiviewPanePlaybackFamily._();

/// One pane's complete playback, subscribed by that pane alone.

final class MultiviewPanePlaybackProvider
    extends
        $FunctionalProvider<
          MultiviewPanePlayback?,
          MultiviewPanePlayback?,
          MultiviewPanePlayback?
        >
    with $Provider<MultiviewPanePlayback?> {
  /// One pane's complete playback, subscribed by that pane alone.
  MultiviewPanePlaybackProvider._({
    required MultiviewPanePlaybackFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'multiviewPanePlaybackProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  static final $allTransitiveDependencies0 = multiviewPlaybackProvider;
  static final $allTransitiveDependencies1 =
      MultiviewPlaybackControllerProvider.$allTransitiveDependencies0;
  static final $allTransitiveDependencies2 =
      MultiviewPlaybackControllerProvider.$allTransitiveDependencies1;
  static final $allTransitiveDependencies3 =
      MultiviewPlaybackControllerProvider.$allTransitiveDependencies2;

  @override
  String debugGetCreateSourceHash() => _$multiviewPanePlaybackHash();

  @override
  String toString() {
    return r'multiviewPanePlaybackProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<MultiviewPanePlayback?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MultiviewPanePlayback? create(Ref ref) {
    final argument = this.argument as int;
    return multiviewPanePlayback(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MultiviewPanePlayback? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MultiviewPanePlayback?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is MultiviewPanePlaybackProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$multiviewPanePlaybackHash() =>
    r'73be8f550d7e878947da3125c21d95e1e55e4cda';

/// One pane's complete playback, subscribed by that pane alone.

final class MultiviewPanePlaybackFamily extends $Family
    with $FunctionalFamilyOverride<MultiviewPanePlayback?, int> {
  MultiviewPanePlaybackFamily._()
    : super(
        retry: null,
        name: r'multiviewPanePlaybackProvider',
        dependencies: <ProviderOrFamily>[multiviewPlaybackProvider],
        $allTransitiveDependencies: <ProviderOrFamily>{
          MultiviewPanePlaybackProvider.$allTransitiveDependencies0,
          MultiviewPanePlaybackProvider.$allTransitiveDependencies1,
          MultiviewPanePlaybackProvider.$allTransitiveDependencies2,
          MultiviewPanePlaybackProvider.$allTransitiveDependencies3,
        },
        isAutoDispose: false,
      );

  /// One pane's complete playback, subscribed by that pane alone.

  MultiviewPanePlaybackProvider call(int slot) =>
      MultiviewPanePlaybackProvider._(argument: slot, from: this);

  @override
  String toString() => r'multiviewPanePlaybackProvider';
}
