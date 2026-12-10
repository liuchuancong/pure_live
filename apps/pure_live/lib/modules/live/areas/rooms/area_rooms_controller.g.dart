// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'area_rooms_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// One open area's rooms feed: the home feed's own contract — the page asks
/// for the first rooms and every next page, the controller never loads from
/// inside its own build, and a stale answer (the page moved to another
/// area) is dropped.
///
/// The walk asks the platform's own request window (`areaRequestSize`) with
/// its cursor where it has one and dedupes across pages; the desktop pager
/// slices the accumulated rooms locally, so fixed 120-room pages (Huya)
/// and 30-room ones (Douyu) page the same way.
///
/// Rooms that cannot play here stay out of the shown list unless the
/// viewer shows them (the reference's `showUnplayableInDiscover`), but they
/// stay in the fetched catalogue: the filter is re-applied in place, never
/// by asking the platform again.

@ProviderFor(AreaRoomsController)
final areaRoomsProvider = AreaRoomsControllerProvider._();

/// One open area's rooms feed: the home feed's own contract — the page asks
/// for the first rooms and every next page, the controller never loads from
/// inside its own build, and a stale answer (the page moved to another
/// area) is dropped.
///
/// The walk asks the platform's own request window (`areaRequestSize`) with
/// its cursor where it has one and dedupes across pages; the desktop pager
/// slices the accumulated rooms locally, so fixed 120-room pages (Huya)
/// and 30-room ones (Douyu) page the same way.
///
/// Rooms that cannot play here stay out of the shown list unless the
/// viewer shows them (the reference's `showUnplayableInDiscover`), but they
/// stay in the fetched catalogue: the filter is re-applied in place, never
/// by asking the platform again.
final class AreaRoomsControllerProvider
    extends $NotifierProvider<AreaRoomsController, AreaRoomsState?> {
  /// One open area's rooms feed: the home feed's own contract — the page asks
  /// for the first rooms and every next page, the controller never loads from
  /// inside its own build, and a stale answer (the page moved to another
  /// area) is dropped.
  ///
  /// The walk asks the platform's own request window (`areaRequestSize`) with
  /// its cursor where it has one and dedupes across pages; the desktop pager
  /// slices the accumulated rooms locally, so fixed 120-room pages (Huya)
  /// and 30-room ones (Douyu) page the same way.
  ///
  /// Rooms that cannot play here stay out of the shown list unless the
  /// viewer shows them (the reference's `showUnplayableInDiscover`), but they
  /// stay in the fetched catalogue: the filter is re-applied in place, never
  /// by asking the platform again.
  AreaRoomsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'areaRoomsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$areaRoomsControllerHash();

  @$internal
  @override
  AreaRoomsController create() => AreaRoomsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AreaRoomsState? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AreaRoomsState?>(value),
    );
  }
}

String _$areaRoomsControllerHash() =>
    r'b926f378be70c9bc73e41a8e597b7acc7e76fdf5';

/// One open area's rooms feed: the home feed's own contract — the page asks
/// for the first rooms and every next page, the controller never loads from
/// inside its own build, and a stale answer (the page moved to another
/// area) is dropped.
///
/// The walk asks the platform's own request window (`areaRequestSize`) with
/// its cursor where it has one and dedupes across pages; the desktop pager
/// slices the accumulated rooms locally, so fixed 120-room pages (Huya)
/// and 30-room ones (Douyu) page the same way.
///
/// Rooms that cannot play here stay out of the shown list unless the
/// viewer shows them (the reference's `showUnplayableInDiscover`), but they
/// stay in the fetched catalogue: the filter is re-applied in place, never
/// by asking the platform again.

abstract class _$AreaRoomsController extends $Notifier<AreaRoomsState?> {
  AreaRoomsState? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AreaRoomsState?, AreaRoomsState?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AreaRoomsState?, AreaRoomsState?>,
              AreaRoomsState?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
