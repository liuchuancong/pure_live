import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/playback/settings/music_playback_settings.dart'
    show musicPlaybackSettingsProvider, musicSourceDisplayName;
import 'package:pure_live/modules/music/sources/browse/music_browse_source.dart' show MusicAlbum;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/network/failure_text.dart' show networkFailureText;
import 'package:pure_live/shared/shared.dart' show CoverFallback, SkeletonRows, cachedImage;

/// The platform a browse page reads its data from, in the viewer's own
/// wording — the alias choice applies here as it does in the lists.
String musicBrowseSourceLabel(WidgetRef ref, Translations t, String sourceId) {
  final source = ref.watch(musicSourceListProvider).where((entry) => entry.id == sourceId).firstOrNull;
  if (source == null) return sourceId;
  return musicSourceDisplayName(t, ref.watch(musicPlaybackSettingsProvider).sourceNameType, source.id, source.name);
}

/// The header both browse pages share: the way back and the page's name.
final class MusicBrowseHeader extends StatelessWidget {
  /// The header over [title].
  const MusicBrowseHeader({required this.title, super.key});

  /// The page's name, the kind of thing being browsed.
  final String title;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(DsSpace.s8, DsSpace.s8, DsSpace.s20, DsSpace.s8),
      child: Row(
        spacing: DsSpace.s4,
        children: [
          DsTooltip(
            excludeFromSemantics: true,
            message: t.common.back,
            child: DsButton.icon(
              variant: DsButtonVariant.ghost,
              semanticLabel: t.common.back,
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const DsIcon(DsIcons.chevronLeft),
            ),
          ),
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.title.copyWith(color: colors.text),
            ),
          ),
        ],
      ),
    );
  }
}

/// One verb of a page's head: the word that names it on a window with room to
/// read it, its mark alone on a compact one — the width the app's own
/// breakpoints give to icons — and no button at all while it has nothing to
/// act on. A greyed-out verb is a dead switch; a head says what it can do by
/// drawing what it can do.
final class MusicToolAction extends StatelessWidget {
  /// The verb [label] with its [icon], drawn while [available] holds and
  /// enabled while [onPressed] is set — null there is a page still in flight,
  /// which keeps its place in the row.
  const MusicToolAction({required this.label, required this.icon, required this.available, this.onPressed, super.key});

  /// What the verb is called, and the mark it stands for.
  final String label;
  final DsIconData icon;

  /// Whether this page holds anything for the verb to act on.
  final bool available;

  /// The action itself.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    if (!available) return const SizedBox.shrink();
    final largeText = AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;
    if (PageLayoutScope.isCompact(context) || largeText) {
      // The compact glyph drops the label the wide state shows, so the hover
      // tooltip carries the same words.
      return DsTooltip(
        excludeFromSemantics: true,
        message: label,
        child: DsButton.icon(
          variant: DsButtonVariant.secondary,
          size: DsSize.sm,
          semanticLabel: label,
          onPressed: onPressed,
          icon: DsIcon(icon, size: 16),
        ),
      );
    }
    return DsButton(
      variant: DsButtonVariant.secondary,
      size: DsSize.sm,
      leading: DsIcon(icon, size: 16),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}

/// The page a platform cannot serve: named as such, rather than drawn as an
/// empty album or artist that reads like the platform's own answer.
final class MusicBrowseUnsupported extends StatelessWidget {
  /// The unsupported state with [title] and the platform's [sourceName].
  const MusicBrowseUnsupported({required this.icon, required this.title, required this.sourceName, super.key});

  final DsIconData icon;
  final String title;
  final String sourceName;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Center(
      child: DsEmptyState(
        icon: DsIcon(icon),
        title: Text(title),
        description: Text(t.music.browseUnsupportedHint(source: sourceName)),
      ),
    );
  }
}

/// A browse page's failed read: the platform's words and a retry.
final class MusicBrowseFailure extends StatelessWidget {
  /// The failure state under [title], retried by [onRetry].
  const MusicBrowseFailure({required this.title, required this.error, required this.onRetry, super.key});

  final String title;
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Center(
      child: DsEmptyState(
        icon: const DsIcon(DsIcons.cloudOff),
        title: Text(title),
        // The failure reads in a viewer's words; the raw line stays in the
        // log a bug report carries.
        description: Text(networkFailureText(error)),
        actions: [DsButton(onPressed: onRetry, child: Text(t.common.retry))],
      ),
    );
  }
}

/// A browse page's loading state, the size every list in the module uses:
/// the rows of face and words the list settles into.
final class MusicBrowseLoading extends StatelessWidget {
  /// The loading rows.
  const MusicBrowseLoading({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: DsSpace.s16, vertical: DsSpace.s16),
    // The rows settle into song rows, whose leading art is a square sleeve.
    child: SkeletonRows(leading: kMusicSongArtSide, squareLeading: true),
  );
}

/// A section's words over a browse page's list.
final class MusicBrowseSection extends StatelessWidget {
  /// The section heading [title], with [trailing] beside it when the section
  /// carries its own verb — the artist page's expand lives there.
  const MusicBrowseSection({required this.title, this.trailing, super.key});

  final String title;

  /// The one verb the section carries, on its right.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    // The section head keeps the page's gutter, the live module's measure.
    final inset = PageLayoutScope.insetOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s20, inset, DsSpace.s8),
      child: Row(
        children: [
          Expanded(child: Text(title, style: theme.typography.heading.copyWith(color: colors.text))),
          ?trailing,
        ],
      ),
    );
  }
}

/// One song of a browse page, wired the way the charts' rows are: the row
/// plays its list from its own place, and its menu keeps the usual verbs.
final class MusicBrowseRow extends ConsumerWidget {
  /// The [index]th song of [tracks]; downloads are filed under [listName].
  const MusicBrowseRow({required this.tracks, required this.index, required this.listName, super.key});

  final List<audio.MusicTrack> tracks;
  final int index;

  /// The album or artist the row's downloads belong to.
  final String listName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final song = tracks[index];
    final playingKey = ref.watch(
      musicPlayerProvider.select((state) => (state.track == null ? null : musicTrackKey(state.track!))),
    );
    final player = ref.read(musicPlayerProvider.notifier);
    final favourites = ref.watch(musicFavouritesProvider);
    final favouriteController = ref.read(musicFavouritesProvider.notifier);
    return MusicSongRow(
      track: song,
      number: index + 1,
      playing: playingKey == musicTrackKey(song),
      favourite: favourites.contains(song),
      onPlay: () => unawaited(player.playAll(tracks, index: index)),
      onFavourite: () => unawaited(favouriteController.toggle(song)),
      onPlayNext: () => unawaited(player.playNext(song)),
      onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, song)),
      onDownload: () => unawaited(downloadTrackWithToast(context, ref, song, listName: listName)),
      onToggleSource: () => unawaited(showToggleSourceDialog(context, ref, song)),
    );
  }
}

/// One artist as a round card: the avatar the history named them by, their
/// name and the platform that serves their page.
final class MusicArtistCard extends StatelessWidget {
  /// The card for [name], served by the platform called [sourceLabel].
  const MusicArtistCard({
    required this.name,
    required this.sourceLabel,
    required this.onPressed,
    this.avatarUri,
    super.key,
  });

  /// The width a card keeps inside a home rail.
  static const double width = 128;

  /// The artist the history credited.
  final String name;

  /// The platform that serves [name]'s page, in the viewer's own wording.
  final String sourceLabel;

  /// The singer picture the history row carried, when it has one — without
  /// it the card keeps the initial's own stand-in.
  final String? avatarUri;

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    return SizedBox(
      width: width,
      child: DsCard(
        onPressed: onPressed,
        style: const DsCardStyle(padding: EdgeInsets.zero),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(DsSpace.s8, DsSpace.s12, DsSpace.s8, DsSpace.s12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s8,
            children: [
              ClipOval(
                child: DsImage(
                  image: avatarUri == null || avatarUri!.isEmpty
                      ? null
                      : cachedImage(avatarUri!, policy: ImageCachePolicies.avatar),
                  width: 96,
                  height: 96,
                  semanticLabel: name,
                  fallback: CoverFallback(title: name, padding: const EdgeInsets.all(DsSpace.s12)),
                ),
              ),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.typography.bodyStrong.copyWith(color: colors.text),
              ),
              Text(
                sourceLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.typography.caption.copyWith(color: colors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One album as a card: its cover, its name and what the platform said about
/// it, the playlist card's grammar at a fixed width so a rail lines up.
final class MusicAlbumCard extends StatelessWidget {
  /// The card for [album], opened by [onPressed].
  const MusicAlbumCard({required this.album, required this.onPressed, super.key});

  /// The width a card keeps inside an artist's album rail.
  static const double width = 152;

  final MusicAlbum album;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    final year = album.year;
    final facts = [if (year != null) '$year', if (album.trackCount > 0) t.music.songsCount(count: album.trackCount)];
    return SizedBox(
      width: width,
      child: DsCard(
        onPressed: onPressed,
        style: const DsCardStyle(padding: EdgeInsets.zero),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(theme.radii.card),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              DsImage(
                image: album.coverUri == null
                    ? null
                    : cachedImage(album.coverUri.toString(), policy: ImageCachePolicies.albumCover),
                aspectRatio: 1,
                semanticLabel: album.name,
                fallback: CoverFallback(title: album.name),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, DsSpace.s8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s3,
                  children: [
                    Text(
                      album.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.bodyStrong.copyWith(color: colors.text),
                    ),
                    if (facts.isNotEmpty)
                      Text(
                        facts.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(color: colors.textMuted),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
