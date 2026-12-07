import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart' show GoRouterHelper;
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;

import 'package:pure_live/app/app.dart' show RouteNames;
import 'package:pure_live/app/providers/boot/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/bilimusic/controller/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/controller/bilimusic_models.dart' show BiliMusicLibrary;
import 'package:pure_live/modules/bilimusic/controller/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_actions.dart' show biliDownloadSongsWithToast;
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart';
import 'package:pure_live/shared/shared.dart' show DetailHeroBackdrop, HeroPlayDisc, cachedImage;
import 'package:pure_live/shared/widgets/app_dialog.dart';
import 'package:pure_live/shared/widgets/page_header.dart';

/// Product-grade BiliMusic playlist page: blurred cover DetailHeroBackdrop,
/// large artwork with HeroPlayDisc, shuffle/edit actions, and a rounded
/// music table underneath.
final class BiliMusicPlaylistPage extends ConsumerWidget {
  const BiliMusicPlaylistPage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final inset = PageLayoutScope.insetOf(context);
    final library = ref.watch(biliMusicLibraryProvider);
    // The song on air and the queue's shape are all this page reads: a
    // transport tick rewrites neither (the state's copyWith keeps the same
    // song reference and list instance), so the record selector keeps the
    // whole table still while a song plays (the module page's own select
    // rule).
    final (:playingKey, :playQueue) = ref.watch(
      biliMusicPlaybackProvider.select((state) => (playingKey: state.song?.key, playQueue: state.queue)),
    );
    final downloads = ref.watch(biliMusicDownloadsProvider);
    final doneKeys = {
      for (final task in downloads)
        if (task.phase == BiliDownloadPhase.done) task.song.key,
    };
    final playlist = library.playlistOf(id);
    if (playlist == null) {
      return Column(
        children: [
          PageHeader(title: t.bilimusic.title),
          Expanded(
            child: Center(
              child: DsEmptyState(
                icon: const DsIcon(DsIcons.listMusic),
                title: Text(t.bilimusic.playlistGone),
                description: Text(t.bilimusic.playlistGoneDesc),
              ),
            ),
          ),
        ],
      );
    }

    final builtIn = playlist.id == BiliMusicLibrary.kFavoritePlaylistId;
    final title = playlist.name.isEmpty ? t.bilimusic.favorite : playlist.name;
    final firstCoverUrl = playlist.songs.where((s) => s.cover.trim().isNotEmpty).firstOrNull?.cover;
    final coverImage = firstCoverUrl == null ? null : cachedImage(firstCoverUrl, policy: ImageCachePolicies.videoCover);
    final totalMs = playlist.songs.fold<int>(0, (sum, s) => sum + s.durationMs);
    final facts = [
      t.bilimusic.songCount(count: playlist.songs.length),
      if (totalMs > 0) biliFormatClock(totalMs),
    ].join(' · ');

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 560;
        final coverSize = constraints.maxWidth >= 720
            ? 144.0
            : compact
            ? 92.0
            : 116.0;
        final headerActions = <Widget>[
          if (!builtIn && compact)
            // Icon-only buttons carry their own hover word: the icon button
            // ships no tooltip of its own (the queue panel's anchor, music
            // bar's same-shaped anchor — both read this way).
            DsTooltip(
              message: t.common.more,
              excludeFromSemantics: true,
              child: DsMenuAnchor(
                semanticLabel: t.common.more,
                align: DsAlign.end,
                items: [
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.pencil),
                    label: Text(t.bilimusic.renamePlaylist),
                    onPressed: () => unawaited(_rename(context, ref, playlist.id, playlist.name)),
                  ),
                  DsMenuItem(
                    leading: const DsIcon(DsIcons.trash2),
                    label: Text(t.bilimusic.deletePlaylist),
                    destructive: true,
                    onPressed: () => unawaited(_delete(context, ref, playlist.id)),
                  ),
                ],
                builder: (context, menu, _) => DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  semanticLabel: t.common.more,
                  onPressed: menu.toggle,
                  icon: const DsIcon(DsIcons.ellipsisVertical),
                ),
              ),
            ),
        ];

        final hero = Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s12),
          child: DetailHeroBackdrop(
            coverImage: coverImage,
            child: Padding(
              padding: EdgeInsets.all(compact ? DsSpace.s16 : DsSpace.s20),
              child: Row(
                spacing: compact ? DsSpace.s12 : DsSpace.s20,
                children: [
                  DecoratedBox(
                    decoration: DsBoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      shadows: [
                        DsShadow(color: colors.overlay, blur: DsSpace.s20, offset: const Offset(0, DsSpace.s6)),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox.square(
                        dimension: coverSize,
                        child: coverImage == null
                            ? DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: AlignmentDirectional.topStart,
                                    end: AlignmentDirectional.bottomEnd,
                                    colors: builtIn
                                        ? [colors.danger.tint, colors.accentTint]
                                        : [colors.accentTint, colors.control],
                                  ),
                                ),
                                child: Center(
                                  child: DsIcon(
                                    builtIn ? DsIcons.heart : DsIcons.listMusic,
                                    size: coverSize * 0.34,
                                    color: builtIn ? colors.danger.text : colors.accentText,
                                  ),
                                ),
                              )
                            : DsImage(
                                image: coverImage,
                                width: coverSize,
                                height: coverSize,
                                semanticLabel: title,
                                fallback: ColoredBox(color: colors.control),
                              ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: DsSpace.s6,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: (compact ? theme.typography.title : theme.typography.heading).copyWith(
                            color: colors.text,
                          ),
                        ),
                        Text(facts, style: theme.typography.caption.copyWith(color: colors.textMuted)),
                        const SizedBox(height: DsSpace.s4),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: DsSpace.s8,
                          runSpacing: DsSpace.s8,
                          children: [
                            HeroPlayDisc(
                              semanticLabel: t.bilimusic.playAll,
                              onPressed: playlist.songs.isEmpty
                                  ? null
                                  : () {
                                      unawaited(ref.read(biliMusicPlaybackProvider.notifier).playAll(playlist.songs));
                                      unawaited(context.push(RouteNames.biliMusicPlayer));
                                    },
                            ),
                            if (playlist.songs.length > 1)
                              DsButton(
                                variant: DsButtonVariant.secondary,
                                size: DsSize.sm,
                                leading: const DsIcon(DsIcons.shuffle, size: 15),
                                onPressed: () {
                                  final shuffled = [...playlist.songs]..shuffle(math.Random());
                                  unawaited(ref.read(biliMusicPlaybackProvider.notifier).playAll(shuffled));
                                  unawaited(context.push(RouteNames.biliMusicPlayer));
                                },
                                child: Text(t.bilimusic.modeShuffle),
                              ),
                            if (playlist.songs.isNotEmpty)
                              DsButton(
                                variant: DsButtonVariant.secondary,
                                size: DsSize.sm,
                                leading: const DsIcon(DsIcons.download, size: 14),
                                onPressed: () => biliDownloadSongsWithToast(context, ref, playlist.songs),
                                child: Text(t.bilimusic.downloadAll),
                              ),
                            if (!builtIn && !compact) ...[
                              DsButton(
                                variant: DsButtonVariant.secondary,
                                size: DsSize.sm,
                                leading: const DsIcon(DsIcons.pencil, size: 14),
                                onPressed: () => unawaited(_rename(context, ref, playlist.id, playlist.name)),
                                child: Text(t.bilimusic.renamePlaylist),
                              ),
                              DsButton(
                                variant: DsButtonVariant.dangerSoft,
                                size: DsSize.sm,
                                leading: const DsIcon(DsIcons.trash2, size: 14),
                                onPressed: () => unawaited(_delete(context, ref, playlist.id)),
                                child: Text(t.bilimusic.deletePlaylist),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(title: title, actions: headerActions),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: hero),
                  if (playlist.songs.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: DsEmptyState(
                          icon: const DsIcon(DsIcons.listMusic),
                          title: Text(t.bilimusic.playlistEmpty),
                          description: Text(t.bilimusic.playlistEmptyDescription),
                        ),
                      ),
                    )
                  else ...[
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: inset),
                      sliver: SliverToBoxAdapter(
                        child: DecoratedBox(
                          decoration: DsBoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.vertical(top: Radius.circular(theme.radii.card)),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(DsSpace.s4, DsSpace.s4, DsSpace.s4, 0),
                            child: BiliSongTableHeader(trailingWidth: compact ? 36 : 176),
                          ),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: inset),
                      sliver: SliverList.builder(
                        itemCount: playlist.songs.length,
                        itemBuilder: (context, index) {
                          final song = playlist.songs[index];
                          return Container(
                            color: colors.surface,
                            padding: const EdgeInsets.symmetric(horizontal: DsSpace.s4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12),
                                  child: DsLine(color: colors.border),
                                ),
                                BiliSongRow(
                                  song: song,
                                  leadingIndex: index + 1,
                                  playing: playingKey == song.key,
                                  offline: doneKeys.contains(song.key),
                                  onPlay: () {
                                    unawaited(
                                      ref
                                          .read(biliMusicPlaybackProvider.notifier)
                                          .play(song, queue: playlist.songs, index: index),
                                    );
                                    unawaited(context.push(RouteNames.biliMusicPlayer));
                                  },
                                  trailing: compact
                                      ? [
                                          DsMenuAnchor(
                                            semanticLabel: t.common.more,
                                            align: DsAlign.end,
                                            items: [
                                              DsMenuItem(
                                                leading: const DsIcon(DsIcons.listStart),
                                                label: Text(t.bilimusic.playNext),
                                                onPressed: () {
                                                  // playNext no-ops on a song
                                                  // the queue already holds;
                                                  // the toast must not claim
                                                  // an insert that never
                                                  // happened (the queue
                                                  // row's playNextFromQueue
                                                  // gate is the same rule).
                                                  if (playQueue.any((entry) => entry.key == song.key)) {
                                                    return;
                                                  }
                                                  unawaited(
                                                    ref.read(biliMusicPlaybackProvider.notifier).playNext([song]),
                                                  );
                                                  showDsToast(context: context, title: t.bilimusic.queuedNext);
                                                },
                                              ),
                                              DsMenuItem(
                                                leading: const DsIcon(DsIcons.download),
                                                label: Text(t.bilimusic.download),
                                                onPressed: () => biliDownloadSongsWithToast(context, ref, [song]),
                                              ),
                                              if (index > 0)
                                                DsMenuItem(
                                                  leading: const DsIcon(DsIcons.chevronUp),
                                                  label: Text(t.bilimusic.moveUp),
                                                  onPressed: () => ref
                                                      .read(biliMusicLibraryProvider.notifier)
                                                      .moveSongUp(playlist.id, index),
                                                ),
                                              if (index < playlist.songs.length - 1)
                                                DsMenuItem(
                                                  leading: const DsIcon(DsIcons.chevronDown),
                                                  label: Text(t.bilimusic.moveDown),
                                                  onPressed: () => ref
                                                      .read(biliMusicLibraryProvider.notifier)
                                                      .moveSongDown(playlist.id, index),
                                                ),
                                              DsMenuItem(
                                                leading: const DsIcon(DsIcons.x),
                                                label: Text(t.bilimusic.removeSong),
                                                destructive: true,
                                                onPressed: () => ref
                                                    .read(biliMusicLibraryProvider.notifier)
                                                    .removeSong(playlist.id, index),
                                              ),
                                            ],
                                            builder: (context, menu, _) => DsTooltip(
                                              message: t.common.more,
                                              excludeFromSemantics: true,
                                              child: DsButton.icon(
                                                variant: DsButtonVariant.ghost,
                                                size: DsSize.sm,
                                                semanticLabel: t.common.more,
                                                onPressed: menu.toggle,
                                                icon: const DsIcon(DsIcons.ellipsisVertical, size: 16),
                                              ),
                                            ),
                                          ),
                                        ]
                                      : [
                                          DsTooltip(
                                            message: t.bilimusic.playNext,
                                            excludeFromSemantics: true,
                                            child: DsButton.icon(
                                              variant: DsButtonVariant.ghost,
                                              size: DsSize.sm,
                                              semanticLabel: t.bilimusic.playNext,
                                              icon: const DsIcon(DsIcons.listStart, size: 15),
                                              onPressed: () {
                                                // Same gate as the menu's
                                                // verb: a song the queue
                                                // holds is a no-op.
                                                if (playQueue.any((entry) => entry.key == song.key)) return;
                                                unawaited(
                                                  ref.read(biliMusicPlaybackProvider.notifier).playNext([song]),
                                                );
                                                showDsToast(context: context, title: t.bilimusic.queuedNext);
                                              },
                                            ),
                                          ),
                                          DsTooltip(
                                            message: t.bilimusic.download,
                                            excludeFromSemantics: true,
                                            child: DsButton.icon(
                                              variant: DsButtonVariant.ghost,
                                              size: DsSize.sm,
                                              semanticLabel: t.bilimusic.download,
                                              icon: DsIcon(
                                                DsIcons.download,
                                                size: 15,
                                                color: doneKeys.contains(song.key) ? colors.success.fill : null,
                                              ),
                                              onPressed: () => biliDownloadSongsWithToast(context, ref, [song]),
                                            ),
                                          ),
                                          DsTooltip(
                                            message: t.bilimusic.moveUp,
                                            excludeFromSemantics: true,
                                            child: DsButton.icon(
                                              variant: DsButtonVariant.ghost,
                                              size: DsSize.sm,
                                              semanticLabel: t.bilimusic.moveUp,
                                              icon: const DsIcon(DsIcons.chevronUp, size: 15),
                                              onPressed: index == 0
                                                  ? null
                                                  : () => ref
                                                        .read(biliMusicLibraryProvider.notifier)
                                                        .moveSongUp(playlist.id, index),
                                            ),
                                          ),
                                          DsTooltip(
                                            message: t.bilimusic.moveDown,
                                            excludeFromSemantics: true,
                                            child: DsButton.icon(
                                              variant: DsButtonVariant.ghost,
                                              size: DsSize.sm,
                                              semanticLabel: t.bilimusic.moveDown,
                                              icon: const DsIcon(DsIcons.chevronDown, size: 15),
                                              onPressed: index == playlist.songs.length - 1
                                                  ? null
                                                  : () => ref
                                                        .read(biliMusicLibraryProvider.notifier)
                                                        .moveSongDown(playlist.id, index),
                                            ),
                                          ),
                                          DsTooltip(
                                            message: t.bilimusic.removeSong,
                                            excludeFromSemantics: true,
                                            child: DsButton.icon(
                                              variant: DsButtonVariant.ghost,
                                              size: DsSize.sm,
                                              semanticLabel: t.bilimusic.removeSong,
                                              icon: const DsIcon(DsIcons.x, size: 15),
                                              onPressed: () => ref
                                                  .read(biliMusicLibraryProvider.notifier)
                                                  .removeSong(playlist.id, index),
                                            ),
                                          ),
                                        ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
                      sliver: SliverToBoxAdapter(
                        child: DecoratedBox(
                          decoration: DsBoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.vertical(bottom: Radius.circular(theme.radii.card)),
                          ),
                          child: const SizedBox(height: DsSpace.s8),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _rename(BuildContext context, WidgetRef ref, String id, String current) async {
    final t = context.t;
    final field = TextEditingController(text: current);
    // Off a TV the field keeps its clear affordance; on a TV build the
    // display-then-edit field keeps the remote's arrows from being eaten
    // for caret moves (the vod jump dialog's rule).
    final tv = ref.read(adaptiveDeviceProvider).isTv;
    String? name;
    // biliPromptName's grammar: the field dies with the dialog, however the
    // dialog ends.
    try {
      name = await showAppDialog<String>(
        context: context,
        builder: (context) => AppDialog(
          title: Text(t.bilimusic.renamePlaylist),
          description: tv
              ? TvInputField(
                  controller: field,
                  autofocus: true,
                  semanticLabel: t.bilimusic.playlistName,
                  // A blank submit stays in the dialog: popping empty would
                  // close it as a silent no-op (the tag editor's empty-name
                  // rule).
                  onSubmitted: (value) {
                    if (value.trim().isNotEmpty) Navigator.of(context).pop(value.trim());
                  },
                )
              : DsTextField(
                  controller: field,
                  autofocus: true,
                  clearable: true,
                  semanticLabel: t.bilimusic.playlistName,
                  // Same rule as the TV branch above.
                  onSubmitted: (value) {
                    if (value.trim().isNotEmpty) Navigator.of(context).pop(value.trim());
                  },
                ),
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(t.common.cancel),
            ),
            // Confirm waits for a name: a blank confirm closes the dialog
            // without renaming (the tag editor's empty-name rule).
            ListenableBuilder(
              listenable: field,
              builder: (context, _) => DsButton(
                onPressed: field.text.trim().isEmpty ? null : () => Navigator.of(context).pop(field.text.trim()),
                child: Text(t.common.confirm),
              ),
            ),
          ],
        ),
      );
    } finally {
      field.dispose();
    }
    if (name == null || name.isEmpty || name == current) return;
    if (!context.mounted) return;
    // A refused rename (a name another playlist holds) must not close the
    // dialog as a silent no-op — the create flow names the same refusal
    // through playlistExists.
    if (!ref.read(biliMusicLibraryProvider.notifier).renamePlaylist(id, name) && context.mounted) {
      showDsToast(context: context, title: t.bilimusic.playlistExists, status: DsStatus.warning);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, String id) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.bilimusic.deletePlaylist,
      description: t.bilimusic.deletePlaylistDesc,
      confirmLabel: t.common.delete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    ref.read(biliMusicLibraryProvider.notifier).deletePlaylist(id);
    // A cold-start deep link can land on the playlist page as the router's
    // only entry; popping then throws, so the way out walks into the app's
    // home module instead (music player page precedent).
    if (context.mounted) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(RouteNames.popular);
      }
    }
  }
}
