// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vod_social.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The viewer Bilibili's nav endpoint sees. A guest is a normal answer rather
/// than a failure: the pages that need a sign-in read `isLogin` and show the
/// invitation, because being signed out at Bilibili is not an error here.

@ProviderFor(vodAccount)
final vodAccountProvider = VodAccountProvider._();

/// The viewer Bilibili's nav endpoint sees. A guest is a normal answer rather
/// than a failure: the pages that need a sign-in read `isLogin` and show the
/// invitation, because being signed out at Bilibili is not an error here.

final class VodAccountProvider
    extends
        $FunctionalProvider<
          AsyncValue<VodAccount>,
          VodAccount,
          FutureOr<VodAccount>
        >
    with $FutureModifier<VodAccount>, $FutureProvider<VodAccount> {
  /// The viewer Bilibili's nav endpoint sees. A guest is a normal answer rather
  /// than a failure: the pages that need a sign-in read `isLogin` and show the
  /// invitation, because being signed out at Bilibili is not an error here.
  VodAccountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodAccountProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodAccountHash();

  @$internal
  @override
  $FutureProviderElement<VodAccount> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<VodAccount> create(Ref ref) {
    return vodAccount(ref);
  }
}

String _$vodAccountHash() => r'9bff13b03a40564b12ec18b6b77b5887ea59d2ae';

/// The signed-in viewer's 稍后再看 list, as a shelf the viewer edits: a row
/// leaves the list the moment the station takes it, and the next watch
/// re-reads the station's own answer.

@ProviderFor(VodWatchLaterController)
final vodWatchLaterProvider = VodWatchLaterControllerProvider._();

/// The signed-in viewer's 稍后再看 list, as a shelf the viewer edits: a row
/// leaves the list the moment the station takes it, and the next watch
/// re-reads the station's own answer.
final class VodWatchLaterControllerProvider
    extends $AsyncNotifierProvider<VodWatchLaterController, List<VodVideo>> {
  /// The signed-in viewer's 稍后再看 list, as a shelf the viewer edits: a row
  /// leaves the list the moment the station takes it, and the next watch
  /// re-reads the station's own answer.
  VodWatchLaterControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodWatchLaterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodWatchLaterControllerHash();

  @$internal
  @override
  VodWatchLaterController create() => VodWatchLaterController();
}

String _$vodWatchLaterControllerHash() =>
    r'e024ba397520a113b16271048ffccce5a0ae1dbc';

/// The signed-in viewer's 稍后再看 list, as a shelf the viewer edits: a row
/// leaves the list the moment the station takes it, and the next watch
/// re-reads the station's own answer.

abstract class _$VodWatchLaterController
    extends $AsyncNotifier<List<VodVideo>> {
  FutureOr<List<VodVideo>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<List<VodVideo>>, List<VodVideo>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<VodVideo>>, List<VodVideo>>,
              AsyncValue<List<VodVideo>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The signed-in viewer's own favourite folders — the chips the 收藏 tab
/// reads before a folder is opened.

@ProviderFor(vodFavFolders)
final vodFavFoldersProvider = VodFavFoldersProvider._();

/// The signed-in viewer's own favourite folders — the chips the 收藏 tab
/// reads before a folder is opened.

final class VodFavFoldersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<VodFavFolder>>,
          List<VodFavFolder>,
          FutureOr<List<VodFavFolder>>
        >
    with
        $FutureModifier<List<VodFavFolder>>,
        $FutureProvider<List<VodFavFolder>> {
  /// The signed-in viewer's own favourite folders — the chips the 收藏 tab
  /// reads before a folder is opened.
  VodFavFoldersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodFavFoldersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodFavFoldersHash();

  @$internal
  @override
  $FutureProviderElement<List<VodFavFolder>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<VodFavFolder>> create(Ref ref) {
    return vodFavFolders(ref);
  }
}

String _$vodFavFoldersHash() => r'd3ee713d0597d0d50069baf5f5be1ba630e18beb';

/// One uploader's collections — the seasons and series they created,
/// newest first, the rail the space page wears over its uploads. A station
/// that refuses the call, or a space with none to give, answers an empty
/// list: the rail is then simply absent, the way the uploader card answers
/// null instead of a failure.

@ProviderFor(vodUploaderCollections)
final vodUploaderCollectionsProvider = VodUploaderCollectionsFamily._();

/// One uploader's collections — the seasons and series they created,
/// newest first, the rail the space page wears over its uploads. A station
/// that refuses the call, or a space with none to give, answers an empty
/// list: the rail is then simply absent, the way the uploader card answers
/// null instead of a failure.

final class VodUploaderCollectionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ReplayCollection>>,
          List<ReplayCollection>,
          FutureOr<List<ReplayCollection>>
        >
    with
        $FutureModifier<List<ReplayCollection>>,
        $FutureProvider<List<ReplayCollection>> {
  /// One uploader's collections — the seasons and series they created,
  /// newest first, the rail the space page wears over its uploads. A station
  /// that refuses the call, or a space with none to give, answers an empty
  /// list: the rail is then simply absent, the way the uploader card answers
  /// null instead of a failure.
  VodUploaderCollectionsProvider._({
    required VodUploaderCollectionsFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'vodUploaderCollectionsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$vodUploaderCollectionsHash();

  @override
  String toString() {
    return r'vodUploaderCollectionsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<ReplayCollection>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ReplayCollection>> create(Ref ref) {
    final argument = this.argument as int;
    return vodUploaderCollections(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is VodUploaderCollectionsProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vodUploaderCollectionsHash() =>
    r'a88cd673bc2cb782326b22919206a5150140144e';

/// One uploader's collections — the seasons and series they created,
/// newest first, the rail the space page wears over its uploads. A station
/// that refuses the call, or a space with none to give, answers an empty
/// list: the rail is then simply absent, the way the uploader card answers
/// null instead of a failure.

final class VodUploaderCollectionsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<ReplayCollection>>, int> {
  VodUploaderCollectionsFamily._()
    : super(
        retry: null,
        name: r'vodUploaderCollectionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One uploader's collections — the seasons and series they created,
  /// newest first, the rail the space page wears over its uploads. A station
  /// that refuses the call, or a space with none to give, answers an empty
  /// list: the rail is then simply absent, the way the uploader card answers
  /// null instead of a failure.

  VodUploaderCollectionsProvider call(int mid) =>
      VodUploaderCollectionsProvider._(argument: mid, from: this);

  @override
  String toString() => r'vodUploaderCollectionsProvider';
}

/// The signed-in viewer's watch history, cursored like the dynamics feed:
/// each page asks with the `view_at` cursor the last one answered, and the
/// feed ends when the answer stops naming one. The account change starts a
/// new shelf, so a late page from the previous viewer never lands in the
/// current one.

@ProviderFor(VodWatchHistoryController)
final vodWatchHistoryProvider = VodWatchHistoryControllerProvider._();

/// The signed-in viewer's watch history, cursored like the dynamics feed:
/// each page asks with the `view_at` cursor the last one answered, and the
/// feed ends when the answer stops naming one. The account change starts a
/// new shelf, so a late page from the previous viewer never lands in the
/// current one.
final class VodWatchHistoryControllerProvider
    extends $NotifierProvider<VodWatchHistoryController, VodWatchHistoryState> {
  /// The signed-in viewer's watch history, cursored like the dynamics feed:
  /// each page asks with the `view_at` cursor the last one answered, and the
  /// feed ends when the answer stops naming one. The account change starts a
  /// new shelf, so a late page from the previous viewer never lands in the
  /// current one.
  VodWatchHistoryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodWatchHistoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodWatchHistoryControllerHash();

  @$internal
  @override
  VodWatchHistoryController create() => VodWatchHistoryController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VodWatchHistoryState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VodWatchHistoryState>(value),
    );
  }
}

String _$vodWatchHistoryControllerHash() =>
    r'14a41676101da1d66959f95a9a20970e4b6b708b';

/// The signed-in viewer's watch history, cursored like the dynamics feed:
/// each page asks with the `view_at` cursor the last one answered, and the
/// feed ends when the answer stops naming one. The account change starts a
/// new shelf, so a late page from the previous viewer never lands in the
/// current one.

abstract class _$VodWatchHistoryController
    extends $Notifier<VodWatchHistoryState> {
  VodWatchHistoryState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VodWatchHistoryState, VodWatchHistoryState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VodWatchHistoryState, VodWatchHistoryState>,
              VodWatchHistoryState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// One favourite folder's videos, newest-added first, paged by the shelf's
/// scroll. The folder switch starts a new shelf, so a late page from the
/// previous folder never lands in the current one.

@ProviderFor(VodFavResourcesController)
final vodFavResourcesProvider = VodFavResourcesControllerFamily._();

/// One favourite folder's videos, newest-added first, paged by the shelf's
/// scroll. The folder switch starts a new shelf, so a late page from the
/// previous folder never lands in the current one.
final class VodFavResourcesControllerProvider
    extends $NotifierProvider<VodFavResourcesController, VodFavResourcesState> {
  /// One favourite folder's videos, newest-added first, paged by the shelf's
  /// scroll. The folder switch starts a new shelf, so a late page from the
  /// previous folder never lands in the current one.
  VodFavResourcesControllerProvider._({
    required VodFavResourcesControllerFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'vodFavResourcesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$vodFavResourcesControllerHash();

  @override
  String toString() {
    return r'vodFavResourcesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  VodFavResourcesController create() => VodFavResourcesController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VodFavResourcesState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VodFavResourcesState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is VodFavResourcesControllerProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vodFavResourcesControllerHash() =>
    r'e6c612da3debb589b00f7db370b3b6035d412c9e';

/// One favourite folder's videos, newest-added first, paged by the shelf's
/// scroll. The folder switch starts a new shelf, so a late page from the
/// previous folder never lands in the current one.

final class VodFavResourcesControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          VodFavResourcesController,
          VodFavResourcesState,
          VodFavResourcesState,
          VodFavResourcesState,
          int
        > {
  VodFavResourcesControllerFamily._()
    : super(
        retry: null,
        name: r'vodFavResourcesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One favourite folder's videos, newest-added first, paged by the shelf's
  /// scroll. The folder switch starts a new shelf, so a late page from the
  /// previous folder never lands in the current one.

  VodFavResourcesControllerProvider call(int folderId) =>
      VodFavResourcesControllerProvider._(argument: folderId, from: this);

  @override
  String toString() => r'vodFavResourcesProvider';
}

/// One favourite folder's videos, newest-added first, paged by the shelf's
/// scroll. The folder switch starts a new shelf, so a late page from the
/// previous folder never lands in the current one.

abstract class _$VodFavResourcesController
    extends $Notifier<VodFavResourcesState> {
  late final _$args = ref.$arg as int;
  int get folderId => _$args;

  VodFavResourcesState build(int folderId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VodFavResourcesState, VodFavResourcesState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VodFavResourcesState, VodFavResourcesState>,
              VodFavResourcesState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// One 追番 shelf. The account change starts a new shelf, so a late page from
/// the previous viewer never lands in the current one.

@ProviderFor(VodFollowingController)
final vodFollowingProvider = VodFollowingControllerFamily._();

/// One 追番 shelf. The account change starts a new shelf, so a late page from
/// the previous viewer never lands in the current one.
final class VodFollowingControllerProvider
    extends $NotifierProvider<VodFollowingController, VodFollowingState> {
  /// One 追番 shelf. The account change starts a new shelf, so a late page from
  /// the previous viewer never lands in the current one.
  VodFollowingControllerProvider._({
    required VodFollowingControllerFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'vodFollowingProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$vodFollowingControllerHash();

  @override
  String toString() {
    return r'vodFollowingProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  VodFollowingController create() => VodFollowingController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VodFollowingState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VodFollowingState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is VodFollowingControllerProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vodFollowingControllerHash() =>
    r'7995dff8d7acb18ac138c33d51829056490ad44b';

/// One 追番 shelf. The account change starts a new shelf, so a late page from
/// the previous viewer never lands in the current one.

final class VodFollowingControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          VodFollowingController,
          VodFollowingState,
          VodFollowingState,
          VodFollowingState,
          int
        > {
  VodFollowingControllerFamily._()
    : super(
        retry: null,
        name: r'vodFollowingProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One 追番 shelf. The account change starts a new shelf, so a late page from
  /// the previous viewer never lands in the current one.

  VodFollowingControllerProvider call(int type) =>
      VodFollowingControllerProvider._(argument: type, from: this);

  @override
  String toString() => r'vodFollowingProvider';
}

/// One 追番 shelf. The account change starts a new shelf, so a late page from
/// the previous viewer never lands in the current one.

abstract class _$VodFollowingController extends $Notifier<VodFollowingState> {
  late final _$args = ref.$arg as int;
  int get type => _$args;

  VodFollowingState build(int type);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VodFollowingState, VodFollowingState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VodFollowingState, VodFollowingState>,
              VodFollowingState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// The 关注的UP主 shelf — the viewer's own followings list, the 追番 shelf's
/// shape entry for entry. The account change starts a new shelf, so a late
/// page from the previous viewer never lands in the current one.

@ProviderFor(VodFollowingUploadersController)
final vodFollowingUploadersProvider =
    VodFollowingUploadersControllerProvider._();

/// The 关注的UP主 shelf — the viewer's own followings list, the 追番 shelf's
/// shape entry for entry. The account change starts a new shelf, so a late
/// page from the previous viewer never lands in the current one.
final class VodFollowingUploadersControllerProvider
    extends
        $NotifierProvider<
          VodFollowingUploadersController,
          VodFollowingUploadersState
        > {
  /// The 关注的UP主 shelf — the viewer's own followings list, the 追番 shelf's
  /// shape entry for entry. The account change starts a new shelf, so a late
  /// page from the previous viewer never lands in the current one.
  VodFollowingUploadersControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodFollowingUploadersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodFollowingUploadersControllerHash();

  @$internal
  @override
  VodFollowingUploadersController create() => VodFollowingUploadersController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VodFollowingUploadersState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VodFollowingUploadersState>(value),
    );
  }
}

String _$vodFollowingUploadersControllerHash() =>
    r'4c55d70ef2a6eca36f85d6259c65977d03f70ac7';

/// The 关注的UP主 shelf — the viewer's own followings list, the 追番 shelf's
/// shape entry for entry. The account change starts a new shelf, so a late
/// page from the previous viewer never lands in the current one.

abstract class _$VodFollowingUploadersController
    extends $Notifier<VodFollowingUploadersState> {
  VodFollowingUploadersState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<VodFollowingUploadersState, VodFollowingUploadersState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                VodFollowingUploadersState,
                VodFollowingUploadersState
              >,
              VodFollowingUploadersState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The signed-in viewer's dynamic feed, cursored: each page asks with the
/// cursor the last one answered, and the feed ends when the answer says so.

@ProviderFor(VodDynamicsController)
final vodDynamicsProvider = VodDynamicsControllerProvider._();

/// The signed-in viewer's dynamic feed, cursored: each page asks with the
/// cursor the last one answered, and the feed ends when the answer says so.
final class VodDynamicsControllerProvider
    extends $NotifierProvider<VodDynamicsController, VodDynamicsState> {
  /// The signed-in viewer's dynamic feed, cursored: each page asks with the
  /// cursor the last one answered, and the feed ends when the answer says so.
  VodDynamicsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodDynamicsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodDynamicsControllerHash();

  @$internal
  @override
  VodDynamicsController create() => VodDynamicsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VodDynamicsState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VodDynamicsState>(value),
    );
  }
}

String _$vodDynamicsControllerHash() =>
    r'03206eb2d057eb5130e78f3dda26edd10d218089';

/// The signed-in viewer's dynamic feed, cursored: each page asks with the
/// cursor the last one answered, and the feed ends when the answer says so.

abstract class _$VodDynamicsController extends $Notifier<VodDynamicsState> {
  VodDynamicsState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VodDynamicsState, VodDynamicsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VodDynamicsState, VodDynamicsState>,
              VodDynamicsState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The comments under an archive, cached per aid and paged by demand.

@ProviderFor(VodCommentsController)
final vodCommentsProvider = VodCommentsControllerProvider._();

/// The comments under an archive, cached per aid and paged by demand.
final class VodCommentsControllerProvider
    extends
        $NotifierProvider<VodCommentsController, Map<int, VodCommentsState>> {
  /// The comments under an archive, cached per aid and paged by demand.
  VodCommentsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodCommentsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodCommentsControllerHash();

  @$internal
  @override
  VodCommentsController create() => VodCommentsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<int, VodCommentsState> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<int, VodCommentsState>>(value),
    );
  }
}

String _$vodCommentsControllerHash() =>
    r'afa3f187bddfb02a093ec54609eee5ed3f0d75b3';

/// The comments under an archive, cached per aid and paged by demand.

abstract class _$VodCommentsController
    extends $Notifier<Map<int, VodCommentsState>> {
  Map<int, VodCommentsState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<Map<int, VodCommentsState>, Map<int, VodCommentsState>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                Map<int, VodCommentsState>,
                Map<int, VodCommentsState>
              >,
              Map<int, VodCommentsState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Whether the bilibili cookie can speak the write endpoints: the pasted
/// credential carries the csrf token (`bili_jct`). The access-key session —
/// the app scan sign-in — is a different credential model these web
/// endpoints do not take, and the pages keep their read-only shape for it.

@ProviderFor(vodWriteReady)
final vodWriteReadyProvider = VodWriteReadyProvider._();

/// Whether the bilibili cookie can speak the write endpoints: the pasted
/// credential carries the csrf token (`bili_jct`). The access-key session —
/// the app scan sign-in — is a different credential model these web
/// endpoints do not take, and the pages keep their read-only shape for it.

final class VodWriteReadyProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether the bilibili cookie can speak the write endpoints: the pasted
  /// credential carries the csrf token (`bili_jct`). The access-key session —
  /// the app scan sign-in — is a different credential model these web
  /// endpoints do not take, and the pages keep their read-only shape for it.
  VodWriteReadyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodWriteReadyProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodWriteReadyHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return vodWriteReady(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$vodWriteReadyHash() => r'a36e78e21908bc0f2569c20f886e1440dc15eeeb';

/// Whether the sign-in door may stand. The verdict waits for the account
/// store's own opening: `true` only where the store is ready and the
/// viewer still cannot write, so a door is never raised on an unknown —
/// the 登录 flash and the prompt its tap opens came from raising it then.

@ProviderFor(vodSignInDoor)
final vodSignInDoorProvider = VodSignInDoorProvider._();

/// Whether the sign-in door may stand. The verdict waits for the account
/// store's own opening: `true` only where the store is ready and the
/// viewer still cannot write, so a door is never raised on an unknown —
/// the 登录 flash and the prompt its tap opens came from raising it then.

final class VodSignInDoorProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether the sign-in door may stand. The verdict waits for the account
  /// store's own opening: `true` only where the store is ready and the
  /// viewer still cannot write, so a door is never raised on an unknown —
  /// the 登录 flash and the prompt its tap opens came from raising it then.
  VodSignInDoorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodSignInDoorProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodSignInDoorHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return vodSignInDoor(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$vodSignInDoorHash() => r'4960d4abc39a46cd13f7926791211ab27210ee11';

/// One uploader's follow verdict: whether the signed-in viewer follows them.
/// A guest reads null — the uploader row keeps its door without the chip.

@ProviderFor(VodFollowUpController)
final vodFollowUpProvider = VodFollowUpControllerFamily._();

/// One uploader's follow verdict: whether the signed-in viewer follows them.
/// A guest reads null — the uploader row keeps its door without the chip.
final class VodFollowUpControllerProvider
    extends $NotifierProvider<VodFollowUpController, VodFollowUpState> {
  /// One uploader's follow verdict: whether the signed-in viewer follows them.
  /// A guest reads null — the uploader row keeps its door without the chip.
  VodFollowUpControllerProvider._({
    required VodFollowUpControllerFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'vodFollowUpProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$vodFollowUpControllerHash();

  @override
  String toString() {
    return r'vodFollowUpProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  VodFollowUpController create() => VodFollowUpController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VodFollowUpState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VodFollowUpState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is VodFollowUpControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vodFollowUpControllerHash() =>
    r'1c5fef54ae1d9716a20f988b503ca89fa9606bc3';

/// One uploader's follow verdict: whether the signed-in viewer follows them.
/// A guest reads null — the uploader row keeps its door without the chip.

final class VodFollowUpControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          VodFollowUpController,
          VodFollowUpState,
          VodFollowUpState,
          VodFollowUpState,
          int
        > {
  VodFollowUpControllerFamily._()
    : super(
        retry: null,
        name: r'vodFollowUpProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One uploader's follow verdict: whether the signed-in viewer follows them.
  /// A guest reads null — the uploader row keeps its door without the chip.

  VodFollowUpControllerProvider call(int mid) =>
      VodFollowUpControllerProvider._(argument: mid, from: this);

  @override
  String toString() => r'vodFollowUpProvider';
}

/// One uploader's follow verdict: whether the signed-in viewer follows them.
/// A guest reads null — the uploader row keeps its door without the chip.

abstract class _$VodFollowUpController extends $Notifier<VodFollowUpState> {
  late final _$args = ref.$arg as int;
  int get mid => _$args;

  VodFollowUpState build(int mid);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VodFollowUpState, VodFollowUpState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VodFollowUpState, VodFollowUpState>,
              VodFollowUpState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
