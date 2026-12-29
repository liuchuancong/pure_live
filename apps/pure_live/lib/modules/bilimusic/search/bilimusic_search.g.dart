// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bilimusic_search.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The module's search, one ask in charge: the discover view's hand-rolled
/// state moved here so the view reads state and the controller reads the
/// wire (the module norm; the music module's search controller shape). A
/// newer ask retires the older one's answer, a bvid rides the same counter,
/// and a filter change re-asks the committed word.

@ProviderFor(BiliMusicSearchController)
final biliMusicSearchProvider = BiliMusicSearchControllerProvider._();

/// The module's search, one ask in charge: the discover view's hand-rolled
/// state moved here so the view reads state and the controller reads the
/// wire (the module norm; the music module's search controller shape). A
/// newer ask retires the older one's answer, a bvid rides the same counter,
/// and a filter change re-asks the committed word.
final class BiliMusicSearchControllerProvider
    extends $NotifierProvider<BiliMusicSearchController, BiliMusicSearchState> {
  /// The module's search, one ask in charge: the discover view's hand-rolled
  /// state moved here so the view reads state and the controller reads the
  /// wire (the module norm; the music module's search controller shape). A
  /// newer ask retires the older one's answer, a bvid rides the same counter,
  /// and a filter change re-asks the committed word.
  BiliMusicSearchControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biliMusicSearchProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$biliMusicSearchControllerHash();

  @$internal
  @override
  BiliMusicSearchController create() => BiliMusicSearchController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BiliMusicSearchState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BiliMusicSearchState>(value),
    );
  }
}

String _$biliMusicSearchControllerHash() =>
    r'3e7b5bce60f6bc98a4b5a1fc1f5d348793df7ed9';

/// The module's search, one ask in charge: the discover view's hand-rolled
/// state moved here so the view reads state and the controller reads the
/// wire (the module norm; the music module's search controller shape). A
/// newer ask retires the older one's answer, a bvid rides the same counter,
/// and a filter change re-asks the committed word.

abstract class _$BiliMusicSearchController
    extends $Notifier<BiliMusicSearchState> {
  BiliMusicSearchState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<BiliMusicSearchState, BiliMusicSearchState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<BiliMusicSearchState, BiliMusicSearchState>,
              BiliMusicSearchState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The search words this device asked before, newest first, stored so the
/// wall survives a restart — the hongguo shelf's own history, one source
/// behind the search view's chip wall.

@ProviderFor(BiliMusicSearchHistoryController)
final biliMusicSearchHistoryProvider =
    BiliMusicSearchHistoryControllerProvider._();

/// The search words this device asked before, newest first, stored so the
/// wall survives a restart — the hongguo shelf's own history, one source
/// behind the search view's chip wall.
final class BiliMusicSearchHistoryControllerProvider
    extends $NotifierProvider<BiliMusicSearchHistoryController, List<String>> {
  /// The search words this device asked before, newest first, stored so the
  /// wall survives a restart — the hongguo shelf's own history, one source
  /// behind the search view's chip wall.
  BiliMusicSearchHistoryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biliMusicSearchHistoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$biliMusicSearchHistoryControllerHash();

  @$internal
  @override
  BiliMusicSearchHistoryController create() =>
      BiliMusicSearchHistoryController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<String>>(value),
    );
  }
}

String _$biliMusicSearchHistoryControllerHash() =>
    r'78bfa938292dc382a77e351e7fd60c5306e392dc';

/// The search words this device asked before, newest first, stored so the
/// wall survives a restart — the hongguo shelf's own history, one source
/// behind the search view's chip wall.

abstract class _$BiliMusicSearchHistoryController
    extends $Notifier<List<String>> {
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

/// Trending search words from Bilibili's hot search endpoint; a refused
/// optional chip row reads as empty rather than an error banner on the
/// discover landing.

@ProviderFor(biliMusicHotWords)
final biliMusicHotWordsProvider = BiliMusicHotWordsProvider._();

/// Trending search words from Bilibili's hot search endpoint; a refused
/// optional chip row reads as empty rather than an error banner on the
/// discover landing.

final class BiliMusicHotWordsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<VodHotWord>>,
          List<VodHotWord>,
          FutureOr<List<VodHotWord>>
        >
    with $FutureModifier<List<VodHotWord>>, $FutureProvider<List<VodHotWord>> {
  /// Trending search words from Bilibili's hot search endpoint; a refused
  /// optional chip row reads as empty rather than an error banner on the
  /// discover landing.
  BiliMusicHotWordsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biliMusicHotWordsProvider',
        isAutoDispose: true,
        dependencies: <ProviderOrFamily>[vodClientProvider],
        $allTransitiveDependencies: <ProviderOrFamily>[
          BiliMusicHotWordsProvider.$allTransitiveDependencies0,
        ],
      );

  static final $allTransitiveDependencies0 = vodClientProvider;

  @override
  String debugGetCreateSourceHash() => _$biliMusicHotWordsHash();

  @$internal
  @override
  $FutureProviderElement<List<VodHotWord>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<VodHotWord>> create(Ref ref) {
    return biliMusicHotWords(ref);
  }
}

String _$biliMusicHotWordsHash() => r'e191a582fb1b0a1040407b408468a7f27e44d950';
