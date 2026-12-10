// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_online_playlists.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The online-playlist browsers' data (在线歌单): tag listings, the pages
/// under a tag and one playlist's tracks. Platforms carry the capability as
/// an [OnlinePlaylists] mixin; the Netease and QQ channels implement it.
///
/// Every one of these asks [musicCapabilityOf] rather than testing the active
/// source directly: `musicSourceProvider` hands out the platform under its
/// lyric wrappers, which carry the [audio.MusicSource] contract and nothing
/// beside it — read directly, a full plaza would look like a source with none.

@ProviderFor(musicOnlineHotTags)
final musicOnlineHotTagsProvider = MusicOnlineHotTagsProvider._();

/// The online-playlist browsers' data (在线歌单): tag listings, the pages
/// under a tag and one playlist's tracks. Platforms carry the capability as
/// an [OnlinePlaylists] mixin; the Netease and QQ channels implement it.
///
/// Every one of these asks [musicCapabilityOf] rather than testing the active
/// source directly: `musicSourceProvider` hands out the platform under its
/// lyric wrappers, which carry the [audio.MusicSource] contract and nothing
/// beside it — read directly, a full plaza would look like a source with none.

final class MusicOnlineHotTagsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<MusicPlaylistTag>>,
          List<MusicPlaylistTag>,
          FutureOr<List<MusicPlaylistTag>>
        >
    with
        $FutureModifier<List<MusicPlaylistTag>>,
        $FutureProvider<List<MusicPlaylistTag>> {
  /// The online-playlist browsers' data (在线歌单): tag listings, the pages
  /// under a tag and one playlist's tracks. Platforms carry the capability as
  /// an [OnlinePlaylists] mixin; the Netease and QQ channels implement it.
  ///
  /// Every one of these asks [musicCapabilityOf] rather than testing the active
  /// source directly: `musicSourceProvider` hands out the platform under its
  /// lyric wrappers, which carry the [audio.MusicSource] contract and nothing
  /// beside it — read directly, a full plaza would look like a source with none.
  MusicOnlineHotTagsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicOnlineHotTagsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicOnlineHotTagsHash();

  @$internal
  @override
  $FutureProviderElement<List<MusicPlaylistTag>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<MusicPlaylistTag>> create(Ref ref) {
    return musicOnlineHotTags(ref);
  }
}

String _$musicOnlineHotTagsHash() =>
    r'ac56871c0e452e19a89f63f19ad381877782fdc1';

/// The plaza's sort tabs; a source without them shows none.

@ProviderFor(musicPlaylistSorts)
final musicPlaylistSortsProvider = MusicPlaylistSortsProvider._();

/// The plaza's sort tabs; a source without them shows none.

final class MusicPlaylistSortsProvider
    extends
        $FunctionalProvider<
          List<MusicPlazaSort>,
          List<MusicPlazaSort>,
          List<MusicPlazaSort>
        >
    with $Provider<List<MusicPlazaSort>> {
  /// The plaza's sort tabs; a source without them shows none.
  MusicPlaylistSortsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicPlaylistSortsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicPlaylistSortsHash();

  @$internal
  @override
  $ProviderElement<List<MusicPlazaSort>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<MusicPlazaSort> create(Ref ref) {
    return musicPlaylistSorts(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<MusicPlazaSort> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<MusicPlazaSort>>(value),
    );
  }
}

String _$musicPlaylistSortsHash() =>
    r'22e804f1155351993fcc668fcc958f37c2da0375';

/// The plaza's category tree (歌单分类): one group per category, its tags
/// inside. A source without the tree has none and the browser keeps to the
/// hot tags.

@ProviderFor(musicPlaylistTagGroups)
final musicPlaylistTagGroupsProvider = MusicPlaylistTagGroupsProvider._();

/// The plaza's category tree (歌单分类): one group per category, its tags
/// inside. A source without the tree has none and the browser keeps to the
/// hot tags.

final class MusicPlaylistTagGroupsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<MusicPlaylistTagGroup>>,
          List<MusicPlaylistTagGroup>,
          FutureOr<List<MusicPlaylistTagGroup>>
        >
    with
        $FutureModifier<List<MusicPlaylistTagGroup>>,
        $FutureProvider<List<MusicPlaylistTagGroup>> {
  /// The plaza's category tree (歌单分类): one group per category, its tags
  /// inside. A source without the tree has none and the browser keeps to the
  /// hot tags.
  MusicPlaylistTagGroupsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicPlaylistTagGroupsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicPlaylistTagGroupsHash();

  @$internal
  @override
  $FutureProviderElement<List<MusicPlaylistTagGroup>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<MusicPlaylistTagGroup>> create(Ref ref) {
    return musicPlaylistTagGroups(ref);
  }
}

String _$musicPlaylistTagGroupsHash() =>
    r'758882c0aa3aa5175beb8fbd64adaf429f4f1afc';

@ProviderFor(musicOnlinePlaylists)
final musicOnlinePlaylistsProvider = MusicOnlinePlaylistsFamily._();

final class MusicOnlinePlaylistsProvider
    extends
        $FunctionalProvider<
          AsyncValue<MusicPlaylistPage>,
          MusicPlaylistPage,
          FutureOr<MusicPlaylistPage>
        >
    with
        $FutureModifier<MusicPlaylistPage>,
        $FutureProvider<MusicPlaylistPage> {
  MusicOnlinePlaylistsProvider._({
    required MusicOnlinePlaylistsFamily super.from,
    required MusicOnlinePlaylistKey super.argument,
  }) : super(
         retry: null,
         name: r'musicOnlinePlaylistsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicOnlinePlaylistsHash();

  @override
  String toString() {
    return r'musicOnlinePlaylistsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<MusicPlaylistPage> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<MusicPlaylistPage> create(Ref ref) {
    final argument = this.argument as MusicOnlinePlaylistKey;
    return musicOnlinePlaylists(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MusicOnlinePlaylistsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicOnlinePlaylistsHash() =>
    r'f2a2033ea54c0d2e982b8941ca1ba300fd02226f';

final class MusicOnlinePlaylistsFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<MusicPlaylistPage>,
          MusicOnlinePlaylistKey
        > {
  MusicOnlinePlaylistsFamily._()
    : super(
        retry: null,
        name: r'musicOnlinePlaylistsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  MusicOnlinePlaylistsProvider call(MusicOnlinePlaylistKey key) =>
      MusicOnlinePlaylistsProvider._(argument: key, from: this);

  @override
  String toString() => r'musicOnlinePlaylistsProvider';
}

@ProviderFor(musicOnlinePlaylistDetail)
final musicOnlinePlaylistDetailProvider = MusicOnlinePlaylistDetailFamily._();

final class MusicOnlinePlaylistDetailProvider
    extends
        $FunctionalProvider<
          AsyncValue<MusicOnlinePlaylistDetail>,
          MusicOnlinePlaylistDetail,
          FutureOr<MusicOnlinePlaylistDetail>
        >
    with
        $FutureModifier<MusicOnlinePlaylistDetail>,
        $FutureProvider<MusicOnlinePlaylistDetail> {
  MusicOnlinePlaylistDetailProvider._({
    required MusicOnlinePlaylistDetailFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'musicOnlinePlaylistDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicOnlinePlaylistDetailHash();

  @override
  String toString() {
    return r'musicOnlinePlaylistDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<MusicOnlinePlaylistDetail> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<MusicOnlinePlaylistDetail> create(Ref ref) {
    final argument = this.argument as String;
    return musicOnlinePlaylistDetail(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MusicOnlinePlaylistDetailProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicOnlinePlaylistDetailHash() =>
    r'2c57102260753ef2ee8c679d48aeb1f54face75a';

final class MusicOnlinePlaylistDetailFamily extends $Family
    with
        $FunctionalFamilyOverride<FutureOr<MusicOnlinePlaylistDetail>, String> {
  MusicOnlinePlaylistDetailFamily._()
    : super(
        retry: null,
        name: r'musicOnlinePlaylistDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  MusicOnlinePlaylistDetailProvider call(String id) =>
      MusicOnlinePlaylistDetailProvider._(argument: id, from: this);

  @override
  String toString() => r'musicOnlinePlaylistDetailProvider';
}

@ProviderFor(musicSonglistSearch)
final musicSonglistSearchProvider = MusicSonglistSearchFamily._();

final class MusicSonglistSearchProvider
    extends
        $FunctionalProvider<
          AsyncValue<MusicPlaylistPage>,
          MusicPlaylistPage,
          FutureOr<MusicPlaylistPage>
        >
    with
        $FutureModifier<MusicPlaylistPage>,
        $FutureProvider<MusicPlaylistPage> {
  MusicSonglistSearchProvider._({
    required MusicSonglistSearchFamily super.from,
    required MusicSonglistSearchKey super.argument,
  }) : super(
         retry: null,
         name: r'musicSonglistSearchProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicSonglistSearchHash();

  @override
  String toString() {
    return r'musicSonglistSearchProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<MusicPlaylistPage> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<MusicPlaylistPage> create(Ref ref) {
    final argument = this.argument as MusicSonglistSearchKey;
    return musicSonglistSearch(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MusicSonglistSearchProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicSonglistSearchHash() =>
    r'086943193a4ee9a5c44c5df41f4165e2cf014563';

final class MusicSonglistSearchFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<MusicPlaylistPage>,
          MusicSonglistSearchKey
        > {
  MusicSonglistSearchFamily._()
    : super(
        retry: null,
        name: r'musicSonglistSearchProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  MusicSonglistSearchProvider call(MusicSonglistSearchKey key) =>
      MusicSonglistSearchProvider._(argument: key, from: this);

  @override
  String toString() => r'musicSonglistSearchProvider';
}
