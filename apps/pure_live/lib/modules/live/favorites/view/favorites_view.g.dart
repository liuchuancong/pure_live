// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'favorites_view.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The follows view, shared by the page and the phone's top bar.

@ProviderFor(FavoritesViewController)
final favoritesViewProvider = FavoritesViewControllerProvider._();

/// The follows view, shared by the page and the phone's top bar.
final class FavoritesViewControllerProvider
    extends $NotifierProvider<FavoritesViewController, FavoritesView> {
  /// The follows view, shared by the page and the phone's top bar.
  FavoritesViewControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'favoritesViewProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$favoritesViewControllerHash();

  @$internal
  @override
  FavoritesViewController create() => FavoritesViewController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FavoritesView value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FavoritesView>(value),
    );
  }
}

String _$favoritesViewControllerHash() =>
    r'a4b618ce8abe06712031008201063f7c36fe4fdc';

/// The follows view, shared by the page and the phone's top bar.

abstract class _$FavoritesViewController extends $Notifier<FavoritesView> {
  FavoritesView build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FavoritesView, FavoritesView>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FavoritesView, FavoritesView>,
              FavoritesView,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The follows page's rooms under the view's three cuts and the toolbar's
/// word, derived once per change — the page reads a finished list instead of
/// re-running the filter chain on every build. A tag the tag list no longer
/// holds cuts nothing: the view's remembered id dies with its tag, the way
/// the page's own chip fallback already reads it — otherwise removing a
/// selected tag empties the page under the viewer.

@ProviderFor(favoritesListedRooms)
final favoritesListedRoomsProvider = FavoritesListedRoomsProvider._();

/// The follows page's rooms under the view's three cuts and the toolbar's
/// word, derived once per change — the page reads a finished list instead of
/// re-running the filter chain on every build. A tag the tag list no longer
/// holds cuts nothing: the view's remembered id dies with its tag, the way
/// the page's own chip fallback already reads it — otherwise removing a
/// selected tag empties the page under the viewer.

final class FavoritesListedRoomsProvider
    extends $FunctionalProvider<List<LiveRoom>, List<LiveRoom>, List<LiveRoom>>
    with $Provider<List<LiveRoom>> {
  /// The follows page's rooms under the view's three cuts and the toolbar's
  /// word, derived once per change — the page reads a finished list instead of
  /// re-running the filter chain on every build. A tag the tag list no longer
  /// holds cuts nothing: the view's remembered id dies with its tag, the way
  /// the page's own chip fallback already reads it — otherwise removing a
  /// selected tag empties the page under the viewer.
  FavoritesListedRoomsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'favoritesListedRoomsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$favoritesListedRoomsHash();

  @$internal
  @override
  $ProviderElement<List<LiveRoom>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<LiveRoom> create(Ref ref) {
    return favoritesListedRooms(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<LiveRoom> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<LiveRoom>>(value),
    );
  }
}

String _$favoritesListedRoomsHash() =>
    r'3c6c632de64390d004b071c819925effcc95e614';

/// The group tabs' counts under the view's platform, derived likewise.

@ProviderFor(favoritesGroupCounts)
final favoritesGroupCountsProvider = FavoritesGroupCountsProvider._();

/// The group tabs' counts under the view's platform, derived likewise.

final class FavoritesGroupCountsProvider
    extends
        $FunctionalProvider<
          Map<LiveFollowGroup, int>,
          Map<LiveFollowGroup, int>,
          Map<LiveFollowGroup, int>
        >
    with $Provider<Map<LiveFollowGroup, int>> {
  /// The group tabs' counts under the view's platform, derived likewise.
  FavoritesGroupCountsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'favoritesGroupCountsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$favoritesGroupCountsHash();

  @$internal
  @override
  $ProviderElement<Map<LiveFollowGroup, int>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Map<LiveFollowGroup, int> create(Ref ref) {
    return favoritesGroupCounts(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<LiveFollowGroup, int> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<LiveFollowGroup, int>>(value),
    );
  }
}

String _$favoritesGroupCountsHash() =>
    r'af7a5d5847a4731c2fab20b2006ab50f935f3e57';

/// The whole count the page's head shows under the view's platform.

@ProviderFor(favoritesTotal)
final favoritesTotalProvider = FavoritesTotalProvider._();

/// The whole count the page's head shows under the view's platform.

final class FavoritesTotalProvider extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  /// The whole count the page's head shows under the view's platform.
  FavoritesTotalProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'favoritesTotalProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$favoritesTotalHash();

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    return favoritesTotal(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$favoritesTotalHash() => r'f1922cd56a1f2644e0870c0fae580e3b7d7dcf04';
