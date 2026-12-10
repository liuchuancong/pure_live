// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'follow_tags.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The viewer's follow tags, stored as one JSON list under `follow.tags`.
///
/// Tags are local (never a platform's own): a room joins them through its
/// stored `RoomLocal.tagIds`, and removing a tag strips its id from every
/// follow, so no room keeps pointing at a tag the picker no longer offers.
/// The list's own order is the order the favorites' tag strip shows.

@ProviderFor(FollowTagsController)
final followTagsProvider = FollowTagsControllerProvider._();

/// The viewer's follow tags, stored as one JSON list under `follow.tags`.
///
/// Tags are local (never a platform's own): a room joins them through its
/// stored `RoomLocal.tagIds`, and removing a tag strips its id from every
/// follow, so no room keeps pointing at a tag the picker no longer offers.
/// The list's own order is the order the favorites' tag strip shows.
final class FollowTagsControllerProvider
    extends $NotifierProvider<FollowTagsController, List<FollowTag>> {
  /// The viewer's follow tags, stored as one JSON list under `follow.tags`.
  ///
  /// Tags are local (never a platform's own): a room joins them through its
  /// stored `RoomLocal.tagIds`, and removing a tag strips its id from every
  /// follow, so no room keeps pointing at a tag the picker no longer offers.
  /// The list's own order is the order the favorites' tag strip shows.
  FollowTagsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'followTagsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$followTagsControllerHash();

  @$internal
  @override
  FollowTagsController create() => FollowTagsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<FollowTag> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<FollowTag>>(value),
    );
  }
}

String _$followTagsControllerHash() =>
    r'ff53d8f9970fff5e4943dd3a35e711f1c1da508a';

/// The viewer's follow tags, stored as one JSON list under `follow.tags`.
///
/// Tags are local (never a platform's own): a room joins them through its
/// stored `RoomLocal.tagIds`, and removing a tag strips its id from every
/// follow, so no room keeps pointing at a tag the picker no longer offers.
/// The list's own order is the order the favorites' tag strip shows.

abstract class _$FollowTagsController extends $Notifier<List<FollowTag>> {
  List<FollowTag> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<FollowTag>, List<FollowTag>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<FollowTag>, List<FollowTag>>,
              List<FollowTag>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
