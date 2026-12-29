// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vod_hot_words.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The station's trending searches — the billboard its own search page
/// opens with (`search/square`), kept for the session: a billboard is the
/// same for every viewer for a while, and the idle search face reads it
/// on every visit. A station that would not answer is an empty board — the
/// face then keeps its history alone.

@ProviderFor(vodHotWords)
final vodHotWordsProvider = VodHotWordsProvider._();

/// The station's trending searches — the billboard its own search page
/// opens with (`search/square`), kept for the session: a billboard is the
/// same for every viewer for a while, and the idle search face reads it
/// on every visit. A station that would not answer is an empty board — the
/// face then keeps its history alone.

final class VodHotWordsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<VodHotWord>>,
          List<VodHotWord>,
          FutureOr<List<VodHotWord>>
        >
    with $FutureModifier<List<VodHotWord>>, $FutureProvider<List<VodHotWord>> {
  /// The station's trending searches — the billboard its own search page
  /// opens with (`search/square`), kept for the session: a billboard is the
  /// same for every viewer for a while, and the idle search face reads it
  /// on every visit. A station that would not answer is an empty board — the
  /// face then keeps its history alone.
  VodHotWordsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodHotWordsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodHotWordsHash();

  @$internal
  @override
  $FutureProviderElement<List<VodHotWord>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<VodHotWord>> create(Ref ref) {
    return vodHotWords(ref);
  }
}

String _$vodHotWordsHash() => r'3137af1201d2ea82b93c97a25ca30ffde27e4622';

/// The word the station's own search box holds as its hint — the page's
/// placeholder while the field is empty. Silence on any refusal keeps the
/// app's own hint.

@ProviderFor(vodDefaultSearchWord)
final vodDefaultSearchWordProvider = VodDefaultSearchWordProvider._();

/// The word the station's own search box holds as its hint — the page's
/// placeholder while the field is empty. Silence on any refusal keeps the
/// app's own hint.

final class VodDefaultSearchWordProvider
    extends $FunctionalProvider<AsyncValue<String?>, String?, FutureOr<String?>>
    with $FutureModifier<String?>, $FutureProvider<String?> {
  /// The word the station's own search box holds as its hint — the page's
  /// placeholder while the field is empty. Silence on any refusal keeps the
  /// app's own hint.
  VodDefaultSearchWordProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodDefaultSearchWordProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodDefaultSearchWordHash();

  @$internal
  @override
  $FutureProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String?> create(Ref ref) {
    return vodDefaultSearchWord(ref);
  }
}

String _$vodDefaultSearchWordHash() =>
    r'7b92613a12b0d43ad8b79981a94c8900bbda1c34';
