// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_browse.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The active platform's newest albums — the discovery page's 新碟 shelf.
///
/// A platform without a new-releases endpoint answers empty; the shelf
/// hides itself on that, the module's rule for a taste answer that never
/// arrived.

@ProviderFor(musicNewAlbums)
final musicNewAlbumsProvider = MusicNewAlbumsProvider._();

/// The active platform's newest albums — the discovery page's 新碟 shelf.
///
/// A platform without a new-releases endpoint answers empty; the shelf
/// hides itself on that, the module's rule for a taste answer that never
/// arrived.

final class MusicNewAlbumsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<MusicAlbum>>,
          List<MusicAlbum>,
          FutureOr<List<MusicAlbum>>
        >
    with $FutureModifier<List<MusicAlbum>>, $FutureProvider<List<MusicAlbum>> {
  /// The active platform's newest albums — the discovery page's 新碟 shelf.
  ///
  /// A platform without a new-releases endpoint answers empty; the shelf
  /// hides itself on that, the module's rule for a taste answer that never
  /// arrived.
  MusicNewAlbumsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicNewAlbumsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicNewAlbumsHash();

  @$internal
  @override
  $FutureProviderElement<List<MusicAlbum>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<MusicAlbum>> create(Ref ref) {
    return musicNewAlbums(ref);
  }
}

String _$musicNewAlbumsHash() => r'bd8ca287f88a935be6e66d51f52c08b36fabb7c9';

/// One album's page, read from the platform that serves it.

@ProviderFor(musicAlbum)
final musicAlbumProvider = MusicAlbumFamily._();

/// One album's page, read from the platform that serves it.

final class MusicAlbumProvider
    extends
        $FunctionalProvider<
          AsyncValue<MusicAlbumDetail>,
          MusicAlbumDetail,
          FutureOr<MusicAlbumDetail>
        >
    with $FutureModifier<MusicAlbumDetail>, $FutureProvider<MusicAlbumDetail> {
  /// One album's page, read from the platform that serves it.
  MusicAlbumProvider._({
    required MusicAlbumFamily super.from,
    required MusicAlbumRequest super.argument,
  }) : super(
         retry: null,
         name: r'musicAlbumProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicAlbumHash();

  @override
  String toString() {
    return r'musicAlbumProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<MusicAlbumDetail> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<MusicAlbumDetail> create(Ref ref) {
    final argument = this.argument as MusicAlbumRequest;
    return musicAlbum(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MusicAlbumProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicAlbumHash() => r'4af757744b0a6284365b1bcc01a8f6d9896993f0';

/// One album's page, read from the platform that serves it.

final class MusicAlbumFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<MusicAlbumDetail>,
          MusicAlbumRequest
        > {
  MusicAlbumFamily._()
    : super(
        retry: null,
        name: r'musicAlbumProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One album's page, read from the platform that serves it.

  MusicAlbumProvider call(MusicAlbumRequest request) =>
      MusicAlbumProvider._(argument: request, from: this);

  @override
  String toString() => r'musicAlbumProvider';
}

/// One artist's page, read from the platform that serves it.

@ProviderFor(musicArtist)
final musicArtistProvider = MusicArtistFamily._();

/// One artist's page, read from the platform that serves it.

final class MusicArtistProvider
    extends
        $FunctionalProvider<
          AsyncValue<MusicArtistDetail>,
          MusicArtistDetail,
          FutureOr<MusicArtistDetail>
        >
    with
        $FutureModifier<MusicArtistDetail>,
        $FutureProvider<MusicArtistDetail> {
  /// One artist's page, read from the platform that serves it.
  MusicArtistProvider._({
    required MusicArtistFamily super.from,
    required MusicArtistRequest super.argument,
  }) : super(
         retry: null,
         name: r'musicArtistProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicArtistHash();

  @override
  String toString() {
    return r'musicArtistProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<MusicArtistDetail> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<MusicArtistDetail> create(Ref ref) {
    final argument = this.argument as MusicArtistRequest;
    return musicArtist(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MusicArtistProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicArtistHash() => r'b5bc4110d5b2b4111b13853eee8782e37afacf7a';

/// One artist's page, read from the platform that serves it.

final class MusicArtistFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<MusicArtistDetail>,
          MusicArtistRequest
        > {
  MusicArtistFamily._()
    : super(
        retry: null,
        name: r'musicArtistProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One artist's page, read from the platform that serves it.

  MusicArtistProvider call(MusicArtistRequest request) =>
      MusicArtistProvider._(argument: request, from: this);

  @override
  String toString() => r'musicArtistProvider';
}

/// One page of an artist's discography — the「全部专辑」answer.
///
/// A platform with [MusicArtistDiscography] pages its own endpoint; one
/// without falls back to the albums the artist page itself answered — one
/// page deep, the honest extent of what a derived walk can say.

@ProviderFor(musicArtistAlbumsPage)
final musicArtistAlbumsPageProvider = MusicArtistAlbumsPageFamily._();

/// One page of an artist's discography — the「全部专辑」answer.
///
/// A platform with [MusicArtistDiscography] pages its own endpoint; one
/// without falls back to the albums the artist page itself answered — one
/// page deep, the honest extent of what a derived walk can say.

final class MusicArtistAlbumsPageProvider
    extends
        $FunctionalProvider<
          AsyncValue<audio.MusicSourcePage<MusicAlbum>>,
          audio.MusicSourcePage<MusicAlbum>,
          FutureOr<audio.MusicSourcePage<MusicAlbum>>
        >
    with
        $FutureModifier<audio.MusicSourcePage<MusicAlbum>>,
        $FutureProvider<audio.MusicSourcePage<MusicAlbum>> {
  /// One page of an artist's discography — the「全部专辑」answer.
  ///
  /// A platform with [MusicArtistDiscography] pages its own endpoint; one
  /// without falls back to the albums the artist page itself answered — one
  /// page deep, the honest extent of what a derived walk can say.
  MusicArtistAlbumsPageProvider._({
    required MusicArtistAlbumsPageFamily super.from,
    required (MusicArtistRequest, {int page}) super.argument,
  }) : super(
         retry: null,
         name: r'musicArtistAlbumsPageProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicArtistAlbumsPageHash();

  @override
  String toString() {
    return r'musicArtistAlbumsPageProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<audio.MusicSourcePage<MusicAlbum>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<audio.MusicSourcePage<MusicAlbum>> create(Ref ref) {
    final argument = this.argument as (MusicArtistRequest, {int page});
    return musicArtistAlbumsPage(ref, argument.$1, page: argument.page);
  }

  @override
  bool operator ==(Object other) {
    return other is MusicArtistAlbumsPageProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicArtistAlbumsPageHash() =>
    r'cad8dca51b22b3d7109249a62057adae75cb47a0';

/// One page of an artist's discography — the「全部专辑」answer.
///
/// A platform with [MusicArtistDiscography] pages its own endpoint; one
/// without falls back to the albums the artist page itself answered — one
/// page deep, the honest extent of what a derived walk can say.

final class MusicArtistAlbumsPageFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<audio.MusicSourcePage<MusicAlbum>>,
          (MusicArtistRequest, {int page})
        > {
  MusicArtistAlbumsPageFamily._()
    : super(
        retry: null,
        name: r'musicArtistAlbumsPageProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One page of an artist's discography — the「全部专辑」answer.
  ///
  /// A platform with [MusicArtistDiscography] pages its own endpoint; one
  /// without falls back to the albums the artist page itself answered — one
  /// page deep, the honest extent of what a derived walk can say.

  MusicArtistAlbumsPageProvider call(
    MusicArtistRequest request, {
    int page = 1,
  }) => MusicArtistAlbumsPageProvider._(
    argument: (request, page: page),
    from: this,
  );

  @override
  String toString() => r'musicArtistAlbumsPageProvider';
}

/// The artists one artist's page lists as its relations — the platform's own
/// taste, read beside the page itself.
///
/// Only ever watched behind a [musicArtistRelationsIn] check, so an
/// incapable platform never reaches the throw.

@ProviderFor(musicRelatedArtists)
final musicRelatedArtistsProvider = MusicRelatedArtistsFamily._();

/// The artists one artist's page lists as its relations — the platform's own
/// taste, read beside the page itself.
///
/// Only ever watched behind a [musicArtistRelationsIn] check, so an
/// incapable platform never reaches the throw.

final class MusicRelatedArtistsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<MusicRelatedArtist>>,
          List<MusicRelatedArtist>,
          FutureOr<List<MusicRelatedArtist>>
        >
    with
        $FutureModifier<List<MusicRelatedArtist>>,
        $FutureProvider<List<MusicRelatedArtist>> {
  /// The artists one artist's page lists as its relations — the platform's own
  /// taste, read beside the page itself.
  ///
  /// Only ever watched behind a [musicArtistRelationsIn] check, so an
  /// incapable platform never reaches the throw.
  MusicRelatedArtistsProvider._({
    required MusicRelatedArtistsFamily super.from,
    required MusicArtistRequest super.argument,
  }) : super(
         retry: null,
         name: r'musicRelatedArtistsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicRelatedArtistsHash();

  @override
  String toString() {
    return r'musicRelatedArtistsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<MusicRelatedArtist>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<MusicRelatedArtist>> create(Ref ref) {
    final argument = this.argument as MusicArtistRequest;
    return musicRelatedArtists(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MusicRelatedArtistsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicRelatedArtistsHash() =>
    r'da603665778af01d20dc9ac9340a51c309263564';

/// The artists one artist's page lists as its relations — the platform's own
/// taste, read beside the page itself.
///
/// Only ever watched behind a [musicArtistRelationsIn] check, so an
/// incapable platform never reaches the throw.

final class MusicRelatedArtistsFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<List<MusicRelatedArtist>>,
          MusicArtistRequest
        > {
  MusicRelatedArtistsFamily._()
    : super(
        retry: null,
        name: r'musicRelatedArtistsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The artists one artist's page lists as its relations — the platform's own
  /// taste, read beside the page itself.
  ///
  /// Only ever watched behind a [musicArtistRelationsIn] check, so an
  /// incapable platform never reaches the throw.

  MusicRelatedArtistsProvider call(MusicArtistRequest request) =>
      MusicRelatedArtistsProvider._(argument: request, from: this);

  @override
  String toString() => r'musicRelatedArtistsProvider';
}

/// The songs one similar-songs page lists, read from the platform that
/// serves it.
///
/// Only ever watched behind a [musicTrackRelationsIn] check, so an
/// incapable platform never reaches the throw.

@ProviderFor(musicSimilarTracks)
final musicSimilarTracksProvider = MusicSimilarTracksFamily._();

/// The songs one similar-songs page lists, read from the platform that
/// serves it.
///
/// Only ever watched behind a [musicTrackRelationsIn] check, so an
/// incapable platform never reaches the throw.

final class MusicSimilarTracksProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<audio.MusicTrack>>,
          List<audio.MusicTrack>,
          FutureOr<List<audio.MusicTrack>>
        >
    with
        $FutureModifier<List<audio.MusicTrack>>,
        $FutureProvider<List<audio.MusicTrack>> {
  /// The songs one similar-songs page lists, read from the platform that
  /// serves it.
  ///
  /// Only ever watched behind a [musicTrackRelationsIn] check, so an
  /// incapable platform never reaches the throw.
  MusicSimilarTracksProvider._({
    required MusicSimilarTracksFamily super.from,
    required MusicSimilarRequest super.argument,
  }) : super(
         retry: null,
         name: r'musicSimilarTracksProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$musicSimilarTracksHash();

  @override
  String toString() {
    return r'musicSimilarTracksProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<audio.MusicTrack>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<audio.MusicTrack>> create(Ref ref) {
    final argument = this.argument as MusicSimilarRequest;
    return musicSimilarTracks(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is MusicSimilarTracksProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$musicSimilarTracksHash() =>
    r'2a521f2a38d281aea632e4fa7f2e24bb2f45a2ec';

/// The songs one similar-songs page lists, read from the platform that
/// serves it.
///
/// Only ever watched behind a [musicTrackRelationsIn] check, so an
/// incapable platform never reaches the throw.

final class MusicSimilarTracksFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<List<audio.MusicTrack>>,
          MusicSimilarRequest
        > {
  MusicSimilarTracksFamily._()
    : super(
        retry: null,
        name: r'musicSimilarTracksProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The songs one similar-songs page lists, read from the platform that
  /// serves it.
  ///
  /// Only ever watched behind a [musicTrackRelationsIn] check, so an
  /// incapable platform never reaches the throw.

  MusicSimilarTracksProvider call(MusicSimilarRequest request) =>
      MusicSimilarTracksProvider._(argument: request, from: this);

  @override
  String toString() => r'musicSimilarTracksProvider';
}
