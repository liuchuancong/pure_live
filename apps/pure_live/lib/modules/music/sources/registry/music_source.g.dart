// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_source.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Every built-in platform the module speaks, each a lx-music source with a
/// lyric cache in front of it — the parts bin the answering list is built
/// from, what the settings pane lists and the health probe probes.

@ProviderFor(musicAllSources)
final musicAllSourcesProvider = MusicAllSourcesProvider._();

/// Every built-in platform the module speaks, each a lx-music source with a
/// lyric cache in front of it — the parts bin the answering list is built
/// from, what the settings pane lists and the health probe probes.

final class MusicAllSourcesProvider
    extends
        $FunctionalProvider<
          List<audio.MusicSource>,
          List<audio.MusicSource>,
          List<audio.MusicSource>
        >
    with $Provider<List<audio.MusicSource>> {
  /// Every built-in platform the module speaks, each a lx-music source with a
  /// lyric cache in front of it — the parts bin the answering list is built
  /// from, what the settings pane lists and the health probe probes.
  MusicAllSourcesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicAllSourcesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicAllSourcesHash();

  @$internal
  @override
  $ProviderElement<List<audio.MusicSource>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<audio.MusicSource> create(Ref ref) {
    return musicAllSources(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<audio.MusicSource> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<audio.MusicSource>>(value),
    );
  }
}

String _$musicAllSourcesHash() => r'6dd303c62d06937f9c2a2fa534817990e375dcfb';

/// The list that answers: every platform the viewer has on, in the order
/// they try. Search, discover, the 换源 walk and the downloads all read
/// this one list, so a switched-off platform stops answering everywhere at
/// once — its lyric walk stays alive, since captioning is not playing. A
/// module with every platform off could ask nothing of anyone, so the full
/// list stands in that one case until a switch returns.

@ProviderFor(musicSourceList)
final musicSourceListProvider = MusicSourceListProvider._();

/// The list that answers: every platform the viewer has on, in the order
/// they try. Search, discover, the 换源 walk and the downloads all read
/// this one list, so a switched-off platform stops answering everywhere at
/// once — its lyric walk stays alive, since captioning is not playing. A
/// module with every platform off could ask nothing of anyone, so the full
/// list stands in that one case until a switch returns.

final class MusicSourceListProvider
    extends
        $FunctionalProvider<
          List<audio.MusicSource>,
          List<audio.MusicSource>,
          List<audio.MusicSource>
        >
    with $Provider<List<audio.MusicSource>> {
  /// The list that answers: every platform the viewer has on, in the order
  /// they try. Search, discover, the 换源 walk and the downloads all read
  /// this one list, so a switched-off platform stops answering everywhere at
  /// once — its lyric walk stays alive, since captioning is not playing. A
  /// module with every platform off could ask nothing of anyone, so the full
  /// list stands in that one case until a switch returns.
  MusicSourceListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSourceListProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSourceListHash();

  @$internal
  @override
  $ProviderElement<List<audio.MusicSource>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<audio.MusicSource> create(Ref ref) {
    return musicSourceList(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<audio.MusicSource> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<audio.MusicSource>>(value),
    );
  }
}

String _$musicSourceListHash() => r'153a5447fdb5bbcef026abd674dc9a25f41185cc';

/// The module's active source: the viewer's default, or Kuwo when unset.

@ProviderFor(musicSource)
final musicSourceProvider = MusicSourceProvider._();

/// The module's active source: the viewer's default, or Kuwo when unset.

final class MusicSourceProvider
    extends
        $FunctionalProvider<
          audio.MusicSource,
          audio.MusicSource,
          audio.MusicSource
        >
    with $Provider<audio.MusicSource> {
  /// The module's active source: the viewer's default, or Kuwo when unset.
  MusicSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSourceHash();

  @$internal
  @override
  $ProviderElement<audio.MusicSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  audio.MusicSource create(Ref ref) {
    return musicSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(audio.MusicSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<audio.MusicSource>(value),
    );
  }
}

String _$musicSourceHash() => r'48fc343ea27d840f726f6bbb51e2951b2eefd5af';

/// The Kuwo source itself; its own endpoints (hot words, comments) hang off
/// the platform rather than the active source.

@ProviderFor(kwMusicSource)
final kwMusicSourceProvider = KwMusicSourceProvider._();

/// The Kuwo source itself; its own endpoints (hot words, comments) hang off
/// the platform rather than the active source.

final class KwMusicSourceProvider
    extends $FunctionalProvider<KwMusicSource, KwMusicSource, KwMusicSource>
    with $Provider<KwMusicSource> {
  /// The Kuwo source itself; its own endpoints (hot words, comments) hang off
  /// the platform rather than the active source.
  KwMusicSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'kwMusicSourceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$kwMusicSourceHash();

  @$internal
  @override
  $ProviderElement<KwMusicSource> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  KwMusicSource create(Ref ref) {
    return kwMusicSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(KwMusicSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<KwMusicSource>(value),
    );
  }
}

String _$kwMusicSourceHash() => r'c85f4cab6b53ed48ff9a2fa80c675e5c879e0871';
