import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/layouts/tv/tv_input_field.dart';
import 'package:pure_live/modules/music/library/library/music_library.dart' show musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/library/online_playlists/music_online_playlists.dart'
    show
        musicOnlineHotTagsProvider,
        musicOnlinePlaylistDetailProvider,
        musicOnlinePlaylistsProvider,
        musicPlaylistSortLabel,
        musicPlaylistSortsProvider,
        musicPlaylistTagGroupsProvider;
import 'package:pure_live/modules/music/library/playlists/music_playlists.dart' show musicPlaylistsProvider;
import 'package:pure_live/modules/music/music_page.dart' show MusicView;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/sources/browse/music_browse_source.dart' show musicCapabilityOf;
import 'package:pure_live/modules/music/sources/models/online_playlist_models.dart'
    show MusicPlaylistInfo, MusicPlaylistPage, MusicPlaylistTag, MusicPlaylistTagGroup, OnlinePlaylists;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceProvider;
import 'package:pure_live/modules/music/views/music_playlist_card.dart' show MusicPlaylistCard, MusicPlaylistGrid;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart' show MusicBrowseLoading, MusicToolAction;
import 'package:pure_live/modules/music/widgets/music_detail_hero.dart' show MusicDetailHero;
import 'package:pure_live/modules/music/widgets/music_table_band.dart' show MusicTableBand;
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/shared.dart' show AudienceFormat, SkeletonRows;
import 'package:pure_live/shared/widgets/app_dialog.dart';

final class MusicSonglistTabs extends ConsumerWidget {
  const MusicSonglistTabs({
    required this.online,
    required this.mineCount,
    required this.onChanged,
    this.actions = const <Widget>[],
    super.key,
  });

  final bool online;
  final int mineCount;
  final ValueChanged<bool> onChanged;

  /// The controls beside the tabs, shown with them on the row's end.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    return Row(
      spacing: DsSpace.s8,
      children: [
        Expanded(
          child: DsTabs<bool>(
            value: online,
            onChanged: onChanged,
            style: kMusicFeedTabsStyle,
            tabs: [
              DsTab<bool>(value: false, label: Text(t.music.songlistTabMine), count: mineCount),
              DsTab<bool>(value: true, label: Text(t.music.songlistTabOnline)),
            ],
            // A group name, not the first tab's: the screen reader reads the
            // pair through this word.
            semanticLabel: t.music.songlistTabGroup,
          ),
        ),
        ...actions,
      ],
    );
  }
}

/// The 44px back row both playlist details share, on the browse header's
/// anatomy: back, then the page's name start-aligned, and the detail's verbs
/// following it — no spacer carries them to the far end.
final class MusicDetailBackRow extends StatelessWidget {
  /// The back row under [title], leaving to [onBack], carrying [actions].
  const MusicDetailBackRow({required this.title, required this.onBack, this.actions = const <Widget>[], super.key});

  /// The page's name, the kind of thing being browsed.
  final String title;

  /// The tap that walks back.
  final VoidCallback onBack;

  /// The detail's own verbs, drawn beside the title.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    // The row rides the page's own gutter: the detail body under it keeps
    // the page inset, and a leading 8 left the back button proud of it.
    final inset = PageLayoutScope.insetOf(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Padding(
        padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s4),
        child: Row(
          spacing: DsSpace.s8,
          children: [
            DsTooltip(
              excludeFromSemantics: true,
              message: t.common.back,
              child: DsButton.icon(
                variant: DsButtonVariant.ghost,
                semanticLabel: t.common.back,
                onPressed: onBack,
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
            ...actions,
          ],
        ),
      ),
    );
  }
}

/// The plaza's chosen view — sort, category, tag and fetched-page depth —
/// held by the songlists page: a detail round-trip or a 我的/在线 tab flip
/// unmounts the browser, and without a hand the viewer lands back on the
/// plaza's defaults with the wall scrolled to its top.
final class MusicOnlineBrowseHand {
  /// The sort tab; null waits for the sorts to name the first.
  String? order;

  /// The category group; empty is the hot tags.
  String group = '';

  /// The tag; null waits for the chips to name the first.
  String? tag;

  /// How many pages are wanted.
  int page = 1;
}

/// The 在线歌单 browser — the plaza: the categories and the chosen one's
/// tags as two chip rows on the page, the sorts in a menu at the head's end,
/// and a wall of covers that appends the source's next page as the viewer
/// nears its end. A source without the capability says so plainly instead of
/// showing an empty list.
///
/// The 歌单 page shows it under the 我的/在线 tabs.
final class MusicOnlinePlaylistBrowse extends ConsumerStatefulWidget {
  const MusicOnlinePlaylistBrowse({
    required this.hand,
    required this.onOpen,
    this.mineCount = 0,
    this.onBackToMine,
    super.key,
  });

  /// The chosen view, owned by the parent so it survives this subtree's
  /// unmounts.
  final MusicOnlineBrowseHand hand;

  final ValueChanged<MusicPlaylistInfo> onOpen;

  /// The 我的歌单 tab's count, beside the tabs.
  final int mineCount;

  /// Called when the tabs move back to the viewer's own lists.
  final VoidCallback? onBackToMine;

  @override
  ConsumerState<MusicOnlinePlaylistBrowse> createState() => MusicOnlinePlaylistBrowseState();
}

final class MusicOnlinePlaylistBrowseState extends ConsumerState<MusicOnlinePlaylistBrowse> {
  /// Load-mores in a row that deduped to no growth: a gateway past its
  /// horizon repeats its last window while swearing there is more, and with
  /// no count to stop it (migu's columns answer `total: 0`) the walk would
  /// never end. Two stagnant asks close it — the songs search controller's
  /// own `_stagnant` rule, kept at the view because these pages ride a
  /// family provider.
  int _stalls = 0;
  int _lastLoadMoreLength = -1;

  /// The four field reads go through the parent-owned hand: this state dies
  /// on every tab flip and detail round-trip, the hand does not.
  MusicOnlineBrowseHand get _hand => widget.hand;

  /// The reference's 打开歌单 dialog: the pasted link or id, opened as the
  /// playlist's detail once confirmed.
  Future<void> _openByLink() async {
    final t = context.t;
    final theme = DsTheme.of(context);
    final field = TextEditingController();
    final opened = await showAppDialog<String>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(t.music.openPlaylistTitle),
        description: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TvInputField(
              controller: field,
              autofocus: true,
              clearable: true,
              placeholder: t.music.openPlaylistHint,
              semanticLabel: t.music.openPlaylistTitle,
            ),
            Padding(
              padding: const EdgeInsets.only(top: DsSpace.s8),
              child: Text(t.music.openPlaylistTip, style: theme.typography.caption),
            ),
          ],
        ),
        actions: [
          DsButton(
            variant: DsButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t.common.cancel),
          ),
          // Confirm waits for a link: a blank confirm opens nothing yet
          // closes the dialog (the `_rename` empty-value rule).
          ListenableBuilder(
            listenable: field,
            builder: (context, _) => DsButton(
              onPressed: field.text.trim().isEmpty ? null : () => Navigator.of(context).pop(field.text),
              child: Text(t.common.confirm),
            ),
          ),
        ],
      ),
    );
    field.dispose();
    final target = opened?.trim();
    if (target == null || target.isEmpty || !mounted) return;
    widget.onOpen(MusicPlaylistInfo(id: target, name: target, cover: '', author: '', trackCount: 0));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    // The page's gutter, the same measure the live module's pages keep.
    final inset = PageLayoutScope.insetOf(context);
    final hotTags = ref.watch(musicOnlineHotTagsProvider);
    final tree = ref.watch(musicPlaylistTagGroupsProvider);
    final sorts = ref.watch(musicPlaylistSortsProvider);
    final supported = musicCapabilityOf<OnlinePlaylists>(ref.watch(musicSourceProvider)) != null;

    final order = _hand.order ?? sorts.firstOrNull?.id ?? '';
    final tagGroups = tree.value ?? const <MusicPlaylistTagGroup>[];
    final hotValues = [
      // The platform's own pair: the chip shows the name, the page asks by id.
      for (final tag in hotTags.value ?? const <MusicPlaylistTag>[])
        if (tag.name.trim().isNotEmpty && tag.id.isNotEmpty) tag,
    ];
    final chips = _hand.group.isEmpty
        ? // The hot rail speaks first; a source whose hot list came back
          // empty (its fetch failures land as an empty list, not an error)
          // still browses by the category tree's first group — an empty
          // hot rail alone is not “this source has no tags”.
          (hotValues.isNotEmpty ? hotValues : tagGroups.firstOrNull?.tags ?? const <MusicPlaylistTag>[])
        : tagGroups.where((group) => group.name == _hand.group).firstOrNull?.tags ?? const <MusicPlaylistTag>[];
    final effectiveTag = _hand.tag ?? chips.firstOrNull?.id;

    final pages = <AsyncValue<MusicPlaylistPage>>[
      if (effectiveTag != null)
        for (var page = 1; page <= _hand.page; page++)
          ref.watch(musicOnlinePlaylistsProvider((tag: effectiveTag, order: order, page: page))),
    ];
    final seen = <String>{};
    final items = <MusicPlaylistInfo>[
      for (final page in pages)
        for (final info in page.value?.items ?? const <MusicPlaylistInfo>[])
          // Pages concatenate deduped: a gateway past its horizon hands the
          // same window back and a repeated card reads as a page that never
          // ends.
          if (seen.add(info.id)) info,
    ];
    final loading = pages.any((page) => page.isLoading);
    final error = pages.where((page) => page.hasError).firstOrNull;
    final total = pages.lastOrNull?.value?.total ?? 0;
    // Both signals have to agree before the grid asks again: the source's word
    // on whether its answer ran out, and the count it gave — netease hands the
    // same window back past its own horizon, so an empty page alone would keep
    // appending duplicates.
    final statedMore = pages.lastOrNull?.value?.hasMore;
    // Any page's failure closes the road and says itself above the grid:
    // a skipped middle page reads as a short answer (its rows are simply
    // absent while the later pages still render), and the load-more would
    // keep walking on a list with a hole in it — the songlist search's
    // banner, kept honest here too.
    final failedIndex = pages.indexWhere((page) => page.hasError);

    // The reference's 打开歌单: a pasted link or bare id opens the playlist's
    // detail on the current source. A source that cannot serve the plaza has
    // no detail to open, so it does not get the verb either.
    final openButton = MusicToolAction(
      label: t.music.openPlaylistTitle,
      icon: DsIcons.link,
      available: supported,
      onPressed: () => unawaited(_openByLink()),
    );

    // A pick on the chip rows lands in the browse at once — the reference's
    // plaza keeps its categories on the page, not behind a panel — and starts
    // the wall's walk over.
    void choose(String order, String group, String? tag) {
      setState(() {
        _hand
          ..order = order
          ..group = group
          ..tag = tag
          ..page = 1;
        // A fresh walk counts its own stagnant asks.
        _stalls = 0;
        _lastLoadMoreLength = -1;
      });
    }

    // The category row: the hot tags as its first group, then the tree's.
    final categories = [
      (id: '', name: t.music.playlistHotTags),
      for (final group in tagGroups) (id: group.name, name: group.name),
    ];
    final currentSort = sorts.isEmpty
        ? null
        : musicPlaylistSortLabel(t, sorts.firstWhere((sort) => sort.id == order, orElse: () => sorts.first));
    // The sorts sit in one menu at the head's end, named by the sort on show.
    final Widget? sortsMenu = sorts.length > 1 && currentSort != null
        ? DsMenuAnchor(
            semanticLabel: t.music.plazaFilterSorts,
            items: [
              for (final sort in sorts)
                DsMenuItem(
                  label: Text(musicPlaylistSortLabel(t, sort)),
                  onPressed: () => choose(sort.id, _hand.group, _hand.tag),
                ),
            ],
            builder: (context, controller, _) => DsTooltip(
              excludeFromSemantics: true,
              message: t.music.plazaFilterSorts,
              child: DsButton(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: t.music.plazaFilterSorts,
                onPressed: controller.toggle,
                trailing: const DsIcon(DsIcons.chevronDown, size: 14),
                child: Text(currentSort),
              ),
            ),
          )
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s4),
            child: MusicSonglistTabs(
              online: true,
              mineCount: widget.mineCount,
              onChanged: (online) {
                if (!online) widget.onBackToMine?.call();
              },
              actions: [openButton, ?sortsMenu],
            ),
          ),
        ),
        // The plaza's conditions on the page: the categories, then the chosen
        // category's tags — the reference's two chip rows — each a row that
        // scrolls sideways under an edge fade and brings its pick into view.
        if (supported && tagGroups.isNotEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, 0),
            child: DsChoiceChips<String>(
              value: _hand.group,
              onChanged: (name) => choose(order, name, null),
              semanticLabel: t.music.plazaFilterGroups,
              options: [
                for (final category in categories) DsChipOption(value: category.id, label: Text(category.name)),
              ],
            ),
          ),
        if (supported && chips.length > 1)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s8),
            child: DsChoiceChips<String>(
              value: effectiveTag ?? '',
              onChanged: (id) => choose(order, _hand.group, id),
              semanticLabel: t.music.plazaFilterTags,
              options: [for (final tag in chips) DsChipOption(value: tag.id, label: Text(tag.name))],
            ),
          ),
        if (supported && tagGroups.isEmpty && chips.length <= 1) const SizedBox(height: DsSpace.s8),
        if (!supported)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s16, inset, DsSpace.s16),
            child: Center(
              child: DsEmptyState(icon: DsIcon(MusicView.songlists.icon), title: Text(t.music.onlineUnsupported)),
            ),
          )
        else
          Expanded(
            child: switch ((effectiveTag, hotTags, error, loading, items.isEmpty)) {
              // The tags have not named a board yet: the first page waits
              // for either tag feed to settle — the hot list or the group
              // tree, whichever the wall is still asking.
              (null, _, _, _, _) when hotTags.isLoading || tree.isLoading => const Center(child: SkeletonRows(rows: 6)),
              // Both feeds are allowed to fail loudly here: reaching this
              // wall means no tag was named, so whichever feed refused gets
              // the retry (it re-asks both, the sources they share).
              (null, _, _, _, _) when hotTags.hasError || tree.hasError => Center(
                child: DsEmptyState(
                  icon: DsIcon(MusicView.songlists.icon),
                  title: Text(t.music.onlineLoadFailed),
                  actions: [
                    DsButton(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      // Both tag sources feed this wall — the chip rail asks the
                      // hot list while the filter panel asks the group tree, so
                      // a retry that only re-asks one leaves the other stuck.
                      onPressed: () => ref
                        ..invalidate(musicOnlineHotTagsProvider)
                        ..invalidate(musicPlaylistTagGroupsProvider),
                      child: Text(t.common.retry),
                    ),
                  ],
                ),
              ),
              // A source that serves the plaza but names no tags anywhere —
              // the hot rail empty AND the category tree empty, both settled
              // — has nothing to browse. An empty wall with no word would
              // read as a broken page, so it says why instead. (A merely
              // failed hot list never gets here: the chips fall back to the
              // tree's first group above.)
              (null, _, _, _, _) => Center(
                child: DsEmptyState(icon: DsIcon(MusicView.songlists.icon), title: Text(t.music.onlineNoTags)),
              ),
              (_, _, _, true, _) || (_, _, _, false, false) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (failedIndex >= 0)
                    Padding(
                      padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s4),
                      child: Row(
                        spacing: DsSpace.s8,
                        children: [
                          Expanded(
                            child: Text(
                              t.music.onlineLoadFailed,
                              style: DsTheme.of(context).typography.caption
                                  .copyWith(color: DsTheme.colorsOf(context).textMuted),
                            ),
                          ),
                          DsButton(
                            variant: DsButtonVariant.secondary,
                            size: DsSize.sm,
                            // Only the page that failed asks again; the pages
                            // in hand stay.
                            onPressed: () {
                              final tag = effectiveTag;
                              if (tag == null) return;
                              ref.invalidate(
                                musicOnlinePlaylistsProvider((tag: tag, order: order, page: failedIndex + 1)),
                              );
                            },
                            child: Text(t.common.retry),
                          ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: MusicPlaylistGrid<MusicPlaylistInfo>(
                      // The wall's scroll offset rides the route's storage like
                      // the sibling lists, so a detail round-trip reopens in
                      // place.
                      key: PageStorageKey('music-online-plaza-$effectiveTag-$order'),
                      items: items,
                      isLoading: loading,
                      // A hole in the wall (a failed middle page) also stops
                      // the walk: appending past it would read as a short
                      // answer until the retry fills the gap back in. Two
                      // load-mores that deduped to no growth close it — a
                      // gateway that repeats its window with no count to stop
                      // it never ends otherwise.
                      hasMore:
                          failedIndex < 0 &&
                          (statedMore ?? true) &&
                          (total == 0 || items.length < total) &&
                          _stalls < 2,
                      onLoadMore: () async {
                        setState(() {
                          _stalls = items.length == _lastLoadMoreLength ? _stalls + 1 : 0;
                          _lastLoadMoreLength = items.length;
                          _hand.page += 1;
                        });
                      },
                      onRefresh: () async {
                        final tag = effectiveTag;
                        if (tag == null) {
                          ref
                            ..invalidate(musicOnlineHotTagsProvider)
                            ..invalidate(musicPlaylistTagGroupsProvider);
                          return;
                        }
                        for (var page = 1; page <= _hand.page; page++) {
                          ref.invalidate(musicOnlinePlaylistsProvider((tag: tag, order: order, page: page)));
                        }
                        setState(() {
                          _hand.page = 1;
                          // A fresh walk counts its own stagnant asks.
                          _stalls = 0;
                          _lastLoadMoreLength = -1;
                        });
                      },
                      itemBuilder: (context, playlist) =>
                          MusicPlaylistCard.online(info: playlist, onOpen: () => widget.onOpen(playlist)),
                    ),
                  ),
                ],
              ),
              (_, _, final pageError, false, true) => Center(
                child: DsEmptyState(
                  icon: DsIcon(MusicView.songlists.icon),
                  title: Text(pageError != null ? t.music.onlineLoadFailed : t.music.onlineEmpty),
                  description: pageError != null ? Text('${pageError.error}') : Text(t.music.onlineEmptyDesc),
                  actions: [
                    if (pageError != null)
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: () {
                          final tag = effectiveTag;
                          if (tag == null) return;
                          for (var page = 1; page <= _hand.page; page++) {
                            ref.invalidate(musicOnlinePlaylistsProvider((tag: tag, order: order, page: page)));
                          }
                        },
                        child: Text(t.common.retry),
                      ),
                  ],
                ),
              ),
            },
          ),
      ],
    );
  }
}

/// The online lists whose import is already running, keyed by
/// `sourceId:listId`: the detail header's import action rides unawaited, and
/// a second tap before the first resolve lands must not create two linked
/// copies of one list — ids alone can collide across sources.
final _importInFlight = <String>{};

/// One online playlist opened to its tracks: import it into the viewer's
/// own lists (LX's behaviour — the online list lands as a local one), or
/// play straight from here.
final class MusicOnlinePlaylistDetail extends ConsumerWidget {
  const MusicOnlinePlaylistDetail({required this.info, required this.onBack, super.key});

  final MusicPlaylistInfo info;
  final VoidCallback onBack;

  Future<void> _import(BuildContext context, WidgetRef ref, List<audio.MusicTrack> tracks, {String? name}) async {
    final t = context.t;
    // The header action rides unawaited; a second tap while the first fetch
    // (or its confirm dialog) is still out must not create two linked
    // copies of the same online list. The key carries the source: ids are
    // only unique within one platform.
    final controller = ref.read(musicPlaylistsProvider.notifier);
    final sourceId = ref.read(musicSourceProvider).id;
    if (!_importInFlight.add('$sourceId:${info.id}')) return;
    // A refetch that the source refuses, or a write that the store declines,
    // lands here instead of vanishing into an unawaited error — the charts
    // view's collect says why its import failed, and so does this one.
    try {
      // The reference's duplicate check: a second 收藏 of the same online
      // list offers to refresh what is already there.
      final existing = controller.findLinked(sourceId, info.id);
      if (existing != null) {
        final confirmed = await showAppDialog<bool>(
          context: context,
          builder: (context) => AppDialog(
            title: Text(t.music.playlistUpdateOnline),
            description: Text(t.music.duplicateListTip(name: existing.name)),
            actions: [
              DsButton(
                variant: DsButtonVariant.secondary,
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(t.common.cancel),
              ),
              DsButton(onPressed: () => Navigator.of(context).pop(true), child: Text(t.common.confirm)),
            ],
          ),
        );
        if (confirmed != true || !context.mounted) return;
        ref.invalidate(musicOnlinePlaylistDetailProvider(info.id));
        final (_, fresh) = await ref.read(musicOnlinePlaylistDetailProvider(info.id).future);
        final count = await controller.replaceTracks(existing.id, fresh);
        if (!context.mounted) return;
        showDsToast(
          context: context,
          title: t.music.onlineUpdatedToast(name: existing.name, count: count),
          status: DsStatus.success,
        );
        return;
      }
      // The fetched detail's name, not the entry info: a list opened by a
      // pasted link carries the raw link as its entry name, and the shelf
      // would grow a list titled with that string instead of the real name.
      final playlist = await controller.create(name ?? info.name);
      if (playlist == null) {
        // The shelf is full: silence reads as a dead verb, so the real
        // reason gets its own word (the playlist chooser's toast).
        if (context.mounted) {
          showDsToast(context: context, title: t.music.playlistLimitReached, status: DsStatus.warning);
        }
        return;
      }
      // The reference's collected list carries its origin (`source` +
      // `sourceListId`) so a later pass can pull the online list afresh.
      await controller.linkSource(playlist.id, source: sourceId, sourceListId: info.id);
      final added = await controller.addTracks(playlist.id, tracks);
      if (!context.mounted) return;
      showDsToast(
        context: context,
        title: t.music.onlineImported(name: playlist.name, count: added),
        status: added > 0 ? DsStatus.success : DsStatus.warning,
      );
    } on Object catch (failure) {
      if (context.mounted) {
        showDsToast(
          context: context,
          title: t.music.playlistImportFailed(error: '$failure'),
          status: DsStatus.danger,
        );
      }
    } finally {
      _importInFlight.remove('$sourceId:${info.id}');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    // The page's gutter, the same measure the live module's pages keep.
    final inset = PageLayoutScope.insetOf(context);
    final detail = ref.watch(musicOnlinePlaylistDetailProvider(info.id));
    final player = ref.read(musicPlayerProvider.notifier);
    // One parent subscription for the whole list; rows receive only the bool
    // they draw instead of each becoming a transport-state listener.
    final currentTrackKey = ref.watch(
      musicPlayerProvider.select((state) => state.track == null ? null : musicTrackKey(state.track!)),
    );
    final favourites = ref.watch(musicFavouritesProvider);
    final favouritesController = ref.read(musicFavouritesProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The back row the playlist details share: back and the rail's name.
        // The collect verb stands in the hero's action row, beside the play
        // pill, once the platform has answered with tracks to take.
        MusicDetailBackRow(title: t.music.songlistTabOnline, onBack: onBack),
        Expanded(
          child: detail.when(
            skipLoadingOnReload: true,
            loading: () => const MusicBrowseLoading(),
            error: (error, stackTrace) => Center(
              child: DsEmptyState(
                icon: DsIcon(MusicView.songlists.icon),
                title: Text(t.music.onlineLoadFailed),
                actions: [
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    onPressed: () => ref.invalidate(musicOnlinePlaylistDetailProvider(info.id)),
                    child: Text(t.common.retry),
                  ),
                ],
              ),
            ),
            data: (entry) {
              final (info, tracks) = entry;
              if (tracks.isEmpty) {
                return Center(
                  child: DsEmptyState(
                    icon: DsIcon(MusicView.songlists.icon),
                    title: Text(t.music.onlineEmpty),
                    description: Text(t.music.onlineEmptyDesc),
                  ),
                );
              }
              final first = tracks.firstOrNull;
              final total = tracks.fold<Duration>(Duration.zero, (sum, song) => sum + (song.duration ?? Duration.zero));
              // The author as the wall named them: a platform may answer the
              // detail with the account id behind the list, while the entry
              // the viewer opened carried the nickname.
              final entryAuthor = this.info.author.trim();
              final author = entryAuthor.isNotEmpty ? entryAuthor : info.author.trim();
              return LayoutBuilder(
                builder: (context, constraints) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Flexible(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.45),
                        child: SingleChildScrollView(
                          child: MusicDetailHero(
                            kind: t.music.kindPlaylist,
                            fallbackIcon: DsIcons.listMusic,
                            // The list's own picture leads when the platform
                            // gave it one; its first record's stands in only
                            // for a list that came without.
                            coverUri:
                                (info.cover.trim().isEmpty ? null : Uri.tryParse(info.cover.trim())) ?? first?.coverUri,
                            fallbackTitle: info.name,
                            title: info.name,
                            facts: [
                              if (author.isNotEmpty) author,
                              if (info.playCount > 0) t.music.playsCount(count: AudienceFormat.format(info.playCount)),
                              t.music.songsCount(count: tracks.length),
                              if (total > Duration.zero) musicDurationText(total),
                            ],
                            onPlayAll: () => unawaited(player.playAll(tracks)),
                            playSemanticLabel: t.music.playAll,
                            playLabel: t.music.playAll,
                            actions: [
                              DsButton(
                                variant: DsButtonVariant.secondary,
                                size: DsSize.sm,
                                leading: const DsIcon(DsIcons.shuffle, size: 16),
                                onPressed: () => unawaited(player.playAll([...tracks]..shuffle(math.Random()))),
                                child: Text(t.music.modeRandom),
                              ),
                              // The collect the chart detail has: the list
                              // lands in 我的歌单 as a linked copy, and a
                              // second press offers to refresh it.
                              DsButton(
                                variant: DsButtonVariant.secondary,
                                size: DsSize.sm,
                                leading: const DsIcon(DsIcons.plus, size: 16),
                                onPressed: () => unawaited(_import(context, ref, tracks, name: info.name)),
                                child: Text(t.music.onlineCollect),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // The band above the rows stays while they move.
                    const MusicTableBand(),
                    Expanded(
                      child: ListView.builder(
                        padding: EdgeInsets.fromLTRB(
                          inset,
                          0,
                          inset,
                          DsSpace.s24 + MediaQuery.paddingOf(context).bottom,
                        ),
                        itemCount: tracks.length,
                        itemBuilder: (context, index) {
                          final song = tracks[index];
                          return MusicSongRow(
                            track: song,
                            number: index + 1,
                            playing: currentTrackKey == musicTrackKey(song),
                            favourite: favourites.contains(song),
                            subtitle: musicTrackCredits(song),
                            onPlay: () => unawaited(player.playAll(tracks, index: index)),
                            onFavourite: () => unawaited(favouritesController.toggle(song)),
                            onAddToPlaylist: () => unawaited(showAddToPlaylistDialog(context, ref, song)),
                            onDownload: () =>
                                unawaited(downloadTrackWithToast(context, ref, song, listName: info.name)),
                            onToggleSource: () => unawaited(showToggleSourceDialog(context, ref, song)),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
