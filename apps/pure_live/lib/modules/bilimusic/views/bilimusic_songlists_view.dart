import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_sites/live_sites.dart' show SiteIds;
import 'package:live_vod/live_vod.dart' show BilibiliVodClient, ReplayCollection, VodFavFolder, VodVideo;

import 'package:pure_live/app/app.dart' show RouteNames;
import 'package:pure_live/features/account/account.dart' show accountsProvider;
import 'package:pure_live/features/settings/settings.dart' show SettingsSection, openSettingsSectionStandalone;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/bilimusic/downloads/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_video_actions.dart'
    show biliAddVideoToPlaylist, biliDownloadVideo, biliPlayNextVideo, biliPlayVideo, biliQuickSongOf;
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/shared/network/failure_text.dart' show vodFailureText;
import 'package:pure_live/shared/shared.dart' show DetailHeroBackdrop, HeroPlayDisc, MusicSectionHead, PlMotion, cachedImage;
import 'package:pure_live/shared/widgets/app_dialog.dart';
import 'package:pure_live/shared/widgets/skeletons.dart' show SkeletonRows;

enum _SonglistsTab { local, bilibili }

sealed class _RemoteSource {
  const _RemoteSource(this.title);
  final String title;
}

final class _WatchLaterSource extends _RemoteSource {
  const _WatchLaterSource(super.title);
}

final class _FavFolderSource extends _RemoteSource {
  _FavFolderSource(this.folder) : super(folder.title);
  final VodFavFolder folder;
}

final class _CollectionSource extends _RemoteSource {
  _CollectionSource(this.mid, this.collection) : super(collection.name);
  final int mid;
  final ReplayCollection collection;
}

/// BiliMusic playlists hub:
/// - **Local playlists**: Favorites + user playlists, cover-art gallery cards,
///   create / rename / delete / play-all / download-all.
/// - **My Bilibili**: Watch Later, Created Favorite Folders, Subscribed
///   Favorite Folders, and Space Collections — with inline detail browsing,
///   pagination, play-all, download-all, and one-click import to local playlist.
final class BiliMusicSonglistsView extends ConsumerStatefulWidget {
  const BiliMusicSonglistsView({super.key});

  @override
  ConsumerState<BiliMusicSonglistsView> createState() => _BiliMusicSonglistsViewState();
}

final class _BiliMusicSonglistsViewState extends ConsumerState<BiliMusicSonglistsView> {
  _SonglistsTab _tab = _SonglistsTab.local;

  // -- Bilibili account collections index --
  bool _biliLoading = false;
  String? _biliError;
  int? _mid;
  List<VodVideo> _watchLater = const [];
  List<VodFavFolder> _createdFolders = const [];
  List<VodFavFolder> _collectedFolders = const [];
  List<ReplayCollection> _collections = const [];
  bool _biliLoaded = false;

  /// The collections index wall's own scroll position: the header's force
  /// refresh rides above the scrollable, pressable from any depth, so the
  /// replaced reading takes the scroll back to its top.
  final ScrollController _indexScroll = ScrollController();

  @override
  void dispose() {
    _indexScroll.dispose();
    super.dispose();
  }

  // -- Open remote folder / collection detail --
  _RemoteSource? _openRemote;
  final List<VodVideo> _remoteItems = [];
  bool _remoteLoading = false;
  bool _remoteHasMore = false;
  int _remotePage = 1;
  String? _remoteError;

  /// Whether one of the Bilibili sections answered empty because its read
  /// failed — the section head then carries the retry.
  bool _biliPartial = false;

  BilibiliVodClient get _client => ref.read(vodClientProvider);

  Future<void> _loadBilibili({bool force = false}) async {
    if (_biliLoading || (_biliLoaded && !force)) return;
    setState(() {
      _biliLoading = true;
      _biliError = null;
      // The last round's partial flag must not survive into this one, or a
      // fresh full failure would be read over it.
      _biliPartial = false;
    });
    try {
      final account = await _client.account();
      if (!mounted) return;
      final mid = account.isLogin ? account.mid : null;
      if (mid == null || mid <= 0) {
        setState(() {
          _mid = null;
          _biliLoading = false;
          _biliLoaded = true;
        });
        return;
      }
      var partialFailed = false;
      final results = await Future.wait([
        _client.watchLater().catchError((Object _) {
          partialFailed = true;
          return const <VodVideo>[];
        }),
        _client.createdFavFolders(mid).catchError((Object _) {
          partialFailed = true;
          return const <VodFavFolder>[];
        }),
        _client.collectedFavFolders(mid).catchError((Object _) {
          partialFailed = true;
          return (items: const <VodFavFolder>[], hasMore: false);
        }),
        _client.spaceCollections(mid).catchError((Object _) {
          partialFailed = true;
          return (items: const <ReplayCollection>[], hasMore: false);
        }),
      ]);
      if (!mounted) return;
      setState(() {
        _mid = mid;
        _watchLater = results[0] as List<VodVideo>;
        _createdFolders = results[1] as List<VodFavFolder>;
        _collectedFolders = (results[2] as ({List<VodFavFolder> items, bool hasMore})).items;
        _collections = (results[3] as ({List<ReplayCollection> items, bool hasMore})).items;
        // A section that failed with empty shelves used to be
        // indistinguishable from one that is truly empty; the flag names it,
        // with the retry beside the section head.
        _biliPartial = partialFailed;
        _biliLoading = false;
        _biliLoaded = true;
      });
      // A forced refresh replaces the shelves under the viewer: the scroll
      // goes with the new reading, or the offset parked in a deep section
      // lands inside shelves it never chose (the vod search re-ask's same
      // wait-and-jump; a refused ask keeps the old shelves and moves
      // nothing).
      if (force) {
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted || !_indexScroll.hasClients) return;
        _indexScroll.jumpTo(0);
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _biliError = vodFailureText(error);
        _biliLoading = false;
      });
    }
  }

  Future<void> _openRemoteSource(_RemoteSource source) async {
    setState(() {
      _openRemote = source;
      _remoteItems.clear();
      _remotePage = 1;
      _remoteHasMore = false;
      _remoteError = null;
      _remoteLoading = true;
    });
    await _loadRemotePage(source, 1, fresh: true);
  }

  Future<void> _loadRemotePage(_RemoteSource source, int page, {required bool fresh}) async {
    // The append is its own wait: the flag turns the footer into a spinner
    // and closes the door on a second ask.
    if (!_remoteLoading) setState(() => _remoteLoading = true);
    try {
      final List<VodVideo> incoming;
      final bool hasMore;
      switch (source) {
        case _WatchLaterSource():
          incoming = _watchLater.isNotEmpty ? _watchLater : await _client.watchLater();
          hasMore = false;
        case _FavFolderSource(:final folder):
          final answer = await _client.favFolderResources(folder.id, page: page);
          incoming = answer.items;
          hasMore = answer.hasMore;
        case _CollectionSource(:final mid, :final collection):
          final answer = await _client.replayArchives(mid, collection, page: page);
          incoming = [
            for (final archive in answer.items)
              VodVideo(
                id: archive.bvid,
                bvid: archive.bvid,
                title: archive.title,
                coverUrl: archive.coverUrl,
                duration: archive.duration,
              ),
          ];
          hasMore = answer.hasMore;
      }
      if (!mounted || !identical(_openRemote, source)) return;
      setState(() {
        _remotePage = page;
        if (fresh) {
          _remoteItems
            ..clear()
            ..addAll(incoming);
        } else {
          _remoteItems.addAll(incoming);
        }
        _remoteHasMore = hasMore;
        _remoteLoading = false;
        // A retry that lands clears the failure it is recovering from —
        // the discover search page does the same — so the footer's stale
        // error row goes away and the tail's auto-ask re-arms.
        _remoteError = null;
      });
    } on Object catch (error) {
      if (!mounted || !identical(_openRemote, source)) return;
      setState(() {
        _remoteError = vodFailureText(error);
        _remoteLoading = false;
      });
    }
  }

  /// A row built near the list's tail is the ask for the next page: it
  /// loads under the thumb, and the footer button keeps only the wait.
  /// A failed append keeps its door open for the footer's manual retry,
  /// but must not re-arm this ask — the tail rows rebuild right after the
  /// failure lands, and an ungated ask would turn one bad page into an
  /// unattended retry loop (the footer button is how it comes back).
  /// The ask defers past the frame — a build may not mark itself dirty.
  void _askForNextRemotePage(_RemoteSource source, int index) {
    if (!_remoteHasMore || _remoteLoading || _remoteError != null || !identical(_openRemote, source)) return;
    if (index < _remoteItems.length - 4) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_remoteHasMore || _remoteLoading || _remoteError != null || !identical(_openRemote, source)) {
        return;
      }
      unawaited(_loadRemotePage(source, _remotePage + 1, fresh: false));
    });
  }

  Future<void> _createPlaylist() async {
    final t = context.t;
    final name = await biliPromptName(
      context,
      title: t.bilimusic.createPlaylist,
      placeholder: t.bilimusic.playlistName,
    );
    if (!mounted || name == null || name.trim().isEmpty) return;
    final id = ref.read(biliMusicLibraryProvider.notifier).createPlaylist(name.trim());
    showDsToast(
      context: context,
      title: id == null ? t.bilimusic.playlistExists : t.bilimusic.playlistCreated,
      status: id == null ? DsStatus.warning : DsStatus.success,
    );
  }

  Future<void> _renamePlaylist(BiliPlaylist playlist) async {
    final t = context.t;
    final name = await biliPromptName(
      context,
      title: t.bilimusic.renamePlaylist,
      placeholder: t.bilimusic.playlistName,
      initialValue: playlist.name,
    );
    if (!mounted || name == null || name.trim().isEmpty) return;
    // A refused rename (a name another playlist holds) must not close the
    // dialog as a silent no-op — the create flow names the same refusal
    // through playlistExists.
    if (!ref.read(biliMusicLibraryProvider.notifier).renamePlaylist(playlist.id, name.trim()) && mounted) {
      showDsToast(context: context, title: t.bilimusic.playlistExists, status: DsStatus.warning);
    }
  }

  Future<void> _deletePlaylist(BiliPlaylist playlist) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.bilimusic.deletePlaylist,
      description: t.bilimusic.deletePlaylistDesc,
      confirmLabel: t.common.delete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    ref.read(biliMusicLibraryProvider.notifier).deletePlaylist(playlist.id);
  }

  Future<void> _importRemoteToLocal(String suggestedName, List<VodVideo> videos) async {
    if (videos.isEmpty) return;
    final t = context.t;
    final name = await biliPromptName(
      context,
      title: t.bilimusic.importToLocal,
      placeholder: t.bilimusic.playlistName,
      initialValue: suggestedName,
    );
    if (!mounted || name == null || name.trim().isEmpty) return;
    final clean = name.trim();
    final library = ref.read(biliMusicLibraryProvider.notifier);
    final existing = ref.read(biliMusicLibraryProvider).playlists.where((p) => p.name == clean).firstOrNull;
    final targetId = existing?.id ?? library.createPlaylist(clean);
    if (targetId == null) return;
    final songs = [for (final v in videos) biliQuickSongOf(v)];
    final added = library.addSongs(targetId, songs);
    if (!mounted) return;
    // Every part already on the shelf moves nothing: an "imported 0" success
    // line reads as a glitch — the add-to-playlist dialog's neutral
    // already-there line runs instead.
    showDsToast(
      context: context,
      title: added > 0 ? t.bilimusic.importedToLocal(count: added, name: clean) : t.bilimusic.alreadyInList,
      status: added > 0 ? DsStatus.success : DsStatus.neutral,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final hasCred = ref.watch(accountsProvider.select((a) => a.credentials[SiteIds.bilibili] != null));

    // Logging in from the standalone settings pane leaves this view alive
    // beneath it: the tab click already loaded nothing back then, so the
    // credential's arrival is the load's trigger — without it the Bilibili
    // tab comes back to a blank grid (or to the login prompt it just
    // fulfilled). force refetches a stale mid==null or previous-account
    // read too; the loading flag closes the door on a double ask.
    ref.listen(accountsProvider.select((a) => a.credentials[SiteIds.bilibili] != null), (previous, next) {
      if (previous != next && next && _tab == _SonglistsTab.bilibili) {
        unawaited(_loadBilibili(force: true));
      }
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
          // The tab control and its verb wrap instead of stretching: the
          // music songlists head does the same, so scaled text or a narrow
          // pane carries the button onto its own line.
          child: Wrap(
            spacing: DsSpace.s12,
            runSpacing: DsSpace.s8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DsSegmentedControl<_SonglistsTab>(
                value: _tab,
                onChanged: (next) {
                  setState(() {
                    _tab = next;
                    if (next == _SonglistsTab.local) _openRemote = null;
                  });
                  if (next == _SonglistsTab.bilibili && hasCred) unawaited(_loadBilibili());
                },
                segments: [
                  DsSegment(value: _SonglistsTab.local, label: Text(t.bilimusic.localPlaylists)),
                  DsSegment(value: _SonglistsTab.bilibili, label: Text(t.bilimusic.biliCollections)),
                ],
              ),
              if (_tab == _SonglistsTab.local)
                DsButton(
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.plus, size: 15),
                  onPressed: () => unawaited(_createPlaylist()),
                  child: Text(t.bilimusic.createPlaylist),
                )
              else if (hasCred && _openRemote == null)
                DsButton(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  // The skeleton only covers an unloaded section; a forced
                  // refresh over the loaded one still has to say it is
                  // running (the discover view's same button).
                  leading: _biliLoading
                      ? const SizedBox(width: 15, height: 15, child: DsSpinner())
                      : const DsIcon(DsIcons.refresh, size: 15),
                  onPressed: _biliLoading ? null : () => unawaited(_loadBilibili(force: true)),
                  child: Text(t.bilimusic.discoverRefresh),
                ),
            ],
          ),
        ),
        Expanded(
          child: _tab == _SonglistsTab.local
              ? _buildLocalPlaylists(context, t, inset)
              : _openRemote != null
              ? _buildRemoteDetail(context, t, inset, _openRemote!)
              : _buildBilibiliIndex(context, t, inset, hasCred: hasCred),
        ),
      ],
    );
  }

  Widget _buildLocalPlaylists(BuildContext context, Translations t, double inset) {
    final library = ref.watch(biliMusicLibraryProvider);
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final all = library.all;

    return SingleChildScrollView(
      // The local gallery, the Bilibili index and the remote detail below
      // are three scrollables under the page switcher's one bucket key;
      // without their own keys each would read the other's saved offset
      // across a tab step (music_songlists view's 'music-songlists' stands
      // for the same reason).
      key: const PageStorageKey('bili-songlists-local'),
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cols = constraints.maxWidth >= 1040
              ? 4
              : constraints.maxWidth >= 700
              ? 3
              : 2;
          const spacing = DsSpace.s12;
          final tileWidth = (constraints.maxWidth - spacing * (cols - 1)) / cols;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (final playlist in all)
                SizedBox(width: tileWidth, child: _localPlaylistCard(context, t, theme, colors, playlist)),
            ],
          );
        },
      ),
    );
  }

  Widget _localPlaylistCard(
    BuildContext context,
    Translations t,
    DsThemeData theme,
    DsColors colors,
    BiliPlaylist playlist,
  ) {
    final builtIn = playlist.id == BiliMusicLibrary.kFavoritePlaylistId;
    final title = playlist.name.isEmpty ? t.bilimusic.favorite : playlist.name;
    final firstCover = playlist.songs.where((s) => s.cover.trim().isNotEmpty).firstOrNull?.cover;
    final cover = firstCover == null ? null : cachedImage(firstCover, policy: ImageCachePolicies.videoCover);

    // No card-level label: it would exclude the card's whole subtree from
    // the semantics tree — the play-all button and the menu inside would be
    // unreachable to a screen reader. The title Text and the cover's own
    // `semanticLabel` name the card instead.
    return DsPressable(
      onPressed: () => unawaited(context.push(RouteNames.biliMusicPlaylistFor(playlist.id))),
      builder: (context, states, _) => Container(
        decoration: DsBoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(theme.radii.card),
          shadows: [
            DsShadow.innerRing(
              states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                  ? colors.accent.withValues(alpha: 0.4)
                  : colors.border,
            ),
            // The ring keeps answering; the card also lifts on the theme's
            // shade, the walls' shared hover the ring alone used to halve.
            if (states.contains(WidgetState.hovered))
              DsShadow(color: colors.overlay, blur: DsSpace.s20, offset: const Offset(0, DsSpace.s6)),
          ],
        ),
        // DsBoxDecoration cannot produce a clip path, so the cover clips
        // itself to the card's top corners instead of the container.
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.vertical(top: Radius.circular(theme.radii.card)),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: _CardZoom(
                  hovered: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused),
                  child: cover == null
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
                              size: 32,
                              color: builtIn ? colors.danger.text : colors.accentText,
                            ),
                          ),
                        )
                      : DsImage(
                          image: cover,
                          aspectRatio: 16 / 10,
                          semanticLabel: title,
                          fallback: ColoredBox(color: colors.control),
                        ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s8, DsSpace.s6, DsSpace.s8),
              child: Row(
                spacing: DsSpace.s4,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.body.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                        ),
                        Text(
                          t.bilimusic.songCount(count: playlist.songs.length),
                          style: theme.typography.caption.copyWith(color: colors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  if (playlist.songs.isNotEmpty)
                    DsTooltip(
                      message: t.bilimusic.playAll,
                      excludeFromSemantics: true,
                      child: DsButton.icon(
                        variant: DsButtonVariant.ghost,
                        size: DsSize.sm,
                        semanticLabel: t.bilimusic.playAll,
                        icon: const DsIcon(DsIcons.play, size: 15),
                        onPressed: () =>
                            unawaited(ref.read(biliMusicPlaybackProvider.notifier).playAll(playlist.songs)),
                      ),
                    ),
                  DsMenuAnchor(
                    semanticLabel: t.common.more,
                    align: DsAlign.end,
                    items: [
                      if (playlist.songs.isNotEmpty)
                        DsMenuItem(
                          leading: const DsIcon(DsIcons.download),
                          label: Text(t.bilimusic.downloadAll),
                          onPressed: () => biliDownloadSongsWithToast(context, ref, playlist.songs),
                        ),
                      if (!builtIn)
                        DsMenuItem(
                          leading: const DsIcon(DsIcons.pencil),
                          label: Text(t.bilimusic.renamePlaylist),
                          onPressed: () => unawaited(_renamePlaylist(playlist)),
                        ),
                      if (!builtIn)
                        DsMenuItem(
                          leading: const DsIcon(DsIcons.trash2),
                          label: Text(t.bilimusic.deletePlaylist),
                          destructive: true,
                          onPressed: () => unawaited(_deletePlaylist(playlist)),
                        ),
                    ],
                    builder: (context, menu, _) => DsTooltip(
                      message: t.common.more,
                      excludeFromSemantics: true,
                      child: DsButton.icon(
                        variant: DsButtonVariant.ghost,
                        size: DsSize.sm,
                        semanticLabel: t.common.more,
                        icon: const DsIcon(DsIcons.ellipsisVertical, size: 15),
                        onPressed: menu.toggle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBilibiliIndex(BuildContext context, Translations t, double inset, {required bool hasCred}) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    if (!hasCred || (_biliLoaded && _mid == null)) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.user),
          title: Text(t.bilimusic.biliCollections),
          description: Text(t.bilimusic.biliLoginRequired),
          actions: [
            DsButton(
              size: DsSize.sm,
              onPressed: () => openSettingsSectionStandalone(context, ref, SettingsSection.biliMusic),
              child: Text(t.bilimusic.biliGoLogin),
            ),
          ],
        ),
      );
    }
    if (_biliLoading && !_biliLoaded) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: DsSpace.s32, horizontal: DsSpace.s12),
        child: SkeletonRows(rows: 6),
      );
    }
    // A failure only owns the whole pane when it left nothing to show — a
    // forced refresh over loaded shelves keeps them on screen and names the
    // miss in the row below (the discover view's split).
    final hasShelves =
        _watchLater.isNotEmpty || _createdFolders.isNotEmpty || _collectedFolders.isNotEmpty || _collections.isNotEmpty;
    if (_biliError != null && !hasShelves) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.folderOpen),
          title: Text(t.bilimusic.loadFailed),
          description: Text(_biliError!),
          actions: [
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              onPressed: () => unawaited(_loadBilibili(force: true)),
              child: Text(t.common.retry),
            ),
          ],
        ),
      );
    }

    Widget folderTile({
      required String title,
      required DsIconData icon,
      required VoidCallback onTap,
      String? subtitle,
      String? cover,
    }) => DsPressable(
      onPressed: onTap,
      builder: (context, states, _) {
        // A remote has no hover: the keyboard's focus lights the tile the
        // same way (the playlist card's two states).
        final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        final art = (cover ?? '').trim().isEmpty
            ? Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.accentTint,
                  borderRadius: BorderRadius.circular(theme.radii.control(8)),
                ),
                child: Center(child: DsIcon(icon, size: 18, color: colors.accentText)),
              )
            : ClipRRect(
                borderRadius: BorderRadius.circular(theme.radii.control(8)),
                child: DsImage(
                  image: cachedImage(cover!, policy: ImageCachePolicies.videoCover),
                  width: 40,
                  height: 40,
                  semanticLabel: title,
                  fallback: Container(
                    width: 40,
                    height: 40,
                    color: colors.control,
                    child: Center(child: DsIcon(icon, size: 18, color: colors.textMuted)),
                  ),
                ),
              );
        return Container(
          padding: const EdgeInsets.all(DsSpace.s12),
          decoration: DsBoxDecoration(
            color: hovered ? colors.hover : colors.surface,
            borderRadius: BorderRadius.circular(theme.radii.card),
            shadows: [DsShadow.innerRing(hovered ? colors.accent.withValues(alpha: 0.35) : colors.border)],
          ),
          child: Row(
            spacing: DsSpace.s12,
            children: [
              art,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.label.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                    ),
                    if (subtitle != null)
                      Text(subtitle, style: theme.typography.caption.copyWith(color: colors.textMuted)),
                  ],
                ),
              ),
              DsIcon(DsIcons.chevronRight, size: 16, color: colors.textSubtle),
            ],
          ),
        );
      },
    );

    Widget section(String label, List<Widget> tiles) {
      if (tiles.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s8,
        children: [
          MusicSectionHead(title: label),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 900
                  ? 3
                  : constraints.maxWidth >= 560
                  ? 2
                  : 1;
              const spacing = DsSpace.s12;
              final tileWidth = (constraints.maxWidth - spacing * (cols - 1)) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [for (final tile in tiles) SizedBox(width: tileWidth, child: tile)],
              );
            },
          ),
          const SizedBox(height: DsSpace.s16),
        ],
      );
    }

    return ListView(
      controller: _indexScroll,
      key: const PageStorageKey('bili-songlists-index'),
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      children: [
        // A section that failed names itself here — the empty tile it would
        // otherwise leave reads as "nothing saved", not as a network miss.
        // The partial flag IS that naming: without it in the condition the
        // banner never shows for a section failure, and the failed section
        // is indistinguishable from a truly empty shelf. A refresh that
        // failed over still-loaded shelves says so in the same voice.
        if (_biliPartial || _biliError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: DsSpace.s8),
            child: Row(
              spacing: DsSpace.s12,
              children: [
                Expanded(
                  child: Text(
                    t.bilimusic.biliPartialFailed,
                    style: theme.typography.caption.copyWith(color: colors.danger.fill),
                  ),
                ),
                DsButton(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  onPressed: () => unawaited(_loadBilibili(force: true)),
                  child: Text(t.common.retry),
                ),
              ],
            ),
          ),
        section(t.bilimusic.biliWatchLater, [
          folderTile(
            title: t.bilimusic.biliWatchLater,
            subtitle: t.bilimusic.songCount(count: _watchLater.length),
            icon: DsIcons.clock,
            cover: _watchLater.isEmpty ? null : _watchLater.first.coverUrl,
            onTap: () => unawaited(_openRemoteSource(_WatchLaterSource(t.bilimusic.biliWatchLater))),
          ),
        ]),
        section(t.bilimusic.biliFavCreated, [
          for (final folder in _createdFolders)
            folderTile(
              title: folder.title,
              subtitle: t.bilimusic.songCount(count: folder.mediaCount),
              icon: DsIcons.folder,
              cover: folder.cover,
              onTap: () => unawaited(_openRemoteSource(_FavFolderSource(folder))),
            ),
        ]),
        section(t.bilimusic.biliFavCollected, [
          for (final folder in _collectedFolders)
            folderTile(
              title: folder.title,
              subtitle: t.bilimusic.songCount(count: folder.mediaCount),
              icon: DsIcons.star,
              cover: folder.cover,
              onTap: () => unawaited(_openRemoteSource(_FavFolderSource(folder))),
            ),
        ]),
        if (_mid != null)
          section(t.bilimusic.biliSpaceCollections, [
            for (final col in _collections)
              // No subtitle: the collection carries no count, and the
              // section's own name above it would only read twice.
              folderTile(
                title: col.name,
                icon: DsIcons.listMusic,
                cover: col.cover,
                onTap: () => unawaited(_openRemoteSource(_CollectionSource(_mid!, col))),
              ),
          ]),
      ],
    );
  }

  /// The cover a remote source carries on its own row — a folder's or
  /// collection's cover art — falling back to the watch-later head's video
  /// for a source with no cover of its own. Null when nothing has one yet.
  String? _sourceCover(_RemoteSource source) => switch (source) {
    _WatchLaterSource() => _watchLater.isEmpty ? null : (_watchLater.first.coverUrl ?? '').trim(),
    _FavFolderSource(:final folder) => folder.cover.trim().isEmpty ? null : folder.cover.trim(),
    _CollectionSource(:final collection) => collection.cover.trim().isEmpty ? null : collection.cover.trim(),
  };

  /// The remote source's hero: the folder's own voice over a frosted
  /// backdrop (the source's own cover, or the first track's once it is
  /// known), an icon anchor, the count, and the play disc with its verbs —
  /// the same grammar the playlist page wears, so an opened folder reads
  /// like an opened playlist.
  Widget _remoteHero(BuildContext context, Translations t, double inset, _RemoteSource source) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final icon = switch (source) {
      _WatchLaterSource() => DsIcons.clock,
      _FavFolderSource() => DsIcons.star,
      _CollectionSource() => DsIcons.listMusic,
    };
    final firstCover = _sourceCover(source) ?? (_remoteItems.isEmpty ? '' : (_remoteItems.first.coverUrl ?? '').trim());
    // Settled means settled: a clean answer with zero rows must stop the
    // subtitle saying "opening" while the pane already shows its empty
    // state — the count line follows the load, not the rows.
    final loaded = !_remoteLoading;

    return Padding(
      padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(theme.radii.card),
        child: DetailHeroBackdrop(
          coverImage: firstCover.isEmpty ? null : cachedImage(firstCover, policy: ImageCachePolicies.videoCover),
          coverOpacity: 0.35,
          child: Padding(
            padding: const EdgeInsets.all(DsSpace.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s12,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.arrowLeft, size: 15),
                    onPressed: () => setState(() => _openRemote = null),
                    child: Text(t.common.back),
                  ),
                ),
                Row(
                  spacing: DsSpace.s16,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: colors.accentTint,
                        borderRadius: BorderRadius.circular(theme.radii.control(14)),
                      ),
                      child: Center(child: DsIcon(icon, size: 28, color: colors.accentText)),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: DsSpace.s4,
                        children: [
                          Text(
                            source.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.heading.copyWith(color: colors.text),
                          ),
                          Text(
                            loaded ? t.bilimusic.songsCount(count: _remoteItems.length) : t.bilimusic.opening,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.caption.copyWith(color: colors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    HeroPlayDisc(
                      semanticLabel: t.bilimusic.playAll,
                      onPressed: _remoteItems.isEmpty
                          ? null
                          : () => unawaited(biliPlayVideo(context, ref, _remoteItems.first, contextList: _remoteItems)),
                    ),
                  ],
                ),
                Wrap(
                  spacing: DsSpace.s8,
                  runSpacing: DsSpace.s8,
                  children: [
                    if (_remoteItems.isNotEmpty) ...[
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        leading: const DsIcon(DsIcons.play, size: 14),
                        onPressed: () =>
                            unawaited(biliPlayVideo(context, ref, _remoteItems.first, contextList: _remoteItems)),
                        child: Text(t.bilimusic.playAll),
                      ),
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        leading: const DsIcon(DsIcons.bookPlus, size: 14),
                        onPressed: () => unawaited(_importRemoteToLocal(source.title, _remoteItems)),
                        child: Text(t.bilimusic.importToLocal),
                      ),
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        leading: const DsIcon(DsIcons.download, size: 14),
                        onPressed: () => biliDownloadSongsWithToast(context, ref, [
                          for (final v in _remoteItems) biliQuickSongOf(v),
                        ]),
                        child: Text(t.bilimusic.downloadAll),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRemoteDetail(BuildContext context, Translations t, double inset, _RemoteSource source) {
    final colors = DsTheme.colorsOf(context);
    final playback = ref.watch(biliMusicPlaybackProvider);
    final downloads = ref.watch(biliMusicDownloadsProvider);
    final doneBvids = {
      for (final task in downloads)
        if (task.phase == BiliDownloadPhase.done) task.song.bvid,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _remoteHero(context, t, inset, source),
        Expanded(
          child: _remoteLoading && _remoteItems.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: DsSpace.s32, horizontal: DsSpace.s12),
                  child: SkeletonRows(rows: 6),
                )
              : _remoteError != null && _remoteItems.isEmpty
              ? Center(
                  child: DsEmptyState(
                    icon: const DsIcon(DsIcons.folderOpen),
                    title: Text(t.bilimusic.loadFailed),
                    description: Text(_remoteError!),
                    actions: [
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: () => unawaited(_loadRemotePage(source, 1, fresh: true)),
                        child: Text(t.common.retry),
                      ),
                    ],
                  ),
                )
              : _remoteItems.isEmpty
              ? Center(
                  child: DsEmptyState(icon: const DsIcon(DsIcons.listMusic), title: Text(t.bilimusic.biliRemoteEmpty)),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    // Below the shared 560 mark the three verbs fold behind
                    // one overflow button, the recent page's grammar — the
                    // hero above already claims to wear it.
                    final compact = constraints.maxWidth < 560;
                    return ListView.builder(
                      // The source is the key: each opened folder starts at
                      // its own head instead of reading the previous one's
                      // saved offset (the source instances never compare
                      // equal, so every open lands a fresh slot).
                      key: PageStorageKey(source),
                      padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
                      itemCount: _remoteItems.length + 1 + (_remoteHasMore ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (i == 0) return BiliSongTableHeader(trailingWidth: compact ? 36 : 112);
                        final idx = i - 1;
                        _askForNextRemotePage(source, idx);
                        if (idx >= _remoteItems.length) {
                          // A mid-scroll page that failed says so where the
                          // next page would have appeared, with the retry in
                          // the same button — the discover search footer's
                          // grammar; an idle "load more" would read as
                          // nothing having happened.
                          final failed = !_remoteLoading && _remoteError != null;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: DsSpace.s16),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                spacing: DsSpace.s8,
                                children: [
                                  if (failed)
                                    Text(
                                      _remoteError!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: DsTheme.of(context).typography.caption.copyWith(color: colors.textMuted),
                                    ),
                                  DsButton(
                                    variant: DsButtonVariant.secondary,
                                    size: DsSize.sm,
                                    onPressed: _remoteLoading
                                        ? null
                                        : () => unawaited(_loadRemotePage(source, _remotePage + 1, fresh: false)),
                                    child: _remoteLoading
                                        ? const DsSpinner()
                                        : Text(failed ? t.common.retry : t.bilimusic.loadMore),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        final video = _remoteItems[idx];
                        final song = biliQuickSongOf(video);
                        final offline = doneBvids.contains(song.bvid);
                        final verbs = [
                          (
                            t.bilimusic.playNext,
                            const DsIcon(DsIcons.listStart),
                            () => biliPlayNextVideo(context, ref, video),
                          ),
                          (
                            t.bilimusic.addToPlaylist,
                            const DsIcon(DsIcons.listPlus),
                            () => biliAddVideoToPlaylist(context, ref, video),
                          ),
                          (
                            t.bilimusic.download,
                            DsIcon(DsIcons.download, color: offline ? colors.success.fill : null),
                            () => biliDownloadVideo(context, ref, video),
                          ),
                        ];
                        return BiliSongRow(
                          song: song,
                          playing: playback.song?.bvid == song.bvid,
                          offline: offline,
                          leadingIndex: idx + 1,
                          onPlay: () => unawaited(biliPlayVideo(context, ref, video, contextList: _remoteItems)),
                          trailing: compact
                              ? [
                                  DsMenuAnchor(
                                    semanticLabel: t.common.more,
                                    align: DsAlign.end,
                                    items: [
                                      for (final (label, icon, onPressed) in verbs)
                                        DsMenuItem(leading: icon, label: Text(label), onPressed: onPressed),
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
                                  for (final (label, icon, onPressed) in verbs)
                                    DsTooltip(
                                      message: label,
                                      excludeFromSemantics: true,
                                      child: DsButton.icon(
                                        variant: DsButtonVariant.ghost,
                                        size: DsSize.sm,
                                        semanticLabel: label,
                                        icon: icon,
                                        onPressed: onPressed,
                                      ),
                                    ),
                                ],
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// The cover that leans in under the pointer: the walls' shared zoom, fed
/// the host card's own hover state — a wrapper, not a second hover source.
final class _CardZoom extends StatelessWidget {
  const _CardZoom({required this.hovered, required this.child});

  /// Whether the card is under the pointer or the focus.
  final bool hovered;

  /// The cover.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: hovered ? 1.03 : 1.0,
      duration: PlMotion.of(context).move,
      curve: PlMotion.of(context).moveCurve,
      child: child,
    );
  }
}
