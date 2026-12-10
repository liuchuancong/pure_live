// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_refresh_rate.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Feeds the playing room's frame rate into `DisplayRefreshRateController`.

@ProviderFor(RoomRefreshRateController)
final roomRefreshRateProvider = RoomRefreshRateControllerProvider._();

/// Feeds the playing room's frame rate into `DisplayRefreshRateController`.
final class RoomRefreshRateControllerProvider
    extends $NotifierProvider<RoomRefreshRateController, void> {
  /// Feeds the playing room's frame rate into `DisplayRefreshRateController`.
  RoomRefreshRateControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roomRefreshRateProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[roomProvider],
        $allTransitiveDependencies: <ProviderOrFamily>{
          RoomRefreshRateControllerProvider.$allTransitiveDependencies0,
          RoomRefreshRateControllerProvider.$allTransitiveDependencies1,
          RoomRefreshRateControllerProvider.$allTransitiveDependencies2,
          RoomRefreshRateControllerProvider.$allTransitiveDependencies3,
        },
      );

  static final $allTransitiveDependencies0 = roomProvider;
  static final $allTransitiveDependencies1 =
      RoomControllerProvider.$allTransitiveDependencies0;
  static final $allTransitiveDependencies2 =
      RoomControllerProvider.$allTransitiveDependencies1;
  static final $allTransitiveDependencies3 =
      RoomControllerProvider.$allTransitiveDependencies2;

  @override
  String debugGetCreateSourceHash() => _$roomRefreshRateControllerHash();

  @$internal
  @override
  RoomRefreshRateController create() => RoomRefreshRateController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$roomRefreshRateControllerHash() =>
    r'82e5cf10c9b995a3fc5228ebe66c595fd0d0521b';

/// Feeds the playing room's frame rate into `DisplayRefreshRateController`.

abstract class _$RoomRefreshRateController extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
