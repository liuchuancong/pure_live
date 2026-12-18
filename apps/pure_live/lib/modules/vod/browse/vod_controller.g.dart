// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vod_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The vod page's state and requests, paged by scroll like the home feed.
///
/// The station's search commits a keyword and pages its hits; with no keyword
/// there is nothing to load, and the page says so instead of asking. A newer
/// query or kind always wins: an answer from a search that was replaced
/// drains without writing. The page asks for every load — a notifier never
/// loads from inside its own build.

@ProviderFor(VodController)
final vodProvider = VodControllerProvider._();

/// The vod page's state and requests, paged by scroll like the home feed.
///
/// The station's search commits a keyword and pages its hits; with no keyword
/// there is nothing to load, and the page says so instead of asking. A newer
/// query or kind always wins: an answer from a search that was replaced
/// drains without writing. The page asks for every load — a notifier never
/// loads from inside its own build.
final class VodControllerProvider
    extends $NotifierProvider<VodController, VodState> {
  /// The vod page's state and requests, paged by scroll like the home feed.
  ///
  /// The station's search commits a keyword and pages its hits; with no keyword
  /// there is nothing to load, and the page says so instead of asking. A newer
  /// query or kind always wins: an answer from a search that was replaced
  /// drains without writing. The page asks for every load — a notifier never
  /// loads from inside its own build.
  VodControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodControllerHash();

  @$internal
  @override
  VodController create() => VodController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VodState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VodState>(value),
    );
  }
}

String _$vodControllerHash() => r'f79eaa20d44f2be6c48d915927dc59bb59ac700c';

/// The vod page's state and requests, paged by scroll like the home feed.
///
/// The station's search commits a keyword and pages its hits; with no keyword
/// there is nothing to load, and the page says so instead of asking. A newer
/// query or kind always wins: an answer from a search that was replaced
/// drains without writing. The page asks for every load — a notifier never
/// loads from inside its own build.

abstract class _$VodController extends $Notifier<VodState> {
  VodState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VodState, VodState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VodState, VodState>,
              VodState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// One pipeline serves the whole module — the `api` profile fits Bilibili's
/// fixed endpoints (bounded retries, caching only where a call opts in) —
/// and the transport stays behind [LiveHttp], so proxies and cookies remain
/// the app shell's business.

@ProviderFor(vodClient)
final vodClientProvider = VodClientProvider._();

/// One pipeline serves the whole module — the `api` profile fits Bilibili's
/// fixed endpoints (bounded retries, caching only where a call opts in) —
/// and the transport stays behind [LiveHttp], so proxies and cookies remain
/// the app shell's business.

final class VodClientProvider
    extends
        $FunctionalProvider<
          BilibiliVodClient,
          BilibiliVodClient,
          BilibiliVodClient
        >
    with $Provider<BilibiliVodClient> {
  /// One pipeline serves the whole module — the `api` profile fits Bilibili's
  /// fixed endpoints (bounded retries, caching only where a call opts in) —
  /// and the transport stays behind [LiveHttp], so proxies and cookies remain
  /// the app shell's business.
  VodClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodClientHash();

  @$internal
  @override
  $ProviderElement<BilibiliVodClient> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BilibiliVodClient create(Ref ref) {
    return vodClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BilibiliVodClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BilibiliVodClient>(value),
    );
  }
}

String _$vodClientHash() => r'9661810154ad0de3c6784c6b1f621e46e09a6187';

/// One uploader's card: the follower count, the archive count and the
/// signature the video page's row reads. A station that refuses the call, or
/// an account with no card to give, answers null — the row then keeps the two
/// lines the archive's own detail carries.

@ProviderFor(vodUploaderCard)
final vodUploaderCardProvider = VodUploaderCardFamily._();

/// One uploader's card: the follower count, the archive count and the
/// signature the video page's row reads. A station that refuses the call, or
/// an account with no card to give, answers null — the row then keeps the two
/// lines the archive's own detail carries.

final class VodUploaderCardProvider
    extends
        $FunctionalProvider<AsyncValue<VodUser?>, VodUser?, FutureOr<VodUser?>>
    with $FutureModifier<VodUser?>, $FutureProvider<VodUser?> {
  /// One uploader's card: the follower count, the archive count and the
  /// signature the video page's row reads. A station that refuses the call, or
  /// an account with no card to give, answers null — the row then keeps the two
  /// lines the archive's own detail carries.
  VodUploaderCardProvider._({
    required VodUploaderCardFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'vodUploaderCardProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$vodUploaderCardHash();

  @override
  String toString() {
    return r'vodUploaderCardProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<VodUser?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<VodUser?> create(Ref ref) {
    final argument = this.argument as int;
    return vodUploaderCard(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is VodUploaderCardProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vodUploaderCardHash() => r'91e296b257e360f885b66fbdb70f5c8f43df000f';

/// One uploader's card: the follower count, the archive count and the
/// signature the video page's row reads. A station that refuses the call, or
/// an account with no card to give, answers null — the row then keeps the two
/// lines the archive's own detail carries.

final class VodUploaderCardFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<VodUser?>, int> {
  VodUploaderCardFamily._()
    : super(
        retry: null,
        name: r'vodUploaderCardProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One uploader's card: the follower count, the archive count and the
  /// signature the video page's row reads. A station that refuses the call, or
  /// an account with no card to give, answers null — the row then keeps the two
  /// lines the archive's own detail carries.

  VodUploaderCardProvider call(int mid) =>
      VodUploaderCardProvider._(argument: mid, from: this);

  @override
  String toString() => r'vodUploaderCardProvider';
}

/// The station's browse feeds, cached per key (switching tabs keeps what
/// was loaded). Each feed loads its first page on `open`; the page asks,
/// never the build.

@ProviderFor(VodFeedController)
final vodFeedProvider = VodFeedControllerProvider._();

/// The station's browse feeds, cached per key (switching tabs keeps what
/// was loaded). Each feed loads its first page on `open`; the page asks,
/// never the build.
final class VodFeedControllerProvider
    extends $NotifierProvider<VodFeedController, Map<String, VodFeedState>> {
  /// The station's browse feeds, cached per key (switching tabs keeps what
  /// was loaded). Each feed loads its first page on `open`; the page asks,
  /// never the build.
  VodFeedControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodFeedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodFeedControllerHash();

  @$internal
  @override
  VodFeedController create() => VodFeedController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, VodFeedState> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, VodFeedState>>(value),
    );
  }
}

String _$vodFeedControllerHash() => r'2b92841e1e07a2790e1995f446a2469d1f8cc825';

/// The station's browse feeds, cached per key (switching tabs keeps what
/// was loaded). Each feed loads its first page on `open`; the page asks,
/// never the build.

abstract class _$VodFeedController
    extends $Notifier<Map<String, VodFeedState>> {
  Map<String, VodFeedState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<Map<String, VodFeedState>, Map<String, VodFeedState>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<String, VodFeedState>, Map<String, VodFeedState>>,
              Map<String, VodFeedState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// One UP主's space videos, paged.

@ProviderFor(VodUploaderController)
final vodUploaderProvider = VodUploaderControllerProvider._();

/// One UP主's space videos, paged.
final class VodUploaderControllerProvider
    extends $NotifierProvider<VodUploaderController, VodUploaderState> {
  /// One UP主's space videos, paged.
  VodUploaderControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodUploaderProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodUploaderControllerHash();

  @$internal
  @override
  VodUploaderController create() => VodUploaderController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VodUploaderState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VodUploaderState>(value),
    );
  }
}

String _$vodUploaderControllerHash() =>
    r'da57feae47e396ca67f7acb69fe66ea4a7b227cd';

/// One UP主's space videos, paged.

abstract class _$VodUploaderController extends $Notifier<VodUploaderState> {
  VodUploaderState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VodUploaderState, VodUploaderState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VodUploaderState, VodUploaderState>,
              VodUploaderState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The station's completions for a half-typed word, read once per word —
/// the search field's own ask while the viewer types. A completion is
/// best-effort: a station that refuses the ask answers an empty list rather
/// than an error the field would have to carry (the huya suggest's same
/// contract).

@ProviderFor(vodSearchSuggest)
final vodSearchSuggestProvider = VodSearchSuggestFamily._();

/// The station's completions for a half-typed word, read once per word —
/// the search field's own ask while the viewer types. A completion is
/// best-effort: a station that refuses the ask answers an empty list rather
/// than an error the field would have to carry (the huya suggest's same
/// contract).

final class VodSearchSuggestProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<String>>,
          List<String>,
          FutureOr<List<String>>
        >
    with $FutureModifier<List<String>>, $FutureProvider<List<String>> {
  /// The station's completions for a half-typed word, read once per word —
  /// the search field's own ask while the viewer types. A completion is
  /// best-effort: a station that refuses the ask answers an empty list rather
  /// than an error the field would have to carry (the huya suggest's same
  /// contract).
  VodSearchSuggestProvider._({
    required VodSearchSuggestFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'vodSearchSuggestProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$vodSearchSuggestHash();

  @override
  String toString() {
    return r'vodSearchSuggestProvider'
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
    return vodSearchSuggest(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is VodSearchSuggestProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$vodSearchSuggestHash() => r'f80ac46a112f7393c797ef81c5f750627cc91324';

/// The station's completions for a half-typed word, read once per word —
/// the search field's own ask while the viewer types. A completion is
/// best-effort: a station that refuses the ask answers an empty list rather
/// than an error the field would have to carry (the huya suggest's same
/// contract).

final class VodSearchSuggestFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<String>>, String> {
  VodSearchSuggestFamily._()
    : super(
        retry: null,
        name: r'vodSearchSuggestProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The station's completions for a half-typed word, read once per word —
  /// the search field's own ask while the viewer types. A completion is
  /// best-effort: a station that refuses the ask answers an empty list rather
  /// than an error the field would have to carry (the huya suggest's same
  /// contract).

  VodSearchSuggestProvider call(String word) =>
      VodSearchSuggestProvider._(argument: word, from: this);

  @override
  String toString() => r'vodSearchSuggestProvider';
}

/// The queries the viewer searched, newest first — the reference's
/// 搜索历史, the same list the other stations keep about themselves.

@ProviderFor(VodSearchHistoryController)
final vodSearchHistoryProvider = VodSearchHistoryControllerProvider._();

/// The queries the viewer searched, newest first — the reference's
/// 搜索历史, the same list the other stations keep about themselves.
final class VodSearchHistoryControllerProvider
    extends $NotifierProvider<VodSearchHistoryController, List<String>> {
  /// The queries the viewer searched, newest first — the reference's
  /// 搜索历史, the same list the other stations keep about themselves.
  VodSearchHistoryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodSearchHistoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodSearchHistoryControllerHash();

  @$internal
  @override
  VodSearchHistoryController create() => VodSearchHistoryController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<String>>(value),
    );
  }
}

String _$vodSearchHistoryControllerHash() =>
    r'cbae8626dc64bda84bb1d8c0c44c72d81cc92465';

/// The queries the viewer searched, newest first — the reference's
/// 搜索历史, the same list the other stations keep about themselves.

abstract class _$VodSearchHistoryController extends $Notifier<List<String>> {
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
