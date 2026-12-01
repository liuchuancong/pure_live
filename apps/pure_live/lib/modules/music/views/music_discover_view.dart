import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/music/controller/browse/music_search.dart'
    show musicCatalogItemsProvider, musicCatalogsProvider, musicHotSearchesProvider;
import 'package:pure_live/modules/music/controller/library/music_library.dart' show musicRecentProvider;
import 'package:pure_live/modules/music/controller/library/music_online_playlists.dart'
    show musicOnlinePlaylistsProvider;
import 'package:pure_live/modules/music/controller/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/controller/sources/online_playlist_models.dart' show MusicPlaylistInfo;
import 'package:pure_live/modules/music/music_page.dart' show MusicView;
import 'package:pure_live/modules/music/views/music_playlist_card.dart' show MusicPlaylistCard;
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart' show MusicBrowseLoading, MusicToolAction;
import 'package:pure_live/modules/music/widgets/music_widgets.dart' show MusicArtwork;

/// The music landing page: a compact search, real source shelves and direct
/// doors into the listener's own library.
final class MusicDiscoverView extends ConsumerStatefulWidget {
  const MusicDiscoverView({required this.onNavigate, required this.onSearch, required this.onOpenPlaylist, super.key});

  final ValueChanged<MusicView> onNavigate;
  final ValueChanged<String> onSearch;
  final ValueChanged<MusicPlaylistInfo> onOpenPlaylist;

  @override
  ConsumerState<MusicDiscoverView> createState() => _MusicDiscoverViewState();
}

final class _MusicDiscoverViewState extends ConsumerState<MusicDiscoverView> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _submit(String word) {
    if (word.trim().isEmpty) return;
    widget.onSearch(word.trim());
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final tags = ref.watch(musicHotSearchesProvider).value ?? const <String>[];
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 960;
        return CustomScrollView(
          key: const PageStorageKey('music-discovery'),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s24),
              sliver: SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1040),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _DiscoverHeading(),
                        const SizedBox(height: DsSpace.s24),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 680),
                            child: DsSearchField(
                              controller: _search,
                              placeholder: t.music.searchHint,
                              onSubmitted: _submit,
                            ),
                          ),
                        ),
                        if (tags.isNotEmpty) ...[
                          const SizedBox(height: DsSpace.s12),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: DsSpace.s8,
                            runSpacing: DsSpace.s8,
                            children: [
                              for (final word in tags.take(8))
                                DsButton(
                                  variant: DsButtonVariant.ghost,
                                  size: DsSize.sm,
                                  onPressed: () => _submit(word),
                                  child: Text(word),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: DsSpace.s32),
                        _DiscoverDoors(onNavigate: widget.onNavigate),
                        const SizedBox(height: DsSpace.s32),
                        _SectionHead(
                          title: t.music.discoverPlaylists,
                          subtitle: t.music.discoverPlaylistsSubtitle,
                          action: MusicToolAction(
                            label: t.common.more,
                            icon: DsIcons.chevronRight,
                            available: true,
                            onPressed: () => widget.onNavigate(MusicView.songlists),
                          ),
                        ),
                        const SizedBox(height: DsSpace.s12),
                        _DiscoverPlaylists(onOpen: widget.onOpenPlaylist),
                        const SizedBox(height: DsSpace.s32),
                        _SectionHead(
                          title: t.music.discoverCharts,
                          subtitle: t.music.discoverChartsSubtitle,
                          action: MusicToolAction(
                            label: t.common.more,
                            icon: DsIcons.chevronRight,
                            available: true,
                            onPressed: () => widget.onNavigate(MusicView.toplists),
                          ),
                        ),
                        const SizedBox(height: DsSpace.s12),
                        const _DiscoverCharts(),
                        if (wide) ...[
                          const SizedBox(height: DsSpace.s32),
                          _SectionHead(
                            title: t.music.discoverContinue,
                            subtitle: t.music.discoverContinueSubtitle,
                            action: MusicToolAction(
                              label: t.common.more,
                              icon: DsIcons.chevronRight,
                              available: true,
                              onPressed: () => widget.onNavigate(MusicView.mine),
                            ),
                          ),
                          const SizedBox(height: DsSpace.s12),
                          const _DiscoverRecent(),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

final class _DiscoverHeading extends StatelessWidget {
  const _DiscoverHeading();

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.music.discoverTitle, style: theme.typography.display.copyWith(color: colors.text)),
        const SizedBox(height: DsSpace.s8),
        Text(t.music.discoverSubtitle, style: theme.typography.body.copyWith(color: colors.textMuted)),
      ],
    );
  }
}

final class _DiscoverDoors extends StatelessWidget {
  const _DiscoverDoors({required this.onNavigate});

  final ValueChanged<MusicView> onNavigate;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 720
            ? 6
            : constraints.maxWidth >= 440
            ? 3
            : 2;
        const labels = [
          'discoverFavourites',
          'discoverLocal',
          'discoverDownloads',
          'discoverSonglists',
          'discoverCharts',
          'discoverSearch',
        ];
        const icons = [
          DsIcons.heart,
          DsIcons.folderOpen,
          DsIcons.download,
          DsIcons.listMusic,
          DsIcons.chartColumn,
          DsIcons.search,
        ];
        final targets = [
          MusicView.mine,
          MusicView.local,
          MusicView.downloads,
          MusicView.songlists,
          MusicView.toplists,
          MusicView.library,
        ];
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 6,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: DsSpace.s12,
            crossAxisSpacing: DsSpace.s12,
            mainAxisExtent: 92,
          ),
          itemBuilder: (context, index) {
            final label = switch (labels[index]) {
              'discoverFavourites' => t.music.discoverFavourites,
              'discoverLocal' => t.music.discoverLocal,
              'discoverDownloads' => t.music.discoverDownloads,
              'discoverSonglists' => t.music.discoverSonglists,
              'discoverCharts' => t.music.discoverCharts,
              _ => t.music.search,
            };
            return _DoorCard(
              label: label,
              icon: icons[index],
              index: index,
              onPressed: () => onNavigate(targets[index]),
            );
          },
        );
      },
    );
  }
}

final class _DoorCard extends StatelessWidget {
  const _DoorCard({required this.label, required this.icon, required this.index, required this.onPressed});

  final String label;
  final DsIconData icon;
  final int index;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final accents = [
      (colors.accent, colors.onAccent),
      (colors.info.fill, colors.info.onFill),
      (colors.success.fill, colors.success.onFill),
      (colors.warning.fill, colors.warning.onFill),
      (colors.danger.fill, colors.danger.onFill),
      (colors.channelStrong, colors.text),
    ];
    final (accent, ink) = accents[index];
    return DsCard(
      onPressed: onPressed,
      style: DsCardStyle(
        background: accent,
        padding: const EdgeInsets.all(DsSpace.s16),
        borderRadius: BorderRadius.circular(theme.radii.card),
      ),
      child: Row(
        children: [
          DsIcon(icon, color: ink, size: 26),
          const SizedBox(width: DsSpace.s12),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              style: theme.typography.body.copyWith(color: ink, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

final class _SectionHead extends StatelessWidget {
  const _SectionHead({required this.title, required this.subtitle, required this.action});

  final String title;
  final String subtitle;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.typography.title.copyWith(color: colors.text)),
              const SizedBox(height: DsSpace.s4),
              Text(subtitle, style: theme.typography.caption.copyWith(color: colors.textMuted)),
            ],
          ),
        ),
        action,
      ],
    );
  }
}

final class _ShelfFailure extends StatelessWidget {
  const _ShelfFailure({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return DsCard(
      style: const DsCardStyle(padding: EdgeInsets.all(DsSpace.s16)),
      child: Row(
        children: [
          Expanded(child: Text(t.common.refreshFailed)),
          DsButton(variant: DsButtonVariant.secondary, onPressed: onRetry, child: Text(t.common.retry)),
        ],
      ),
    );
  }
}

final class _DiscoverPlaylists extends ConsumerWidget {
  const _DiscoverPlaylists({required this.onOpen});

  final ValueChanged<MusicPlaylistInfo> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final answer = ref.watch(musicOnlinePlaylistsProvider((tag: '', order: 'recommend', page: 1)));
    return answer.when(
      loading: () => const SizedBox(height: 248, child: MusicBrowseLoading()),
      error: (error, _) => _ShelfFailure(
        onRetry: () => ref.invalidate(musicOnlinePlaylistsProvider((tag: '', order: 'recommend', page: 1))),
      ),
      data: (page) {
        if (page.items.isEmpty) {
          return DsCard(
            style: const DsCardStyle(padding: EdgeInsets.all(DsSpace.s16)),
            child: Text(context.t.music.discoverPlaylistsEmpty),
          );
        }
        return SizedBox(
          height: 248,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: page.items.length,
            separatorBuilder: (_, _) => const SizedBox(width: DsSpace.s12),
            itemBuilder: (context, index) => SizedBox(
              width: 156,
              child: MusicPlaylistCard.online(info: page.items[index], onOpen: () => onOpen(page.items[index])),
            ),
          ),
        );
      },
    );
  }
}

final class _DiscoverCharts extends ConsumerWidget {
  const _DiscoverCharts();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogs = ref.watch(musicCatalogsProvider);
    return catalogs.when(
      loading: () => const SizedBox(height: 140, child: MusicBrowseLoading()),
      error: (error, _) => _ShelfFailure(onRetry: () => ref.invalidate(musicCatalogsProvider)),
      data: (boards) {
        if (boards.isEmpty) {
          return DsCard(
            style: const DsCardStyle(padding: EdgeInsets.all(DsSpace.s16)),
            child: Text(context.t.common.empty),
          );
        }
        final previews = boards.take(4).toList();
        return LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 900 ? 2 : 1;
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: (previews.length / columns).ceil(),
              separatorBuilder: (_, _) => const SizedBox(height: DsSpace.s16),
              itemBuilder: (context, index) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var column = 0; column < columns; column++)
                    if (index * columns + column < previews.length)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: column == columns - 1 ? 0 : DsSpace.s16),
                          child: _ChartShelf(catalog: previews[index * columns + column]),
                        ),
                      ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

final class _ChartShelf extends ConsumerWidget {
  const _ChartShelf({required this.catalog});

  final audio.MusicCatalog catalog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final answer = ref.watch(musicCatalogItemsProvider(catalog));
    return answer.when(
      loading: () => const SizedBox(height: 280, child: MusicBrowseLoading()),
      error: (error, _) => _ShelfFailure(onRetry: () => ref.invalidate(musicCatalogItemsProvider(catalog))),
      data: (songs) {
        if (songs.isEmpty) {
          return DsCard(
            style: const DsCardStyle(padding: EdgeInsets.all(DsSpace.s16)),
            child: Text(context.t.common.empty),
          );
        }
        final player = ref.read(musicPlayerProvider.notifier);
        final theme = DsTheme.of(context);
        final colors = DsTheme.colorsOf(context);
        return DsCard(
          style: DsCardStyle(background: colors.surface, padding: const EdgeInsets.all(DsSpace.s16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(catalog.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.typography.title),
              const SizedBox(height: DsSpace.s8),
              for (var index = 0; index < songs.length && index < 4; index++)
                DsListRow(
                  style: const DsListRowStyle(height: 56, padding: EdgeInsets.zero, textGap: 0),
                  leading: MusicArtwork(track: songs[index], size: DsSize.md),
                  title: Text(
                    songs[index].title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.body.copyWith(color: colors.text),
                  ),
                  description: Text(
                    songs[index].artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.small.copyWith(color: colors.textMuted),
                  ),
                  detail: Text(
                    '${index + 1}',
                    style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textSubtle)),
                  ),
                  onPressed: () => unawaited(player.playAll(songs, index: index)),
                ),
            ],
          ),
        );
      },
    );
  }
}

final class _DiscoverRecent extends ConsumerWidget {
  const _DiscoverRecent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(musicRecentProvider);
    final songs = recent.take(6).toList();
    if (songs.isEmpty) return const SizedBox.shrink();
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return DsCard(
      style: const DsCardStyle(padding: EdgeInsets.all(DsSpace.s16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < songs.length; index++)
            DsListRow(
              style: const DsListRowStyle(height: 56, padding: EdgeInsets.zero, textGap: 0),
              leading: MusicArtwork(track: songs[index], size: DsSize.md),
              title: Text(
                songs[index].title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.body.copyWith(color: colors.text),
              ),
              description: Text(
                songs[index].artist,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.small.copyWith(color: colors.textMuted),
              ),
              onPressed: () => unawaited(ref.read(musicPlayerProvider.notifier).playAll(songs, index: index)),
            ),
        ],
      ),
    );
  }
}
