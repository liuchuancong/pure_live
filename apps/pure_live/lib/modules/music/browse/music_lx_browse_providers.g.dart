// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_lx_browse_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(musicPlazaHotTagsFor)
final musicPlazaHotTagsForProvider = MusicPlazaHotTagsForFamily._();

final class MusicPlazaHotTagsForProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<MusicPlaylistTag>>,
          List<MusicPlaylistTag>,
          FutureOr<List<MusicPlaylistTag>>
        >
    with
        $FutureModifier<List<MusicPlaylistTag>>,
        $FutureProvider<List<MusicPlaylistTag>> {
  MusicPlazaHotTagsForProvider._({
    required MusicPlazaHotTagsForFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'musicPlazaHotTagsForProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicPlazaHotTagsForHash();

  @override
  String toString() {
    return r'musicPlazaHotTagsForProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<MusicPlaylistTag>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<MusicPlaylistTag>> create(Ref ref) {
    final argument = this.argument as String;
    return musicPlazaHotTagsFor(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MusicPlazaHotTagsForProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicPlazaHotTagsForHash() =>
    r'cec3acfd4576514583a48360ccc9eb804544d5f5';

final class MusicPlazaHotTagsForFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<MusicPlaylistTag>>, String> {
  MusicPlazaHotTagsForFamily._()
    : super(
        retry: null,
        name: r'musicPlazaHotTagsForProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  MusicPlazaHotTagsForProvider call(String sourceId) =>
      MusicPlazaHotTagsForProvider._(argument: sourceId, from: this);

  @override
  String toString() => r'musicPlazaHotTagsForProvider';
}

@ProviderFor(musicPlazaTagGroupsFor)
final musicPlazaTagGroupsForProvider = MusicPlazaTagGroupsForFamily._();

final class MusicPlazaTagGroupsForProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<MusicPlaylistTagGroup>>,
          List<MusicPlaylistTagGroup>,
          FutureOr<List<MusicPlaylistTagGroup>>
        >
    with
        $FutureModifier<List<MusicPlaylistTagGroup>>,
        $FutureProvider<List<MusicPlaylistTagGroup>> {
  MusicPlazaTagGroupsForProvider._({
    required MusicPlazaTagGroupsForFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'musicPlazaTagGroupsForProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicPlazaTagGroupsForHash();

  @override
  String toString() {
    return r'musicPlazaTagGroupsForProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<MusicPlaylistTagGroup>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<MusicPlaylistTagGroup>> create(Ref ref) {
    final argument = this.argument as String;
    return musicPlazaTagGroupsFor(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MusicPlazaTagGroupsForProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicPlazaTagGroupsForHash() =>
    r'aa7bb58697f550400acb2e0784d60d1bd48be0e9';

final class MusicPlazaTagGroupsForFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<List<MusicPlaylistTagGroup>>,
          String
        > {
  MusicPlazaTagGroupsForFamily._()
    : super(
        retry: null,
        name: r'musicPlazaTagGroupsForProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  MusicPlazaTagGroupsForProvider call(String sourceId) =>
      MusicPlazaTagGroupsForProvider._(argument: sourceId, from: this);

  @override
  String toString() => r'musicPlazaTagGroupsForProvider';
}

@ProviderFor(musicPlazaPageFor)
final musicPlazaPageForProvider = MusicPlazaPageForFamily._();

final class MusicPlazaPageForProvider
    extends
        $FunctionalProvider<
          AsyncValue<MusicPlaylistPage>,
          MusicPlaylistPage,
          FutureOr<MusicPlaylistPage>
        >
    with
        $FutureModifier<MusicPlaylistPage>,
        $FutureProvider<MusicPlaylistPage> {
  MusicPlazaPageForProvider._({
    required MusicPlazaPageForFamily super.from,
    required MusicPlazaPageQuery super.argument,
  }) : super(
         retry: null,
         name: r'musicPlazaPageForProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicPlazaPageForHash();

  @override
  String toString() {
    return r'musicPlazaPageForProvider'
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
    final argument = this.argument as MusicPlazaPageQuery;
    return musicPlazaPageFor(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MusicPlazaPageForProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicPlazaPageForHash() => r'e9291663dbc262a4481f1ebe721d816d68ba07df';

final class MusicPlazaPageForFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<MusicPlaylistPage>,
          MusicPlazaPageQuery
        > {
  MusicPlazaPageForFamily._()
    : super(
        retry: null,
        name: r'musicPlazaPageForProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  MusicPlazaPageForProvider call(MusicPlazaPageQuery query) =>
      MusicPlazaPageForProvider._(argument: query, from: this);

  @override
  String toString() => r'musicPlazaPageForProvider';
}

@ProviderFor(musicSourcePlaylistDetailFor)
final musicSourcePlaylistDetailForProvider =
    MusicSourcePlaylistDetailForFamily._();

final class MusicSourcePlaylistDetailForProvider
    extends
        $FunctionalProvider<
          AsyncValue<MusicOnlinePlaylistDetail>,
          MusicOnlinePlaylistDetail,
          FutureOr<MusicOnlinePlaylistDetail>
        >
    with
        $FutureModifier<MusicOnlinePlaylistDetail>,
        $FutureProvider<MusicOnlinePlaylistDetail> {
  MusicSourcePlaylistDetailForProvider._({
    required MusicSourcePlaylistDetailForFamily super.from,
    required MusicSourceItemKey super.argument,
  }) : super(
         retry: null,
         name: r'musicSourcePlaylistDetailForProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicSourcePlaylistDetailForHash();

  @override
  String toString() {
    return r'musicSourcePlaylistDetailForProvider'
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
    final argument = this.argument as MusicSourceItemKey;
    return musicSourcePlaylistDetailFor(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MusicSourcePlaylistDetailForProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicSourcePlaylistDetailForHash() =>
    r'c91c47840c874aea10bdf7e86a626543cf3f3a3f';

final class MusicSourcePlaylistDetailForFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<MusicOnlinePlaylistDetail>,
          MusicSourceItemKey
        > {
  MusicSourcePlaylistDetailForFamily._()
    : super(
        retry: null,
        name: r'musicSourcePlaylistDetailForProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  MusicSourcePlaylistDetailForProvider call(MusicSourceItemKey key) =>
      MusicSourcePlaylistDetailForProvider._(argument: key, from: this);

  @override
  String toString() => r'musicSourcePlaylistDetailForProvider';
}

@ProviderFor(musicSonglistSearchFor)
final musicSonglistSearchForProvider = MusicSonglistSearchForFamily._();

final class MusicSonglistSearchForProvider
    extends
        $FunctionalProvider<
          AsyncValue<MusicPlaylistPage>,
          MusicPlaylistPage,
          FutureOr<MusicPlaylistPage>
        >
    with
        $FutureModifier<MusicPlaylistPage>,
        $FutureProvider<MusicPlaylistPage> {
  MusicSonglistSearchForProvider._({
    required MusicSonglistSearchForFamily super.from,
    required MusicSonglistSearchQuery super.argument,
  }) : super(
         retry: null,
         name: r'musicSonglistSearchForProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicSonglistSearchForHash();

  @override
  String toString() {
    return r'musicSonglistSearchForProvider'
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
    final argument = this.argument as MusicSonglistSearchQuery;
    return musicSonglistSearchFor(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MusicSonglistSearchForProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicSonglistSearchForHash() =>
    r'95577ed5fdcc7d3f5ab440cae2b4318360bf4c67';

final class MusicSonglistSearchForFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<MusicPlaylistPage>,
          MusicSonglistSearchQuery
        > {
  MusicSonglistSearchForFamily._()
    : super(
        retry: null,
        name: r'musicSonglistSearchForProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  MusicSonglistSearchForProvider call(MusicSonglistSearchQuery query) =>
      MusicSonglistSearchForProvider._(argument: query, from: this);

  @override
  String toString() => r'musicSonglistSearchForProvider';
}

@ProviderFor(musicSourceCatalogsFor)
final musicSourceCatalogsForProvider = MusicSourceCatalogsForFamily._();

final class MusicSourceCatalogsForProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<audio.MusicCatalog>>,
          List<audio.MusicCatalog>,
          FutureOr<List<audio.MusicCatalog>>
        >
    with
        $FutureModifier<List<audio.MusicCatalog>>,
        $FutureProvider<List<audio.MusicCatalog>> {
  MusicSourceCatalogsForProvider._({
    required MusicSourceCatalogsForFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'musicSourceCatalogsForProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicSourceCatalogsForHash();

  @override
  String toString() {
    return r'musicSourceCatalogsForProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<audio.MusicCatalog>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<audio.MusicCatalog>> create(Ref ref) {
    final argument = this.argument as String;
    return musicSourceCatalogsFor(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MusicSourceCatalogsForProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicSourceCatalogsForHash() =>
    r'8da7b4d32402741cf74b976bc0e23deab99470f9';

final class MusicSourceCatalogsForFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<audio.MusicCatalog>>, String> {
  MusicSourceCatalogsForFamily._()
    : super(
        retry: null,
        name: r'musicSourceCatalogsForProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  MusicSourceCatalogsForProvider call(String sourceId) =>
      MusicSourceCatalogsForProvider._(argument: sourceId, from: this);

  @override
  String toString() => r'musicSourceCatalogsForProvider';
}

@ProviderFor(musicSourceCatalogItemsFor)
final musicSourceCatalogItemsForProvider = MusicSourceCatalogItemsForFamily._();

final class MusicSourceCatalogItemsForProvider
    extends
        $FunctionalProvider<
          AsyncValue<audio.MusicSourcePage<audio.MusicTrack>>,
          audio.MusicSourcePage<audio.MusicTrack>,
          FutureOr<audio.MusicSourcePage<audio.MusicTrack>>
        >
    with
        $FutureModifier<audio.MusicSourcePage<audio.MusicTrack>>,
        $FutureProvider<audio.MusicSourcePage<audio.MusicTrack>> {
  MusicSourceCatalogItemsForProvider._({
    required MusicSourceCatalogItemsForFamily super.from,
    required MusicCatalogItemsQuery super.argument,
  }) : super(
         retry: null,
         name: r'musicSourceCatalogItemsForProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicSourceCatalogItemsForHash();

  @override
  String toString() {
    return r'musicSourceCatalogItemsForProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<audio.MusicSourcePage<audio.MusicTrack>>
  $createElement($ProviderPointer pointer) => $FutureProviderElement(pointer);

  @override
  FutureOr<audio.MusicSourcePage<audio.MusicTrack>> create(Ref ref) {
    final argument = this.argument as MusicCatalogItemsQuery;
    return musicSourceCatalogItemsFor(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MusicSourceCatalogItemsForProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicSourceCatalogItemsForHash() =>
    r'7910fe2359de91cbbd9860f02b88a7ef3a7a2d07';

final class MusicSourceCatalogItemsForFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<audio.MusicSourcePage<audio.MusicTrack>>,
          MusicCatalogItemsQuery
        > {
  MusicSourceCatalogItemsForFamily._()
    : super(
        retry: null,
        name: r'musicSourceCatalogItemsForProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  MusicSourceCatalogItemsForProvider call(MusicCatalogItemsQuery key) =>
      MusicSourceCatalogItemsForProvider._(argument: key, from: this);

  @override
  String toString() => r'musicSourceCatalogItemsForProvider';
}

@ProviderFor(musicHotSearchesFor)
final musicHotSearchesForProvider = MusicHotSearchesForFamily._();

final class MusicHotSearchesForProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<String>>,
          List<String>,
          FutureOr<List<String>>
        >
    with $FutureModifier<List<String>>, $FutureProvider<List<String>> {
  MusicHotSearchesForProvider._({
    required MusicHotSearchesForFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'musicHotSearchesForProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicHotSearchesForHash();

  @override
  String toString() {
    return r'musicHotSearchesForProvider'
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
    return musicHotSearchesFor(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MusicHotSearchesForProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicHotSearchesForHash() =>
    r'3a48383c73b2e2206dfec09019489fbc82b3b1db';

final class MusicHotSearchesForFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<String>>, String> {
  MusicHotSearchesForFamily._()
    : super(
        retry: null,
        name: r'musicHotSearchesForProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  MusicHotSearchesForProvider call(String sourceId) =>
      MusicHotSearchesForProvider._(argument: sourceId, from: this);

  @override
  String toString() => r'musicHotSearchesForProvider';
}

@ProviderFor(musicSearchSuggestionsFor)
final musicSearchSuggestionsForProvider = MusicSearchSuggestionsForFamily._();

final class MusicSearchSuggestionsForProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<String>>,
          List<String>,
          FutureOr<List<String>>
        >
    with $FutureModifier<List<String>>, $FutureProvider<List<String>> {
  MusicSearchSuggestionsForProvider._({
    required MusicSearchSuggestionsForFamily super.from,
    required MusicSuggestionQuery super.argument,
  }) : super(
         retry: null,
         name: r'musicSearchSuggestionsForProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicSearchSuggestionsForHash();

  @override
  String toString() {
    return r'musicSearchSuggestionsForProvider'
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
    final argument = this.argument as MusicSuggestionQuery;
    return musicSearchSuggestionsFor(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MusicSearchSuggestionsForProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicSearchSuggestionsForHash() =>
    r'0861a7de2bd693da923e8cfc4f69076d3548ffa5';

final class MusicSearchSuggestionsForFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<List<String>>,
          MusicSuggestionQuery
        > {
  MusicSearchSuggestionsForFamily._()
    : super(
        retry: null,
        name: r'musicSearchSuggestionsForProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  MusicSearchSuggestionsForProvider call(MusicSuggestionQuery key) =>
      MusicSearchSuggestionsForProvider._(argument: key, from: this);

  @override
  String toString() => r'musicSearchSuggestionsForProvider';
}
