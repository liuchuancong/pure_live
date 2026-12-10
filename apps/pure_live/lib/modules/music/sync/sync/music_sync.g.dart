// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_sync.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The sync session's controller.

@ProviderFor(MusicSyncController)
final musicSyncProvider = MusicSyncControllerProvider._();

/// The sync session's controller.
final class MusicSyncControllerProvider
    extends $NotifierProvider<MusicSyncController, MusicSyncState> {
  /// The sync session's controller.
  MusicSyncControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSyncControllerHash();

  @$internal
  @override
  MusicSyncController create() => MusicSyncController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicSyncState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicSyncState>(value),
    );
  }
}

String _$musicSyncControllerHash() =>
    r'47fdd10a5179f2b76f3c350b6b0191c7a703be7a';

/// The sync session's controller.

abstract class _$MusicSyncController extends $Notifier<MusicSyncState> {
  MusicSyncState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MusicSyncState, MusicSyncState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MusicSyncState, MusicSyncState>,
              MusicSyncState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
