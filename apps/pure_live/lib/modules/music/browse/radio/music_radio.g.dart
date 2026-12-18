// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_radio.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The 每日推荐 mix: the listener's own taste — favourites and recent plays —
/// widened by the platform's similar-song relations, dealt fresh every day
/// from a day-stamped seed.
///
/// The relations walk is best effort: each seed gets one bounded call, and
/// whatever answers joins the hand while the rest of the mix is already the
/// listener's own songs. A listener with no library yet answers an empty list
/// — the landing page hides its shelf rather than promising a mix it cannot
/// build.

@ProviderFor(musicDailyMix)
final musicDailyMixProvider = MusicDailyMixProvider._();

/// The 每日推荐 mix: the listener's own taste — favourites and recent plays —
/// widened by the platform's similar-song relations, dealt fresh every day
/// from a day-stamped seed.
///
/// The relations walk is best effort: each seed gets one bounded call, and
/// whatever answers joins the hand while the rest of the mix is already the
/// listener's own songs. A listener with no library yet answers an empty list
/// — the landing page hides its shelf rather than promising a mix it cannot
/// build.

final class MusicDailyMixProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<audio.MusicTrack>>,
          List<audio.MusicTrack>,
          FutureOr<List<audio.MusicTrack>>
        >
    with
        $FutureModifier<List<audio.MusicTrack>>,
        $FutureProvider<List<audio.MusicTrack>> {
  /// The 每日推荐 mix: the listener's own taste — favourites and recent plays —
  /// widened by the platform's similar-song relations, dealt fresh every day
  /// from a day-stamped seed.
  ///
  /// The relations walk is best effort: each seed gets one bounded call, and
  /// whatever answers joins the hand while the rest of the mix is already the
  /// listener's own songs. A listener with no library yet answers an empty list
  /// — the landing page hides its shelf rather than promising a mix it cannot
  /// build.
  MusicDailyMixProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicDailyMixProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicDailyMixHash();

  @$internal
  @override
  $FutureProviderElement<List<audio.MusicTrack>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<audio.MusicTrack>> create(Ref ref) {
    return musicDailyMix(ref);
  }
}

String _$musicDailyMixHash() => r'a6c3de774fa93a98634f13c9e10af42802bb6bdf';

/// The 私人电台's opening hand: a deep, shuffled draw of the listener's
/// library — recent plays, favourites — widened the same way the mix is.
///
/// The radio's endlessness comes from the queue's own auto-continue (the
/// playback controller refills a spent queue from the same relations seam
/// when the viewer turns it on); this provider only deals the first hand,
/// so it stays a plain future the landing page's one tap awaits.

@ProviderFor(musicRadioQueue)
final musicRadioQueueProvider = MusicRadioQueueProvider._();

/// The 私人电台's opening hand: a deep, shuffled draw of the listener's
/// library — recent plays, favourites — widened the same way the mix is.
///
/// The radio's endlessness comes from the queue's own auto-continue (the
/// playback controller refills a spent queue from the same relations seam
/// when the viewer turns it on); this provider only deals the first hand,
/// so it stays a plain future the landing page's one tap awaits.

final class MusicRadioQueueProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<audio.MusicTrack>>,
          List<audio.MusicTrack>,
          FutureOr<List<audio.MusicTrack>>
        >
    with
        $FutureModifier<List<audio.MusicTrack>>,
        $FutureProvider<List<audio.MusicTrack>> {
  /// The 私人电台's opening hand: a deep, shuffled draw of the listener's
  /// library — recent plays, favourites — widened the same way the mix is.
  ///
  /// The radio's endlessness comes from the queue's own auto-continue (the
  /// playback controller refills a spent queue from the same relations seam
  /// when the viewer turns it on); this provider only deals the first hand,
  /// so it stays a plain future the landing page's one tap awaits.
  MusicRadioQueueProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicRadioQueueProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicRadioQueueHash();

  @$internal
  @override
  $FutureProviderElement<List<audio.MusicTrack>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<audio.MusicTrack>> create(Ref ref) {
    return musicRadioQueue(ref);
  }
}

String _$musicRadioQueueHash() => r'205164849a94add459f711edc84d345d06a22c27';

/// The artists the landing page suggests: the singers the listener has been
/// playing, walked through the active platform's related-artists endpoint.
///
/// A platform without that endpoint answers nothing — the shelf stays off
/// the page instead of showing a rail the source can never fill.

@ProviderFor(musicDiscoverArtists)
final musicDiscoverArtistsProvider = MusicDiscoverArtistsProvider._();

/// The artists the landing page suggests: the singers the listener has been
/// playing, walked through the active platform's related-artists endpoint.
///
/// A platform without that endpoint answers nothing — the shelf stays off
/// the page instead of showing a rail the source can never fill.

final class MusicDiscoverArtistsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<MusicRelatedArtist>>,
          List<MusicRelatedArtist>,
          FutureOr<List<MusicRelatedArtist>>
        >
    with
        $FutureModifier<List<MusicRelatedArtist>>,
        $FutureProvider<List<MusicRelatedArtist>> {
  /// The artists the landing page suggests: the singers the listener has been
  /// playing, walked through the active platform's related-artists endpoint.
  ///
  /// A platform without that endpoint answers nothing — the shelf stays off
  /// the page instead of showing a rail the source can never fill.
  MusicDiscoverArtistsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicDiscoverArtistsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicDiscoverArtistsHash();

  @$internal
  @override
  $FutureProviderElement<List<MusicRelatedArtist>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<MusicRelatedArtist>> create(Ref ref) {
    return musicDiscoverArtists(ref);
  }
}

String _$musicDiscoverArtistsHash() =>
    r'0cbca6ab84c86fadab8fe4f18a9323a358c1d725';
