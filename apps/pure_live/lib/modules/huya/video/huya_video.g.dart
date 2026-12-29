// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'huya_video.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The Huya video site's client over the shared transport.
///
/// The `api` profile fits the site's fixed endpoints, and the transport stays
/// behind the shared transport, so proxies remain the app shell's business. Nothing on
/// this site asks for a login, so no account cookie rides along.

@ProviderFor(huyaVideoApi)
final huyaVideoApiProvider = HuyaVideoApiProvider._();

/// The Huya video site's client over the shared transport.
///
/// The `api` profile fits the site's fixed endpoints, and the transport stays
/// behind the shared transport, so proxies remain the app shell's business. Nothing on
/// this site asks for a login, so no account cookie rides along.

final class HuyaVideoApiProvider
    extends $FunctionalProvider<HuyaVideoApi, HuyaVideoApi, HuyaVideoApi>
    with $Provider<HuyaVideoApi> {
  /// The Huya video site's client over the shared transport.
  ///
  /// The `api` profile fits the site's fixed endpoints, and the transport stays
  /// behind the shared transport, so proxies remain the app shell's business. Nothing on
  /// this site asks for a login, so no account cookie rides along.
  HuyaVideoApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'huyaVideoApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$huyaVideoApiHash();

  @$internal
  @override
  $ProviderElement<HuyaVideoApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  HuyaVideoApi create(Ref ref) {
    return huyaVideoApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HuyaVideoApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HuyaVideoApi>(value),
    );
  }
}

String _$huyaVideoApiHash() => r'f717e320220bf899f2c525495181175a731bc3b1';

/// The station's home: one page of shelves, read once and kept across tabs.

@ProviderFor(HuyaVideoHomeController)
final huyaVideoHomeProvider = HuyaVideoHomeControllerProvider._();

/// The station's home: one page of shelves, read once and kept across tabs.
final class HuyaVideoHomeControllerProvider
    extends $NotifierProvider<HuyaVideoHomeController, HuyaHomeState> {
  /// The station's home: one page of shelves, read once and kept across tabs.
  HuyaVideoHomeControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'huyaVideoHomeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$huyaVideoHomeControllerHash();

  @$internal
  @override
  HuyaVideoHomeController create() => HuyaVideoHomeController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HuyaHomeState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HuyaHomeState>(value),
    );
  }
}

String _$huyaVideoHomeControllerHash() =>
    r'3fb4a90815db4335fc6b278fe2cccf90a6cc3c02';

/// The station's home: one page of shelves, read once and kept across tabs.

abstract class _$HuyaVideoHomeController extends $Notifier<HuyaHomeState> {
  HuyaHomeState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HuyaHomeState, HuyaHomeState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HuyaHomeState, HuyaHomeState>,
              HuyaHomeState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The station's browse page: its groups and the paged listing inside them.

@ProviderFor(HuyaBrowseController)
final huyaBrowseProvider = HuyaBrowseControllerProvider._();

/// The station's browse page: its groups and the paged listing inside them.
final class HuyaBrowseControllerProvider
    extends $NotifierProvider<HuyaBrowseController, HuyaBrowseState> {
  /// The station's browse page: its groups and the paged listing inside them.
  HuyaBrowseControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'huyaBrowseProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$huyaBrowseControllerHash();

  @$internal
  @override
  HuyaBrowseController create() => HuyaBrowseController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HuyaBrowseState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HuyaBrowseState>(value),
    );
  }
}

String _$huyaBrowseControllerHash() =>
    r'72159049f0c68b839bfe0c0d83b7790afc7a8966';

/// The station's browse page: its groups and the paged listing inside them.

abstract class _$HuyaBrowseController extends $Notifier<HuyaBrowseState> {
  HuyaBrowseState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HuyaBrowseState, HuyaBrowseState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HuyaBrowseState, HuyaBrowseState>,
              HuyaBrowseState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The station's ranking surface.

@ProviderFor(HuyaRankController)
final huyaRankProvider = HuyaRankControllerProvider._();

/// The station's ranking surface.
final class HuyaRankControllerProvider
    extends $NotifierProvider<HuyaRankController, HuyaRankState> {
  /// The station's ranking surface.
  HuyaRankControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'huyaRankProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$huyaRankControllerHash();

  @$internal
  @override
  HuyaRankController create() => HuyaRankController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HuyaRankState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HuyaRankState>(value),
    );
  }
}

String _$huyaRankControllerHash() =>
    r'f287597a555ea63622d1fd29f9552af6aea47898';

/// The station's ranking surface.

abstract class _$HuyaRankController extends $Notifier<HuyaRankState> {
  HuyaRankState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HuyaRankState, HuyaRankState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HuyaRankState, HuyaRankState>,
              HuyaRankState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The station's search: one answer per word, no paging.

@ProviderFor(HuyaSearchController)
final huyaSearchProvider = HuyaSearchControllerProvider._();

/// The station's search: one answer per word, no paging.
final class HuyaSearchControllerProvider
    extends $NotifierProvider<HuyaSearchController, HuyaSearchState> {
  /// The station's search: one answer per word, no paging.
  HuyaSearchControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'huyaSearchProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$huyaSearchControllerHash();

  @$internal
  @override
  HuyaSearchController create() => HuyaSearchController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HuyaSearchState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HuyaSearchState>(value),
    );
  }
}

String _$huyaSearchControllerHash() =>
    r'12cf663127dfe6f6fd0e88f71781e1ce7c33f2f9';

/// The station's search: one answer per word, no paging.

abstract class _$HuyaSearchController extends $Notifier<HuyaSearchState> {
  HuyaSearchState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HuyaSearchState, HuyaSearchState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HuyaSearchState, HuyaSearchState>,
              HuyaSearchState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The queries the viewer searched, newest first — the 搜索历史 the other
/// stations keep about themselves, the same list the live search keeps.

@ProviderFor(HuyaSearchHistoryController)
final huyaSearchHistoryProvider = HuyaSearchHistoryControllerProvider._();

/// The queries the viewer searched, newest first — the 搜索历史 the other
/// stations keep about themselves, the same list the live search keeps.
final class HuyaSearchHistoryControllerProvider
    extends $NotifierProvider<HuyaSearchHistoryController, List<String>> {
  /// The queries the viewer searched, newest first — the 搜索历史 the other
  /// stations keep about themselves, the same list the live search keeps.
  HuyaSearchHistoryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'huyaSearchHistoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$huyaSearchHistoryControllerHash();

  @$internal
  @override
  HuyaSearchHistoryController create() => HuyaSearchHistoryController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<String>>(value),
    );
  }
}

String _$huyaSearchHistoryControllerHash() =>
    r'a218b0f9dc8b15df012dff127c59870605ec7a87';

/// The queries the viewer searched, newest first — the 搜索历史 the other
/// stations keep about themselves, the same list the live search keeps.

abstract class _$HuyaSearchHistoryController extends $Notifier<List<String>> {
  List<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<String>, List<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<String>, List<String>>,
              List<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The uploaders the viewer follows on this station. The station is a third
/// party with no follow of its own to call, so the list is this device's.

@ProviderFor(HuyaFollowedUploadersController)
final huyaFollowedUploadersProvider =
    HuyaFollowedUploadersControllerProvider._();

/// The uploaders the viewer follows on this station. The station is a third
/// party with no follow of its own to call, so the list is this device's.
final class HuyaFollowedUploadersControllerProvider
    extends $NotifierProvider<HuyaFollowedUploadersController, Set<String>> {
  /// The uploaders the viewer follows on this station. The station is a third
  /// party with no follow of its own to call, so the list is this device's.
  HuyaFollowedUploadersControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'huyaFollowedUploadersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$huyaFollowedUploadersControllerHash();

  @$internal
  @override
  HuyaFollowedUploadersController create() => HuyaFollowedUploadersController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$huyaFollowedUploadersControllerHash() =>
    r'98e26fbe98e4b949181c9c017445fda7da072b92';

/// The uploaders the viewer follows on this station. The station is a third
/// party with no follow of its own to call, so the list is this device's.

abstract class _$HuyaFollowedUploadersController
    extends $Notifier<Set<String>> {
  Set<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<String>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<String>, Set<String>>,
              Set<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The videos the viewer favourited on this station, newest first — the
/// B 站 page's own shelf's twin. The station is a third party with no
/// collection of its own to call, so the shelf is this device's. It follows
/// the store's change stream, the vod shelf's own rule: a restored backup
/// writes the key straight into the preference store, and a shelf still
/// holding its pre-restore snapshot would stamp the restored list flat on
/// the next toggle.

@ProviderFor(HuyaFavouritesController)
final huyaFavouritesProvider = HuyaFavouritesControllerProvider._();

/// The videos the viewer favourited on this station, newest first — the
/// B 站 page's own shelf's twin. The station is a third party with no
/// collection of its own to call, so the shelf is this device's. It follows
/// the store's change stream, the vod shelf's own rule: a restored backup
/// writes the key straight into the preference store, and a shelf still
/// holding its pre-restore snapshot would stamp the restored list flat on
/// the next toggle.
final class HuyaFavouritesControllerProvider
    extends $NotifierProvider<HuyaFavouritesController, List<HuyaSavedVideo>> {
  /// The videos the viewer favourited on this station, newest first — the
  /// B 站 page's own shelf's twin. The station is a third party with no
  /// collection of its own to call, so the shelf is this device's. It follows
  /// the store's change stream, the vod shelf's own rule: a restored backup
  /// writes the key straight into the preference store, and a shelf still
  /// holding its pre-restore snapshot would stamp the restored list flat on
  /// the next toggle.
  HuyaFavouritesControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'huyaFavouritesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$huyaFavouritesControllerHash();

  @$internal
  @override
  HuyaFavouritesController create() => HuyaFavouritesController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<HuyaSavedVideo> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<HuyaSavedVideo>>(value),
    );
  }
}

String _$huyaFavouritesControllerHash() =>
    r'164297162591306153bc2bcd738c4cc24e73a091';

/// The videos the viewer favourited on this station, newest first — the
/// B 站 page's own shelf's twin. The station is a third party with no
/// collection of its own to call, so the shelf is this device's. It follows
/// the store's change stream, the vod shelf's own rule: a restored backup
/// writes the key straight into the preference store, and a shelf still
/// holding its pre-restore snapshot would stamp the restored list flat on
/// the next toggle.

abstract class _$HuyaFavouritesController
    extends $Notifier<List<HuyaSavedVideo>> {
  List<HuyaSavedVideo> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<HuyaSavedVideo>, List<HuyaSavedVideo>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<HuyaSavedVideo>, List<HuyaSavedVideo>>,
              List<HuyaSavedVideo>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// One uploader's card — the follower count, the video count, the plays and
/// the signature the video page's row reads — read by id, apart from the
/// uploader page's own controller. A station that refuses answers null.

@ProviderFor(huyaUploaderCard)
final huyaUploaderCardProvider = HuyaUploaderCardFamily._();

/// One uploader's card — the follower count, the video count, the plays and
/// the signature the video page's row reads — read by id, apart from the
/// uploader page's own controller. A station that refuses answers null.

final class HuyaUploaderCardProvider
    extends
        $FunctionalProvider<
          AsyncValue<HuyaUploader?>,
          HuyaUploader?,
          FutureOr<HuyaUploader?>
        >
    with $FutureModifier<HuyaUploader?>, $FutureProvider<HuyaUploader?> {
  /// One uploader's card — the follower count, the video count, the plays and
  /// the signature the video page's row reads — read by id, apart from the
  /// uploader page's own controller. A station that refuses answers null.
  HuyaUploaderCardProvider._({
    required HuyaUploaderCardFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'huyaUploaderCardProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$huyaUploaderCardHash();

  @override
  String toString() {
    return r'huyaUploaderCardProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<HuyaUploader?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<HuyaUploader?> create(Ref ref) {
    final argument = this.argument as String;
    return huyaUploaderCard(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is HuyaUploaderCardProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$huyaUploaderCardHash() => r'4dfe2bd2f3000bb95eb76f7e3126114d29f66b67';

/// One uploader's card — the follower count, the video count, the plays and
/// the signature the video page's row reads — read by id, apart from the
/// uploader page's own controller. A station that refuses answers null.

final class HuyaUploaderCardFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<HuyaUploader?>, String> {
  HuyaUploaderCardFamily._()
    : super(
        retry: null,
        name: r'huyaUploaderCardProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One uploader's card — the follower count, the video count, the plays and
  /// the signature the video page's row reads — read by id, apart from the
  /// uploader page's own controller. A station that refuses answers null.

  HuyaUploaderCardProvider call(String uid) =>
      HuyaUploaderCardProvider._(argument: uid, from: this);

  @override
  String toString() => r'huyaUploaderCardProvider';
}

/// One video's own page, read once per id and kept while the player is open.

@ProviderFor(huyaVideoDetail)
final huyaVideoDetailProvider = HuyaVideoDetailFamily._();

/// One video's own page, read once per id and kept while the player is open.

final class HuyaVideoDetailProvider
    extends
        $FunctionalProvider<
          AsyncValue<HuyaVideoDetail>,
          HuyaVideoDetail,
          FutureOr<HuyaVideoDetail>
        >
    with $FutureModifier<HuyaVideoDetail>, $FutureProvider<HuyaVideoDetail> {
  /// One video's own page, read once per id and kept while the player is open.
  HuyaVideoDetailProvider._({
    required HuyaVideoDetailFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'huyaVideoDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$huyaVideoDetailHash();

  @override
  String toString() {
    return r'huyaVideoDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<HuyaVideoDetail> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<HuyaVideoDetail> create(Ref ref) {
    final argument = this.argument as String;
    return huyaVideoDetail(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is HuyaVideoDetailProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$huyaVideoDetailHash() => r'782603d89cfd75ab626e2fe6d49cc86a85afadd9';

/// One video's own page, read once per id and kept while the player is open.

final class HuyaVideoDetailFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<HuyaVideoDetail>, String> {
  HuyaVideoDetailFamily._()
    : super(
        retry: null,
        name: r'huyaVideoDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One video's own page, read once per id and kept while the player is open.

  HuyaVideoDetailProvider call(String id) =>
      HuyaVideoDetailProvider._(argument: id, from: this);

  @override
  String toString() => r'huyaVideoDetailProvider';
}

/// The videos the station puts beside one; a refused read is an empty rail,
/// never a failed picture.

@ProviderFor(huyaRelated)
final huyaRelatedProvider = HuyaRelatedFamily._();

/// The videos the station puts beside one; a refused read is an empty rail,
/// never a failed picture.

final class HuyaRelatedProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<HuyaVideo>>,
          List<HuyaVideo>,
          FutureOr<List<HuyaVideo>>
        >
    with $FutureModifier<List<HuyaVideo>>, $FutureProvider<List<HuyaVideo>> {
  /// The videos the station puts beside one; a refused read is an empty rail,
  /// never a failed picture.
  HuyaRelatedProvider._({
    required HuyaRelatedFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'huyaRelatedProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$huyaRelatedHash();

  @override
  String toString() {
    return r'huyaRelatedProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<HuyaVideo>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<HuyaVideo>> create(Ref ref) {
    final argument = this.argument as String;
    return huyaRelated(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is HuyaRelatedProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$huyaRelatedHash() => r'a923408cea35e7a0e948aa5db174edff9d25154a';

/// The videos the station puts beside one; a refused read is an empty rail,
/// never a failed picture.

final class HuyaRelatedFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<HuyaVideo>>, String> {
  HuyaRelatedFamily._()
    : super(
        retry: null,
        name: r'huyaRelatedProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The videos the station puts beside one; a refused read is an empty rail,
  /// never a failed picture.

  HuyaRelatedProvider call(String id) =>
      HuyaRelatedProvider._(argument: id, from: this);

  @override
  String toString() => r'huyaRelatedProvider';
}

/// One uploader's videos, paged.

@ProviderFor(HuyaUploaderController)
final huyaUploaderProvider = HuyaUploaderControllerProvider._();

/// One uploader's videos, paged.
final class HuyaUploaderControllerProvider
    extends $NotifierProvider<HuyaUploaderController, HuyaUploaderState> {
  /// One uploader's videos, paged.
  HuyaUploaderControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'huyaUploaderProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$huyaUploaderControllerHash();

  @$internal
  @override
  HuyaUploaderController create() => HuyaUploaderController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HuyaUploaderState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HuyaUploaderState>(value),
    );
  }
}

String _$huyaUploaderControllerHash() =>
    r'0201f7b56f82c6db39b34a6ef41f0248c007b00d';

/// One uploader's videos, paged.

abstract class _$HuyaUploaderController extends $Notifier<HuyaUploaderState> {
  HuyaUploaderState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HuyaUploaderState, HuyaUploaderState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HuyaUploaderState, HuyaUploaderState>,
              HuyaUploaderState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The station's live-record archive, over the same shared transport: the
/// uploader page's 直播回放 tab reads it, and a replay opens through the
/// video player the same way an uploaded video does.

@ProviderFor(huyaArchiveApi)
final huyaArchiveApiProvider = HuyaArchiveApiProvider._();

/// The station's live-record archive, over the same shared transport: the
/// uploader page's 直播回放 tab reads it, and a replay opens through the
/// video player the same way an uploaded video does.

final class HuyaArchiveApiProvider
    extends $FunctionalProvider<HuyaArchiveApi, HuyaArchiveApi, HuyaArchiveApi>
    with $Provider<HuyaArchiveApi> {
  /// The station's live-record archive, over the same shared transport: the
  /// uploader page's 直播回放 tab reads it, and a replay opens through the
  /// video player the same way an uploaded video does.
  HuyaArchiveApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'huyaArchiveApiProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$huyaArchiveApiHash();

  @$internal
  @override
  $ProviderElement<HuyaArchiveApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  HuyaArchiveApi create(Ref ref) {
    return huyaArchiveApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HuyaArchiveApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HuyaArchiveApi>(value),
    );
  }
}

String _$huyaArchiveApiHash() => r'24b52d61936fdbd9b9b22aa6fc3e5827628634a2';

/// One uploader's live replays.

@ProviderFor(HuyaReplayController)
final huyaReplayProvider = HuyaReplayControllerProvider._();

/// One uploader's live replays.
final class HuyaReplayControllerProvider
    extends $NotifierProvider<HuyaReplayController, HuyaReplayState> {
  /// One uploader's live replays.
  HuyaReplayControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'huyaReplayProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$huyaReplayControllerHash();

  @$internal
  @override
  HuyaReplayController create() => HuyaReplayController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HuyaReplayState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HuyaReplayState>(value),
    );
  }
}

String _$huyaReplayControllerHash() =>
    r'dfb6ad2948aacfa4fd8573329ff4bd6af54e30c3';

/// One uploader's live replays.

abstract class _$HuyaReplayController extends $Notifier<HuyaReplayState> {
  HuyaReplayState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HuyaReplayState, HuyaReplayState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HuyaReplayState, HuyaReplayState>,
              HuyaReplayState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The words the station completes a search to, read once per partial word.

@ProviderFor(huyaSearchSuggest)
final huyaSearchSuggestProvider = HuyaSearchSuggestFamily._();

/// The words the station completes a search to, read once per partial word.

final class HuyaSearchSuggestProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<String>>,
          List<String>,
          FutureOr<List<String>>
        >
    with $FutureModifier<List<String>>, $FutureProvider<List<String>> {
  /// The words the station completes a search to, read once per partial word.
  HuyaSearchSuggestProvider._({
    required HuyaSearchSuggestFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'huyaSearchSuggestProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$huyaSearchSuggestHash();

  @override
  String toString() {
    return r'huyaSearchSuggestProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<String>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<String>> create(Ref ref) {
    final argument = this.argument as String;
    return huyaSearchSuggest(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is HuyaSearchSuggestProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$huyaSearchSuggestHash() => r'c12ae01b80bde289e3fa6f4651512cb9db0df958';

/// The words the station completes a search to, read once per partial word.

final class HuyaSearchSuggestFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<String>>, String> {
  HuyaSearchSuggestFamily._()
    : super(
        retry: null,
        name: r'huyaSearchSuggestProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The words the station completes a search to, read once per partial word.

  HuyaSearchSuggestProvider call(String word) =>
      HuyaSearchSuggestProvider._(argument: word, from: this);

  @override
  String toString() => r'huyaSearchSuggestProvider';
}

/// Exchanges one game's home feed for a fresh batch of its hot videos.

@ProviderFor(HuyaBatchController)
final huyaBatchProvider = HuyaBatchControllerProvider._();

/// Exchanges one game's home feed for a fresh batch of its hot videos.
final class HuyaBatchControllerProvider
    extends $NotifierProvider<HuyaBatchController, HuyaBatchState> {
  /// Exchanges one game's home feed for a fresh batch of its hot videos.
  HuyaBatchControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'huyaBatchProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$huyaBatchControllerHash();

  @$internal
  @override
  HuyaBatchController create() => HuyaBatchController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HuyaBatchState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HuyaBatchState>(value),
    );
  }
}

String _$huyaBatchControllerHash() =>
    r'57601ce2790874d389f6547addcdc574c41957ec';

/// Exchanges one game's home feed for a fresh batch of its hot videos.

abstract class _$HuyaBatchController extends $Notifier<HuyaBatchState> {
  HuyaBatchState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HuyaBatchState, HuyaBatchState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HuyaBatchState, HuyaBatchState>,
              HuyaBatchState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The player page's information column width: the seam's drags land here,
/// live through [preview], stored through [set], so the next video opens at
/// the width the viewer left.

@ProviderFor(HuyaVideoColumnWidthController)
final huyaVideoColumnWidthProvider = HuyaVideoColumnWidthControllerProvider._();

/// The player page's information column width: the seam's drags land here,
/// live through [preview], stored through [set], so the next video opens at
/// the width the viewer left.
final class HuyaVideoColumnWidthControllerProvider
    extends $NotifierProvider<HuyaVideoColumnWidthController, double> {
  /// The player page's information column width: the seam's drags land here,
  /// live through [preview], stored through [set], so the next video opens at
  /// the width the viewer left.
  HuyaVideoColumnWidthControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'huyaVideoColumnWidthProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$huyaVideoColumnWidthControllerHash();

  @$internal
  @override
  HuyaVideoColumnWidthController create() => HuyaVideoColumnWidthController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(double value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<double>(value),
    );
  }
}

String _$huyaVideoColumnWidthControllerHash() =>
    r'1050f8f53fa60087ce4038e7b7340a0a767637ac';

/// The player page's information column width: the seam's drags land here,
/// live through [preview], stored through [set], so the next video opens at
/// the width the viewer left.

abstract class _$HuyaVideoColumnWidthController extends $Notifier<double> {
  double build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<double, double>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<double, double>,
              double,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
