// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_source_cache.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The lyric cache's current size for the cache page; re-read after a clear.

@ProviderFor(musicLyricCacheCount)
final musicLyricCacheCountProvider = MusicLyricCacheCountProvider._();

/// The lyric cache's current size for the cache page; re-read after a clear.

final class MusicLyricCacheCountProvider
    extends $FunctionalProvider<AsyncValue<int>, int, FutureOr<int>>
    with $FutureModifier<int>, $FutureProvider<int> {
  /// The lyric cache's current size for the cache page; re-read after a clear.
  MusicLyricCacheCountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicLyricCacheCountProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicLyricCacheCountHash();

  @$internal
  @override
  $FutureProviderElement<int> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<int> create(Ref ref) {
    return musicLyricCacheCount(ref);
  }
}

String _$musicLyricCacheCountHash() =>
    r'67734407a0dac8b3fe0775cbe70257de64cad3b7';
