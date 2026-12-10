// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_browse.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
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
