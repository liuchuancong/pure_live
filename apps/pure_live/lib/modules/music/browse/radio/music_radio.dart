import 'dart:math' show Random;

import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/modules/music/browse/browse/music_browse.dart'
    show MusicRelatedArtist, musicArtistRelationsIn, musicMainArtist, musicTrackRelationsIn;
import 'package:pure_live/modules/music/library/library/music_library.dart'
    show musicFavouritesProvider, musicRecentProvider, musicTrackKey;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'music_radio.g.dart';

/// How many songs the daily mix carries — one generous sitting, like the
/// reference's 每日推荐 thirty.
const int kMusicDailyMixLimit = 30;

/// How many songs the private radio seeds with before it starts.
const int kMusicRadioSeedLimit = 60;

/// The artist suggestions the landing page keeps.
const int kMusicDiscoverArtistLimit = 12;

/// How many seeds a mix may spend on the platform's own relations endpoint —
/// the page must land in one breath, not walk four network rounds first.
const int _kSimilarSeedLimit = 3;

/// How long one relations call may take before the mix carries on without it.
const Duration _kSimilarTimeout = Duration(seconds: 8);

/// The day count this build sits in — the mix's own shuffle seed, so the
/// same day always deals the same hand and a new day deals a fresh one.
int _daySeed(DateTime now) => now.toUtc().difference(DateTime.utc(2024)).inDays;

/// Draws [pool] down to [count] in a stable shuffle of [seed].
List<T> _dealt<T>(List<T> pool, int count, int seed) {
  final dealt = List<T>.of(pool)..shuffle(Random(seed));
  return dealt.take(count).toList();
}

/// The songs the seeds' platform holds close to them, or nothing when the
/// platform is slow or names none — a mix never waits on one stubborn call,
/// and every seed's call runs at once. A seed from another platform stays
/// unanswered: the relations endpoint speaks its own source's ids.
Future<List<audio.MusicTrack>> _similarOfAll(audio.MusicSource source, List<audio.MusicTrack> seeds) async {
  final reachable = [
    for (final track in seeds)
      if (track.sourceId == source.id) track,
  ];
  final relations = musicTrackRelationsIn([source], source.id);
  if (relations == null || reachable.isEmpty) return const [];
  final answers = await Future.wait([
    for (final track in reachable)
      relations.similarTracks(track).timeout(_kSimilarTimeout).catchError((Object _) => const <audio.MusicTrack>[]),
  ]);
  return [for (final answer in answers) ...answer];
}

/// The 每日推荐 mix: the listener's own taste — favourites and recent plays —
/// widened by the platform's similar-song relations, dealt fresh every day
/// from a day-stamped seed.
///
/// The relations walk is best effort: each seed gets one bounded call, and
/// whatever answers joins the hand while the rest of the mix is already the
/// listener's own songs. A listener with no library yet answers an empty list
/// — the landing page hides its shelf rather than promising a mix it cannot
/// build.
@riverpod
Future<List<audio.MusicTrack>> musicDailyMix(Ref ref) async {
  final favourites = ref.watch(musicFavouritesProvider);
  final recent = ref.watch(musicRecentProvider);
  final source = ref.watch(musicSourceProvider);

  // The listener's own taste first: recent plays lead (they are what the
  // ear is on this week), favourites deepen the hand.
  final seeds = [
    for (final track in {
      for (final track in [...recent.take(12), ...favourites.take(12)]) musicTrackKey(track): track,
    }.values)
      track,
  ];
  if (seeds.isEmpty) return const [];

  final mix = <audio.MusicTrack>[];
  final taken = <String>{};
  void add(Iterable<audio.MusicTrack> tracks) {
    for (final track in tracks) {
      if (taken.add(musicTrackKey(track))) mix.add(track);
    }
  }

  // The platform's widenings go in first — they are the new faces the day
  // exists to introduce — then the listener's own songs fill the rest.
  add(await _similarOfAll(source, _dealt(seeds, _kSimilarSeedLimit, _daySeed(DateTime.now()))));
  add(seeds);
  if (mix.length < 6) return const [];
  return _dealt(mix, kMusicDailyMixLimit, _daySeed(DateTime.now()));
}

/// The 私人电台's opening hand: a deep, shuffled draw of the listener's
/// library — recent plays, favourites — widened the same way the mix is.
///
/// The radio's endlessness comes from the queue's own auto-continue (the
/// playback controller refills a spent queue from the same relations seam
/// when the viewer turns it on); this provider only deals the first hand,
/// so it stays a plain future the landing page's one tap awaits.
@riverpod
Future<List<audio.MusicTrack>> musicRadioQueue(Ref ref) async {
  final favourites = ref.watch(musicFavouritesProvider);
  final recent = ref.watch(musicRecentProvider);
  final source = ref.watch(musicSourceProvider);

  final seeds = [
    for (final track in {
      for (final track in [...recent.take(30), ...favourites.take(30)]) musicTrackKey(track): track,
    }.values)
      track,
  ];
  if (seeds.length < 8) return const [];

  final hand = <audio.MusicTrack>[];
  final taken = <String>{};
  void add(Iterable<audio.MusicTrack> tracks) {
    for (final track in tracks) {
      if (taken.add(musicTrackKey(track))) hand.add(track);
    }
  }

  final seed = Random(_daySeed(DateTime.now()) ^ seeds.length).nextInt(1 << 31);
  add(await _similarOfAll(source, _dealt(seeds, _kSimilarSeedLimit, seed)));
  add(seeds);
  return _dealt(hand, kMusicRadioSeedLimit, seed);
}

/// The artists the landing page suggests: the singers the listener has been
/// playing, walked through the active platform's related-artists endpoint.
///
/// A platform without that endpoint answers nothing — the shelf stays off
/// the page instead of showing a rail the source can never fill.
@riverpod
Future<List<MusicRelatedArtist>> musicDiscoverArtists(Ref ref) async {
  final recent = ref.watch(musicRecentProvider);
  final favourites = ref.watch(musicFavouritesProvider);
  final source = ref.watch(musicSourceProvider);
  final relations = musicArtistRelationsIn([source], source.id);
  if (relations == null) return const [];

  // The listener's most recent voices lead: a distinct main artist per
  // source, the way the artist pages themselves name their subject.
  final names = <String>[];
  for (final track in [...recent, ...favourites]) {
    if (track.sourceId != source.id) continue;
    final artist = musicMainArtist(track.artist);
    if (artist.isEmpty) continue;
    if (!names.contains(artist)) names.add(artist);
    if (names.length >= 4) break;
  }
  if (names.isEmpty) return const [];

  final suggestions = <MusicRelatedArtist>[];
  final seen = <String>{};
  // Every artist's walk runs at once — the rail must land in one breath,
  // and one voice's relations failing narrows it without breaking it.
  final answers = await Future.wait([
    for (final name in names)
      relations.relatedArtists(name).timeout(_kSimilarTimeout).catchError((Object _) => const <MusicRelatedArtist>[]),
  ]);
  for (final found in answers) {
    for (final artist in found) {
      if (seen.add(artist.name)) suggestions.add(artist);
      if (suggestions.length >= kMusicDiscoverArtistLimit) break;
    }
    if (suggestions.length >= kMusicDiscoverArtistLimit) break;
  }
  return suggestions;
}
