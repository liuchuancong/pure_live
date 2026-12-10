// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tray_playback.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(TrayPlaybackRegistry)
final trayPlaybackRegistryProvider = TrayPlaybackRegistryProvider._();

final class TrayPlaybackRegistryProvider
    extends $NotifierProvider<TrayPlaybackRegistry, List<TrayPlaybackSession>> {
  TrayPlaybackRegistryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trayPlaybackRegistryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trayPlaybackRegistryHash();

  @$internal
  @override
  TrayPlaybackRegistry create() => TrayPlaybackRegistry();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<TrayPlaybackSession> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<TrayPlaybackSession>>(value),
    );
  }
}

String _$trayPlaybackRegistryHash() =>
    r'b46479ddc286ce98df8704b31f07daafd8dc62a8';

abstract class _$TrayPlaybackRegistry
    extends $Notifier<List<TrayPlaybackSession>> {
  List<TrayPlaybackSession> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<List<TrayPlaybackSession>, List<TrayPlaybackSession>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<TrayPlaybackSession>, List<TrayPlaybackSession>>,
              List<TrayPlaybackSession>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
