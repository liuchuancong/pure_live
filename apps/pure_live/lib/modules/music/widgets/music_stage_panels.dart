import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/app.dart' show RouteNames;
import 'package:pure_live/app/navigation/shell_navigation.dart' show pushFromOverlay;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/library/library/music_library.dart'
    show musicFavouritesProvider, musicRecentProvider, musicTrackKey;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_queue_panel.dart' show MusicQueuePanel;
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/shared.dart' show PlOnAirEqualizer;
import 'package:pure_live/shared/widgets/app_dialog.dart';

export 'music_comments_panel.dart' show MusicCommentsPanelBody, showMusicCommentsPanel;

/// Which panel to raise — each is its own surface under its own title.
enum MusicPanelTab {
  queue,
  comments,
  recent;

  String label(Translations t) => switch (this) {
    MusicPanelTab.queue => t.music.queueTitle,
    MusicPanelTab.comments => t.music.comments,
    MusicPanelTab.recent => t.music.mineRecent,
  };
}

final class MusicQueuePanelBody extends ConsumerWidget {
  const MusicQueuePanelBody({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => const MusicQueuePanel();
}

/// Recent list panel body (kept for callers of `MusicPanelTab.recent`).
final class MusicRecentPanelBody extends ConsumerWidget {
  const MusicRecentPanelBody({super.key});

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.music.clearRecentConfirmTitle,
      description: t.music.clearRecentConfirmBody,
      confirmLabel: t.music.clearRecent,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await ref.read(musicRecentProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final recent = ref.watch(musicRecentProvider);
    final player = ref.read(musicPlayerProvider.notifier);
    final favourites = ref.watch(musicFavouritesProvider);
    final favController = ref.read(musicFavouritesProvider.notifier);
    final playingKey = ref.watch(musicPlayerProvider.select((s) => s.track == null ? null : musicTrackKey(s.track!)));
    if (recent.isEmpty) {
      return Center(child: DsEmptyState(icon: const DsIcon(DsIcons.clock), title: Text(t.music.recentEmpty)));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${t.music.mineRecent} · ${t.music.songsCount(count: recent.length)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textSubtle),
              ),
            ),
            DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticLabel: t.music.clearRecent,
              onPressed: () => unawaited(_confirmClear(context, ref)),
              icon: const DsIcon(DsIcons.trash2, size: 16),
            ),
          ],
        ),
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.zero,
            itemCount: recent.length,
            itemBuilder: (context, index) {
              final song = recent[index];
              return MusicSongRow(
                track: song,
                number: index + 1,
                playing: musicTrackKey(song) == playingKey,
                favourite: favourites.contains(song),
                onPlay: () => unawaited(player.playAll(recent, index: index)),
                onFavourite: () => unawaited(favController.toggle(song)),
                onPlayNext: () => unawaited(player.playNext(song)),
                onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, song)),
                onDownload: song.isLocal ? null : () => unawaited(downloadTrackWithToast(context, ref, song)),
                allowDownload: !song.isLocal,
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Slim on-air highlight strip; tapping opens the player (closing any host
/// panel first via `pushFromOverlay`, and never pushing a duplicate player).
final class MusicOnAirStrip extends ConsumerWidget {
  const MusicOnAirStrip({required this.track, super.key});

  final audio.MusicTrack track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final sounding = ref.watch(musicPlayerProvider.select((state) => state.playing));
    final percent = ref.watch(
      musicPlayerProvider.select(
        (state) => state.duration > Duration.zero ? (state.position.inMilliseconds * 100 ~/ state.duration.inMilliseconds) : 0,
      ),
    );
    return DsPressable(
      semanticLabel: t.music.openPlayer,
      onPressed: () {
        final path = GoRouter.maybeOf(context)?.routerDelegate.currentConfiguration.uri.path;
        if (path != RouteNames.musicPlayer) pushFromOverlay(context, RouteNames.musicPlayer);
      },
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Stack(
          children: [
            Container(
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s6),
              decoration: DsBoxDecoration(
                color: lit ? colors.hover : colors.accentTint,
                borderRadius: BorderRadius.circular(theme.radii.card),
              ),
              child: Row(
                spacing: DsSpace.s12,
                children: [
                  MusicArtwork(track: track, size: DsSize.md, reserveSpace: true),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 2,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.body.copyWith(fontWeight: FontWeight.w600, color: colors.accentText),
                        ),
                        Text(
                          musicTrackCredits(track) ?? t.music.nowPlaying,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption.copyWith(color: colors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  PlOnAirEqualizer(paused: !sounding),
                ],
              ),
            ),
            PositionedDirectional(
              start: DsSpace.s8,
              end: DsSpace.s8,
              bottom: 0,
              child: SizedBox(
                height: 2,
                child: FractionallySizedBox(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: (percent / 100).clamp(0.0, 1.0),
                  child: ColoredBox(color: colors.accent),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
