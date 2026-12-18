import 'package:media_core_audio/media_core_audio.dart' as audio;

import 'package:pure_live/modules/music/sources/browse/music_browse_source.dart' show musicMainArtist;

/// The library's duplicate review: the same song twice in the viewer's own
/// shelves — the favourites, a playlist.
///
/// The grouping is deliberately plain: what two rows call the same song is a
/// question about words, not audio. Title and lead artist, case-folded and
/// whitespace-collapsed, decide the group; every judgement beyond that — a
/// remix against the original, a cover against the source — belongs to the
/// viewer reading the group, not to a duration heuristic guessing for them.
/// Nothing here removes anything: the scan answers, the panel asks, the
/// viewer chooses which rows to drop.

/// One row as the review reads it: the song, and the shelf that holds it —
/// the shelf is what a removal acts on.
typedef MusicDuplicateOccurrence = ({String container, audio.MusicTrack track});

/// The identity two rows share when they read as one song twice.
///
/// A blank title names nothing, so it lands in no group — a row the platform
/// never titled cannot be called a duplicate of anything.
String musicDedupeIdentityOf(audio.MusicTrack track) {
  String normalized(String raw) => raw.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
  final title = normalized(track.title);
  final artist = normalized(musicMainArtist(track.artist));
  if (title.isEmpty) return '';
  return artist.isEmpty ? title : '$artist · $title';
}

/// One group of rows that read as the same song: the shared identity, and
/// every occurrence of it, first-seen first.
typedef MusicDuplicateGroup = ({String identity, List<MusicDuplicateOccurrence> occurrences});

/// Groups [occurrences] by the identity two rows share, keeping only the
/// groups that actually hold a duplicate (two or more rows).
///
/// The list arrives heaviest-first — the group with the most rows leads — so
/// the review opens on the worst offender instead of an alphabetical accident.
List<MusicDuplicateGroup> musicDuplicateGroupsOf(Iterable<MusicDuplicateOccurrence> occurrences) {
  final byIdentity = <String, List<MusicDuplicateOccurrence>>{};
  for (final occurrence in occurrences) {
    final identity = musicDedupeIdentityOf(occurrence.track);
    if (identity.isEmpty) continue;
    byIdentity.putIfAbsent(identity, () => []).add(occurrence);
  }
  final groups = <MusicDuplicateGroup>[
    for (final entry in byIdentity.entries)
      if (entry.value.length > 1) (identity: entry.key, occurrences: entry.value.toList(growable: false)),
  ]..sort((a, b) => b.occurrences.length.compareTo(a.occurrences.length));
  return groups;
}
