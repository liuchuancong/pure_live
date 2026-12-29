import 'package:flutter/foundation.dart' show immutable;

import 'package:pure_live/modules/hongguo/library/hongguo_library.dart';
import 'package:pure_live/modules/hongguo/models/hongguo_models.dart';
import 'package:pure_live/modules/hongguo/official/hongguo_account.dart' show HongguoCloudProgress;

/// One resolved place to open a series at: an episode plus the seconds to
/// start inside it. Shared by the detail page's primary verb, card menus and
/// history rows, the feed card and the player page's initial load.
@immutable
final class HongguoResumeTarget {
  /// Creates a target at [episode] starting [positionSeconds] seconds in.
  const HongguoResumeTarget({required this.episode, required this.positionSeconds, required this.matchedByVid});

  /// The episode to open.
  final HongguoEpisode episode;

  /// Seconds inside that episode to seek to; 0 starts at its head.
  final double positionSeconds;

  /// Whether [episode] was matched by exact `vid` (false when an index
  /// fallback matched an episode whose vid differed).
  final bool matchedByVid;
}

/// One checkpoint normalized to a 1-based episode number and epoch ms stamp.
@immutable
final class HongguoCheckpoint {
  /// Creates a checkpoint.
  const HongguoCheckpoint({
    required this.vid,
    required this.oneBasedIndex,
    required this.positionMs,
    required this.durationMs,
    required this.updatedAt,
    required this.fromCloud,
  });

  /// The episode's vid (may be empty only when no source named one).
  final String vid;

  /// The 1-based episode number.
  final int oneBasedIndex;

  /// Position in milliseconds.
  final int positionMs;

  /// Episode duration in milliseconds (0 unknown).
  final int durationMs;

  /// Epoch milliseconds the checkpoint was written.
  final int updatedAt;

  /// Whether this row came from the cloud history.
  final bool fromCloud;
}

/// Normalizes a local shelf progress row into a resumable checkpoint.
///
/// `completed` means the WHOLE series finished. Legacy rows from before the
/// fix wrote `completed: true` on any single episode's end; a row marked
/// completed before the series' last episode heals to the next episode at 0s.
HongguoCheckpoint? hongguoLocalCheckpoint(HongguoWatchProgress? row) {
  if (row == null) return null;
  if (row.completed) {
    if (row.episodeCount > row.episodeIndex && row.episodeIndex >= 1) {
      return HongguoCheckpoint(
        vid: '',
        oneBasedIndex: row.episodeIndex + 1,
        positionMs: 0,
        durationMs: 0,
        updatedAt: row.updatedAt,
        fromCloud: false,
      );
    }
    return null;
  }
  if (row.episodeVid.isEmpty && row.episodeIndex <= 0) return null;
  return HongguoCheckpoint(
    vid: row.episodeVid,
    oneBasedIndex: row.episodeIndex,
    positionMs: row.positionMs < 0 ? 0 : row.positionMs,
    durationMs: row.durationMs,
    updatedAt: row.updatedAt,
    fromCloud: false,
  );
}

/// Normalizes a cloud history entry (`episodeIndex` 0-based on the wire model).
HongguoCheckpoint? hongguoCloudCheckpoint(HongguoCloudProgress? row) {
  if (row == null) return null;
  if (row.episodeVid.isEmpty && row.episodeIndex < 0) return null;
  return HongguoCheckpoint(
    vid: row.episodeVid,
    oneBasedIndex: row.episodeIndex >= 0 ? row.episodeIndex + 1 : 1,
    positionMs: row.positionMs < 0 ? 0 : row.positionMs,
    durationMs: row.durationMs,
    updatedAt: row.updatedAt,
    fromCloud: true,
  );
}

/// The newer unfinished checkpoint between this device's row and the cloud's,
/// ordered by `updatedAt` (a tie prefers the local row the viewer just saw).
HongguoCheckpoint? hongguoBestCheckpoint({HongguoWatchProgress? local, HongguoCloudProgress? cloud}) {
  final localCp = hongguoLocalCheckpoint(local);
  final cloudCp = hongguoCloudCheckpoint(cloud);
  if (localCp == null) return cloudCp;
  if (cloudCp == null) return localCp;
  return cloudCp.updatedAt > localCp.updatedAt ? cloudCp : localCp;
}

/// Finds a cloud history row for [seriesId], if the loaded shelf holds one.
HongguoCloudProgress? hongguoCloudProgressOf(Iterable<HongguoCloudProgress> items, String seriesId) {
  for (final item in items) {
    if (item.series.seriesId == seriesId) return item;
  }
  return null;
}

HongguoEpisode? _byVid(List<HongguoEpisode> episodes, String vid) {
  if (vid.isEmpty) return null;
  for (final episode in episodes) {
    if (episode.vid == vid) return episode;
  }
  return null;
}

HongguoEpisode? _byOneBasedIndex(List<HongguoEpisode> episodes, int index) {
  if (index <= 0) return null;
  for (final episode in episodes) {
    if (episode.index == index) return episode;
  }
  if (index <= episodes.length) return episodes[index - 1];
  return null;
}

/// The one resume resolver behind the detail page, card resume and player.
///
/// Order of authority:
/// 1. Explicit route/caller `episodeVid` (exact `vid` match first), then
///    explicit `episodeIndex` (1-based episode number, list position fallback).
/// 2. Otherwise the newer unfinished checkpoint of [local] and [cloud]
///    (`updatedAt`), matched by `vid` first then by 1-based `index`.
///
/// Seconds are restored ONLY onto the episode they belong to:
/// - matched by exact `vid`: the checkpoint's `positionMs` (or explicit
///   `resumeSeconds` when given) rides along;
/// - matched by `index` fallback while a non-empty `vid` failed to match: the
///   episode is a different one, so seconds reset to 0 (never cross episode
///   seconds onto another vid). A checkpoint with no vid at all restores its
///   `positionMs` onto its matched index.
///
/// With `episodes` null/empty (a card that has not fetched detail yet), returns
/// the checkpoint's own vid/index/seconds so the player can resolve them once
/// its episode list lands. Returns null when there is nothing to resume to.
HongguoResumeTarget? resolveHongguoResume({
  List<HongguoEpisode>? episodes,
  HongguoWatchProgress? local,
  HongguoCloudProgress? cloud,
  String? episodeVid,
  int? episodeIndex,
  double? resumeSeconds,
}) {
  final explicitVid = episodeVid != null && episodeVid.trim().isNotEmpty ? episodeVid.trim() : null;
  final explicitIndex = episodeIndex != null && episodeIndex > 0 ? episodeIndex : null;
  final checkpoint = hongguoBestCheckpoint(local: local, cloud: cloud);

  final list = episodes ?? const <HongguoEpisode>[];
  if (explicitVid != null || explicitIndex != null) {
    if (list.isEmpty && episodes != null) {
      // Detail answered with no episodes: nothing playable to resolve to.
      return null;
    }
    if (list.isEmpty) {
      final fallbackIndex = explicitIndex ?? 1;
      return HongguoResumeTarget(
        episode: HongguoEpisode(index: fallbackIndex, vid: explicitVid ?? ''),
        positionSeconds: _cleanSeconds(resumeSeconds),
        matchedByVid: explicitVid != null,
      );
    }
    if (explicitVid != null) {
      final byVid = _byVid(list, explicitVid);
      if (byVid != null) {
        final byExplicitIndex = explicitIndex == null ? null : _byOneBasedIndex(list, explicitIndex);
        final indexConsistent = explicitIndex == null || identical(byVid, byExplicitIndex);
        final seconds = resumeSeconds != null && indexConsistent ? resumeSeconds : 0.0;
        return HongguoResumeTarget(episode: byVid, positionSeconds: _cleanSeconds(seconds), matchedByVid: true);
      }
      // Explicit vid was not in the episode list: index fallback must not
      // carry this vid's seconds onto a different episode.
      final byIndex = explicitIndex != null ? _byOneBasedIndex(list, explicitIndex) : null;
      if (byIndex != null) {
        return HongguoResumeTarget(episode: byIndex, positionSeconds: 0, matchedByVid: false);
      }
      // Unknown vid and no matching index: fall through to the checkpoint so
      // a deep link with a stale vid still opens where the viewer stood.
    } else if (explicitIndex != null) {
      final byIndex = _byOneBasedIndex(list, explicitIndex);
      if (byIndex != null) {
        return HongguoResumeTarget(
          episode: byIndex,
          positionSeconds: _cleanSeconds(resumeSeconds ?? 0),
          matchedByVid: false,
        );
      }
      return null;
    }
  }

  if (checkpoint == null) return null;
  final overrideSec = resumeSeconds != null ? _cleanSeconds(resumeSeconds) : null;
  if (list.isEmpty) {
    return HongguoResumeTarget(
      episode: HongguoEpisode(index: checkpoint.oneBasedIndex > 0 ? checkpoint.oneBasedIndex : 1, vid: checkpoint.vid),
      positionSeconds: overrideSec ?? _cleanSeconds(checkpoint.positionMs / 1000),
      matchedByVid: checkpoint.vid.isNotEmpty,
    );
  }

  final byVid = _byVid(list, checkpoint.vid);
  if (byVid != null) {
    return HongguoResumeTarget(
      episode: byVid,
      positionSeconds: overrideSec ?? _cleanSeconds(checkpoint.positionMs / 1000),
      matchedByVid: true,
    );
  }
  final byIndex = _byOneBasedIndex(list, checkpoint.oneBasedIndex);
  if (byIndex != null) {
    final sameEpisode = checkpoint.vid.isEmpty || byIndex.vid == checkpoint.vid;
    return HongguoResumeTarget(
      episode: byIndex,
      positionSeconds: sameEpisode ? (overrideSec ?? _cleanSeconds(checkpoint.positionMs / 1000)) : 0,
      matchedByVid: false,
    );
  }
  return null;
}

double _cleanSeconds(double? value) {
  if (value == null || !value.isFinite || value <= 0) return 0;
  return value;
}
