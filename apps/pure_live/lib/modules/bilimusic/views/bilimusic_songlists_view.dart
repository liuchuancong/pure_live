import 'dart:async' show Future, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_sites/live_sites.dart' show SiteIds;
import 'package:live_vod/live_vod.dart' show BilibiliVodClient, ReplayCollection, VodFavFolder, VodVideo;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/features/account/account.dart' show accountsProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/modules/bilimusic/downloads/bilimusic_downloads.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_library.dart';
import 'package:pure_live/modules/bilimusic/library/bilimusic_models.dart';
import 'package:pure_live/modules/bilimusic/playback/bilimusic_playback.dart';
import 'package:pure_live/modules/bilimusic/views/bili_row_menu.dart';
import 'package:pure_live/modules/bilimusic/views/bili_song_menu_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_actions.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_song_row.dart';
import 'package:pure_live/modules/bilimusic/views/bilimusic_video_actions.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/shared/network/failure_text.dart' show vodFailureText;
import 'package:pure_live/shared/shared.dart' show MusicSectionHead, cachedImage;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;
import 'package:pure_live/shared/widgets/skeletons.dart' show SkeletonGrid, SkeletonRows;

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

/// Local playlist gallery column count (pure, monotonic, narrow = 1 wide card).
int biliPlaylistGalleryColumns(double width) {
  if (width < 520) return 1;
  if (width < 880) return 2;
  if (width < 1240) return 3;
  return 4;
}

/// B站音乐歌单中心：本地歌单（本机曲库）与「我的 B 站」（收藏夹 / 订阅收藏夹 /
/// 稍后再看 / 投稿合集）两段解耦的本地 state 切换（不写 `selectedNavItem`）。
/// 远端收藏夹详情：真实封面、单一「播放全部」主按钮、明确标注已加载范围的导入
/// 与下载、真实「拉取全部剩余分页」循环与分页懒列表。
final class BiliMusicSonglistsView extends ConsumerStatefulWidget {
  const BiliMusicSonglistsView({super.key});

  @override
  ConsumerState<BiliMusicSonglistsView> createState() => _BiliMusicSonglistsViewState();
}

final class _BiliMusicSonglistsViewState extends ConsumerState<BiliMusicSonglistsView> {
  _SonglistsTab _tab = _SonglistsTab.local;
  final TextEditingController _localFilter = TextEditingController();
  String _localQuery = '';

  bool _biliLoading = false;
  String? _biliError;
  int? _mid;
  List<VodVideo> _watchLater = const [];
  List<VodFavFolder> _createdFolders = const [];
  List<VodFavFolder> _collectedFolders = const [];
  List<ReplayCollection> _collections = const [];
  bool _biliLoaded = false;
  bool _biliPartial = false;
  final ScrollController _indexScroll = ScrollController();

  _RemoteSource? _openRemote;
  final List<VodVideo> _remoteItems = [];
  bool _remoteLoading = false;
  bool _remoteHasMore = false;
  bool _loadingAll = false;
  int _remotePage = 1;
  String? _remoteError;
  String? _collectionUploader;

  BilibiliVodClient get _client => ref.read(vodClientProvider);

  @override
  void dispose() {
    _localFilter.dispose();
    _indexScroll.dispose();
    super.dispose();
  }

  Future<void> _loadBilibili({bool force = false}) async {
    if (_biliLoading || (_biliLoaded && !force)) return;
    setState(() {
      _biliLoading = true;
      _biliError = null;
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
      final watchLaterF = _client.watchLater().catchError((Object _) {
        partialFailed = true;
        return const <VodVideo>[];
      });
      final createdF = _client.createdFavFolders(mid).catchError((Object _) {
        partialFailed = true;
        return const <VodFavFolder>[];
      });
      final collectedF = _readAllPages<VodFavFolder>(
        fetch: (page) => _client.collectedFavFolders(mid, page: page),
        onPartial: () => partialFailed = true,
      );
      final collectionsF = _readAllPages<ReplayCollection>(
        fetch: (page) => _client.spaceCollections(mid, page: page),
        onPartial: () => partialFailed = true,
      );
      // Futures above start eagerly; awaiting each by its own type avoids
      // heterogeneous-list casts and raw List types.
      final watchLater = await watchLaterF;
      final created = await createdF;
      final collected = await collectedF;
      final collections = await collectionsF;
      if (!mounted) return;
      setState(() {
        _mid = mid;
        _watchLater = watchLater;
        _createdFolders = created;
        _collectedFolders = collected.items;
        _collections = collections.items;
        _biliPartial = partialFailed || collected.capped || collections.capped;
        _biliLoading = false;
        _biliLoaded = true;
      });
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

  Future<({List<T> items, bool capped})> _readAllPages<T>({
    required Future<({List<T> items, bool hasMore})> Function(int page) fetch,
    required void Function() onPartial,
  }) async {
    final all = <T>[];
    var capped = false;
    var failedFlag = false;
    try {
      for (var page = 1; page <= 50; page++) {
        final answer = await fetch(page);
        all.addAll(answer.items);
        if (!answer.hasMore) return (items: all, capped: false);
        if (page == 50) capped = true;
      }
    } on Object {
      failedFlag = true;
      onPartial();
    }
    return (items: all, capped: capped || failedFlag);
  }

  Future<void> _openRemoteSource(_RemoteSource source) async {
    setState(() {
      _openRemote = source;
      _remoteItems.clear();
      _remotePage = 1;
      _remoteHasMore = false;
      _remoteError = null;
      _remoteLoading = true;
      _collectionUploader = null;
    });
    await _loadRemotePage(source, 1, fresh: true);
  }

  Future<void> _refreshRemoteSource(_RemoteSource source) async {
    if (_remoteLoading) return;
    setState(() {
      _remotePage = 1;
      _remoteHasMore = false;
      _remoteError = null;
      _remoteLoading = true;
    });
    await _loadRemotePage(source, 1, fresh: true);
  }

  Future<void> _loadRemotePage(_RemoteSource source, int page, {required bool fresh}) async {
    if (!_remoteLoading) setState(() => _remoteLoading = true);
    try {
      final List<VodVideo> incoming;
      final bool hasMore;
      switch (source) {
        case _WatchLaterSource():
          final list = fresh || _watchLater.isEmpty ? await _client.watchLater() : _watchLater;
          incoming = list;
          hasMore = false;
          if (mounted) _watchLater = list;
        case _FavFolderSource(:final folder):
          final answer = await _client.favFolderResources(folder.id, page: page);
          incoming = answer.items;
          hasMore = answer.hasMore && answer.items.isNotEmpty;
        case _CollectionSource(:final mid, :final collection):
          if (_collectionUploader == null) {
            final user = await _client.user(mid).catchError((Object _) => null);
            _collectionUploader = user?.name ?? '';
          }
          final answer = await _client.replayArchives(mid, collection, page: page);
          incoming = [
            for (final archive in answer.items)
              VodVideo(
                id: archive.bvid,
                bvid: archive.bvid,
                aid: archive.aid,
                title: archive.title,
                uploader: (_collectionUploader ?? '').isEmpty ? null : _collectionUploader,
                coverUrl: archive.coverUrl,
                duration: archive.duration,
                playCount: archive.playCount,
              ),
          ];
          hasMore = answer.hasMore && answer.items.isNotEmpty;
      }
      if (!mounted || !identical(_openRemote, source)) return;
      setState(() {
        _remotePage = page;
        if (fresh) {
          _remoteItems
            ..clear()
            ..addAll(incoming);
        } else {
          final seen = {for (final v in _remoteItems) v.bvid ?? v.id};
          _remoteItems.addAll(incoming.where((v) => seen.add(v.bvid ?? v.id)));
        }
        _remoteHasMore = hasMore;
        _remoteLoading = false;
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

  /// Real client loop fetching remaining pages until `hasMore == false`
  /// (bounded to 50 pages per press so a stalled server stops safely and the
  /// viewer can press again to continue). Stops on first failure with the
  /// footer retry left visible.
  Future<void> _loadAllRemaining(_RemoteSource source) async {
    if (_loadingAll || !_remoteHasMore) return;
    setState(() {
      _loadingAll = true;
      _remoteError = null;
    });
    var guard = 0;
    while (mounted && _remoteHasMore && !_remoteLoading && guard < 50) {
      final before = _remoteItems.length;
      await _loadRemotePage(source, _remotePage + 1, fresh: false);
      if (!mounted || _remoteError != null) break;
      guard++;
      if (_remoteItems.length <= before) break;
    }
    if (mounted) setState(() => _loadingAll = false);
  }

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

    ref.listen(accountsProvider.select((a) => a.credentials[SiteIds.bilibili] != null), (previous, next) {
      if (previous != next && next && _tab == _SonglistsTab.bilibili) {
        unawaited(_loadBilibili(force: true));
      }
    });

    final remote = _openRemote;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
          child: LayoutBuilder(
            builder: (context, box) {
              final roomy = box.maxWidth >= 560;
              if (remote != null) {
                return Row(
                  children: [
                    if (roomy)
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        leading: const DsIcon(DsIcons.arrowLeft, size: 14),
                        onPressed: () => setState(() => _openRemote = null),
                        child: Text(t.common.back, maxLines: 1),
                      )
                    else
                      DsButton.icon(
                        variant: DsButtonVariant.ghost,
                        size: DsSize.sm,
                        semanticLabel: t.common.back,
                        icon: const DsIcon(DsIcons.arrowLeft, size: 16),
                        onPressed: () => setState(() => _openRemote = null),
                      ),
                    const SizedBox(width: DsSpace.s8),
                    Expanded(
                      child: Text(
                        remote.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DsTheme.of(context).typography.title.copyWith(fontSize: 16),
                      ),
                    ),
                    DsButton.icon(
                      variant: DsButtonVariant.ghost,
                      size: DsSize.sm,
                      semanticLabel: t.common.refresh,
                      onPressed: _remoteLoading ? null : () => unawaited(_refreshRemoteSource(remote)),
                      icon: const DsIcon(DsIcons.refresh, size: 16),
                    ),
                  ],
                );
              }

              final segments = DsSegmentedControl<_SonglistsTab>(
                value: _tab,
                onChanged: (next) {
                  setState(() => _tab = next);
                  if (next == _SonglistsTab.bilibili && hasCred) unawaited(_loadBilibili());
                },
                segments: [
                  DsSegment(value: _SonglistsTab.local, label: Text(t.bilimusic.localPlaylists, maxLines: 1)),
                  DsSegment(value: _SonglistsTab.bilibili, label: Text(t.bilimusic.biliCollections, maxLines: 1)),
                ],
              );

              return Row(
                children: [
                  Expanded(child: segments),
                  const SizedBox(width: DsSpace.s8),
                  if (_tab == _SonglistsTab.local)
                    if (roomy)
                      DsButton(
                        variant: DsButtonVariant.primary,
                        size: DsSize.sm,
                        leading: const DsIcon(DsIcons.plus, size: 14),
                        onPressed: () => unawaited(_createPlaylist()),
                        child: Text(t.bilimusic.createPlaylist, maxLines: 1),
                      )
                    else
                      DsButton.icon(
                        variant: DsButtonVariant.primary,
                        size: DsSize.sm,
                        semanticLabel: t.bilimusic.createPlaylist,
                        icon: const DsIcon(DsIcons.plus, size: 15),
                        onPressed: () => unawaited(_createPlaylist()),
                      )
                  else if (hasCred)
                    if (roomy)
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        leading: _biliLoading
                            ? const SizedBox(width: 14, height: 14, child: DsSpinner())
                            : const DsIcon(DsIcons.refresh, size: 14),
                        onPressed: _biliLoading ? null : () => unawaited(_loadBilibili(force: true)),
                        child: Text(t.common.refresh, maxLines: 1),
                      )
                    else
                      DsButton.icon(
                        variant: DsButtonVariant.ghost,
                        size: DsSize.sm,
                        semanticLabel: t.common.refresh,
                        icon: const DsIcon(DsIcons.refresh, size: 15),
                        onPressed: _biliLoading ? null : () => unawaited(_loadBilibili(force: true)),
                      ),
                ],
              );
            },
          ),
        ),
        Expanded(
          child: _tab == _SonglistsTab.local
              ? _buildLocalPlaylists(t, inset)
              : remote != null
              ? _buildRemoteDetail(t, inset, remote)
              : _buildBilibiliIndex(t, inset, hasCred: hasCred),
        ),
      ],
    );
  }

  Widget _buildLocalPlaylists(Translations t, double inset) {
    final library = ref.watch(biliMusicLibraryProvider);
    final needle = _localQuery.trim().toLowerCase();
    final shown = [
      for (final playlist in library.all)
        if (needle.isEmpty ||
            playlist.name.toLowerCase().contains(needle) ||
            (playlist.id == BiliMusicLibrary.kFavoritePlaylistId && t.bilimusic.favorite.contains(needle)))
          playlist,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
          child: DsSearchField(
            controller: _localFilter,
            placeholder: t.common.filterCurrentList,
            semanticLabel: t.common.filterCurrentList,
            onChanged: (value) => setState(() => _localQuery = value),
          ),
        ),
        Expanded(
          child: shown.isEmpty
              ? Center(
                  child: DsEmptyState(icon: const DsIcon(DsIcons.listMusic), title: Text(t.bilimusic.biliRemoteEmpty)),
                )
              : LayoutBuilder(
                  builder: (context, box) {
                    final w = box.maxWidth;
                    final cols = biliPlaylistGalleryColumns(w);
                    const spacing = DsSpace.s12;
                    final innerW = w - inset * 2;
                    final tileWidth = (innerW - spacing * (cols - 1)) / cols;
                    return SingleChildScrollView(
                      key: const PageStorageKey('bili-songlists-local'),
                      padding: EdgeInsets.fromLTRB(
                        inset,
                        DsSpace.s4,
                        inset,
                        DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
                      ),
                      child: Wrap(
                        spacing: spacing,
                        runSpacing: spacing,
                        children: [
                          for (final playlist in shown)
                            SizedBox(width: tileWidth, child: _localPlaylistCard(t, playlist)),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _localPlaylistCard(Translations t, BiliPlaylist playlist) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final builtIn = playlist.id == BiliMusicLibrary.kFavoritePlaylistId;
    final title = playlist.name.isEmpty ? t.bilimusic.favorite : playlist.name;
    final coverUrl = playlist.songs.where((s) => s.cover.trim().isNotEmpty).isEmpty
        ? ''
        : playlist.songs.where((s) => s.cover.trim().isNotEmpty).first.cover;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final titleFont = theme.typography.body.fontSize ?? 14;
    final lineH = theme.typography.body.height ?? 1.35;
    final twoLineExtent = titleFont * scale * lineH * 2 + 2;

    final menu = <BiliRowMenuAction>[
      if (playlist.songs.isNotEmpty)
        BiliRowMenuAction(
          id: 'playAll',
          icon: DsIcons.play,
          label: t.bilimusic.playAll,
          onPressed: () => unawaited(ref.read(biliMusicPlaybackProvider.notifier).playAll(playlist.songs)),
        ),
      if (playlist.songs.isNotEmpty)
        BiliRowMenuAction(
          id: 'downloadAll',
          icon: DsIcons.download,
          label: t.bilimusic.downloadAll,
          onPressed: () => unawaited(biliDownloadSongsWithToast(context, ref, playlist.songs)),
        ),
      if (!builtIn)
        BiliRowMenuAction(
          id: 'rename',
          icon: DsIcons.pencil,
          label: t.bilimusic.renamePlaylist,
          onPressed: () => unawaited(_renamePlaylist(playlist)),
        ),
      if (!builtIn)
        BiliRowMenuAction(
          id: 'delete',
          icon: DsIcons.trash2,
          label: t.bilimusic.deletePlaylist,
          destructive: true,
          onPressed: () => unawaited(_deletePlaylist(playlist)),
        ),
    ];

    final coverFallback = ColoredBox(
      color: builtIn ? colors.danger.tint : colors.control,
      child: Center(
        child: DsIcon(
          builtIn ? DsIcons.heart : DsIcons.listMusic,
          size: 30,
          color: builtIn ? colors.danger.text : colors.accentText,
        ),
      ),
    );

    return DsPressable(
      onPressed: () => unawaited(context.push(RouteNames.biliMusicPlaylistFor(playlist.id))),
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Container(
          decoration: DsBoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(theme.radii.card),
            shadows: [DsShadow.innerRing(lit ? colors.accent.withValues(alpha: 0.4) : colors.border)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.vertical(top: Radius.circular(theme.radii.card)),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (coverUrl.isEmpty)
                        coverFallback
                      else
                        LayoutBuilder(
                          builder: (context, c) => DsImage(
                            image: cachedImage(coverUrl, policy: ImageCachePolicies.videoCover),
                            width: c.maxWidth,
                            height: c.maxHeight,
                            semanticLabel: title,
                            fallback: coverFallback,
                          ),
                        ),
                      if (playlist.songs.isNotEmpty)
                        PositionedDirectional(
                          end: DsSpace.s8,
                          bottom: DsSpace.s8,
                          child: DsButton.icon(
                            variant: DsButtonVariant.primary,
                            size: DsSize.sm,
                            semanticLabel: t.bilimusic.playAll,
                            icon: const DsIcon(DsIcons.play, size: 15),
                            onPressed: () =>
                                unawaited(ref.read(biliMusicPlaybackProvider.notifier).playAll(playlist.songs)),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s8, DsSpace.s4, DsSpace.s8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: DsSpace.s4,
                        children: [
                          SizedBox(
                            height: twoLineExtent,
                            child: Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.body.copyWith(
                                color: colors.text,
                                fontWeight: FontWeight.w600,
                                height: lineH,
                              ),
                            ),
                          ),
                          Text(
                            '${t.bilimusic.localPlaylists} · ${t.bilimusic.songCount(count: playlist.songs.length)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.caption.copyWith(color: colors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    biliOverflowButton(context, actions: menu, semanticLabel: t.common.more),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBilibiliIndex(Translations t, double inset, {required bool hasCred}) {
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
              variant: DsButtonVariant.primary,
              onPressed: () => unawaited(showBiliMusicLoginPrompt(context, reason: t.bilimusic.biliLoginRequired)),
              child: Text(t.bilimusic.biliGoLogin),
            ),
          ],
        ),
      );
    }
    if (_biliLoading && !_biliLoaded) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: DsSpace.s32, horizontal: DsSpace.s12),
        child: SkeletonGrid(),
      );
    }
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
        final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        final cUrl = (cover ?? '').trim();
        final iconBox = Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: colors.accentTint,
            borderRadius: BorderRadius.circular(theme.radii.control(10)),
          ),
          child: Center(child: DsIcon(icon, size: 19, color: colors.accentText)),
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
              ClipRRect(
                borderRadius: BorderRadius.circular(theme.radii.control(10)),
                child: cUrl.isEmpty
                    ? iconBox
                    : DsImage(
                        image: cachedImage(cUrl, policy: ImageCachePolicies.videoCover),
                        width: 44,
                        height: 44,
                        semanticLabel: title,
                        fallback: iconBox,
                      ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 2,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.labelStrong.copyWith(color: colors.text),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(color: colors.textMuted),
                      ),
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
      return Padding(
        padding: const EdgeInsets.only(bottom: DsSpace.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            MusicSectionHead(title: label),
            LayoutBuilder(
              builder: (context, box) {
                final cols = box.maxWidth >= 900
                    ? 3
                    : box.maxWidth >= 560
                    ? 2
                    : 1;
                const spacing = DsSpace.s12;
                final tileWidth = (box.maxWidth - spacing * (cols - 1)) / cols;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [for (final tile in tiles) SizedBox(width: tileWidth, child: tile)],
                );
              },
            ),
          ],
        ),
      );
    }

    return ListView(
      controller: _indexScroll,
      key: const PageStorageKey('bili-songlists-index'),
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      children: [
        if (_biliPartial || _biliError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: DsSpace.s12),
            child: Row(
              spacing: DsSpace.s12,
              children: [
                Expanded(
                  child: Text(
                    t.bilimusic.biliPartialFailed,
                    style: theme.typography.caption.copyWith(color: colors.danger.text),
                  ),
                ),
                DsButton(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  onPressed: _biliLoading ? null : () => unawaited(_loadBilibili(force: true)),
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

  String? _sourceCover(_RemoteSource source) => switch (source) {
    _WatchLaterSource() => _watchLater.isEmpty ? null : (_watchLater.first.coverUrl ?? '').trim(),
    _FavFolderSource(:final folder) => folder.cover.trim().isEmpty ? null : folder.cover.trim(),
    _CollectionSource(:final collection) => collection.cover.trim().isEmpty ? null : collection.cover.trim(),
  };

  Widget _remoteHero(Translations t, _RemoteSource source) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final icon = switch (source) {
      _WatchLaterSource() => DsIcons.clock,
      _FavFolderSource() => DsIcons.star,
      _CollectionSource() => DsIcons.listMusic,
    };
    final firstCover = _sourceCover(source) ?? (_remoteItems.isEmpty ? '' : (_remoteItems.first.coverUrl ?? '').trim());
    final loadedCount = _remoteItems.length;
    final iconBox = Container(
      width: 88,
      height: 56,
      decoration: BoxDecoration(color: colors.accentTint, borderRadius: BorderRadius.circular(10)),
      child: Center(child: DsIcon(icon, size: 24, color: colors.accentText)),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: DsSpace.s12),
      child: Container(
        padding: const EdgeInsets.all(DsSpace.s12),
        decoration: DsBoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(theme.radii.card),
          shadows: [DsShadow.innerRing(colors.border)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s12,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: firstCover.trim().isEmpty
                      ? iconBox
                      : DsImage(
                          image: cachedImage(firstCover, policy: ImageCachePolicies.videoCover),
                          width: 88,
                          height: 56,
                          semanticLabel: source.title,
                          fallback: iconBox,
                        ),
                ),
                const SizedBox(width: DsSpace.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    spacing: DsSpace.s4,
                    children: [
                      Text(
                        source.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.bodyStrong.copyWith(color: colors.text),
                      ),
                      Text(
                        _loadingAll
                            ? t.bilimusic.loadingAllPages(count: loadedCount)
                            : _remoteHasMore
                            ? t.bilimusic.loadedPartialCount(count: loadedCount)
                            : t.bilimusic.songCount(count: loadedCount),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(color: colors.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: DsSpace.s8,
              runSpacing: DsSpace.s8,
              children: [
                if (_remoteItems.isNotEmpty) ...[
                  DsButton(
                    variant: DsButtonVariant.primary,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.play, size: 14),
                    onPressed: () => unawaited(biliPlayAllVideos(context, ref, _remoteItems)),
                    child: Text(_remoteHasMore ? t.bilimusic.playLoaded : t.bilimusic.playAll, maxLines: 1),
                  ),
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.bookPlus, size: 14),
                    onPressed: () => unawaited(_importRemoteToLocal(source.title, _remoteItems)),
                    child: Text(
                      _remoteHasMore ? t.bilimusic.importLoadedToLocal(count: loadedCount) : t.bilimusic.importToLocal,
                      maxLines: 1,
                    ),
                  ),
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.download, size: 14),
                    onPressed: () => unawaited(
                      biliDownloadSongsWithToast(context, ref, [for (final v in _remoteItems) biliQuickSongOf(v)]),
                    ),
                    child: Text(
                      _remoteHasMore ? t.bilimusic.downloadLoadedCount(count: loadedCount) : t.bilimusic.downloadAll,
                      maxLines: 1,
                    ),
                  ),
                ],
                if (_remoteHasMore)
                  DsButton(
                    variant: DsButtonVariant.ghost,
                    size: DsSize.sm,
                    leading: _loadingAll
                        ? const SizedBox(width: 14, height: 14, child: DsSpinner())
                        : const DsIcon(DsIcons.arrowDownToLine, size: 14),
                    onPressed: _loadingAll || _remoteLoading ? null : () => unawaited(_loadAllRemaining(source)),
                    child: Text(t.bilimusic.loadAllRemaining, maxLines: 1),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRemoteDetail(Translations t, double inset, _RemoteSource source) {
    final colors = DsTheme.colorsOf(context);
    final playingBvid = ref.watch(biliMusicPlaybackProvider.select((s) => s.song?.bvid));
    final downloads = ref.watch(biliMusicDownloadsProvider);
    final library = ref.watch(biliMusicLibraryProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          child: _remoteHero(t, source),
        ),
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
              : ListView.builder(
                  key: PageStorageKey(source),
                  padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
                  itemCount: _remoteItems.length + 1 + (_remoteHasMore || _remoteError != null ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i == 0) return const BiliSongTableHeader();
                    final idx = i - 1;
                    _askForNextRemotePage(source, idx);
                    if (idx >= _remoteItems.length) {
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
                                  style: DsTheme.of(context).typography.caption.copyWith(color: colors.danger.text),
                                ),
                              DsButton(
                                variant: DsButtonVariant.secondary,
                                size: DsSize.sm,
                                onPressed: _remoteLoading || _loadingAll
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
                    final isFav = library.isFavorite(song);
                    final offline = biliVideoOffline(downloads, video);
                    final menu = buildBiliSongMenuActions(context, ref, song: song, favorite: isFav, offline: offline);
                    return BiliSongRow(
                      key: ValueKey('bili-remote-${song.bvid}-$idx'),
                      song: song,
                      playing: playingBvid == song.bvid,
                      offline: offline,
                      favorite: isFav,
                      onToggleFavorite: () => biliFavoriteVideo(context, ref, video),
                      leadingIndex: idx + 1,
                      menuActions: menu,
                      onPlay: () => unawaited(biliPlayVideo(context, ref, video, contextList: _remoteItems)),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
