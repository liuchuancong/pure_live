import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/layouts/tv/tv_input_field.dart';
import 'package:pure_live/modules/music/browse/music_lx_browse_providers.dart';
import 'package:pure_live/modules/music/library/online_playlists/music_online_playlists.dart'
    show musicPlaylistSortLabel;
import 'package:pure_live/modules/music/playback/settings/music_playback_settings.dart'
    show musicPlaybackSettingsProvider, musicSourceDisplayName;
import 'package:pure_live/modules/music/sources/browse/music_browse_source.dart' show musicCapabilityOf;
import 'package:pure_live/modules/music/sources/models/online_playlist_models.dart'
    show MusicPlaylistInfo, MusicPlaylistPage, MusicPlaylistTag, MusicPlaylistTagGroup, OnlinePlaylists;
import 'package:pure_live/modules/music/sources/registry/music_source.dart'
    show musicAllSourcesProvider, musicSourceListProvider, musicSourceProvider;
import 'package:pure_live/modules/music/views/music_playlist_card.dart' show MusicPlaylistCard, MusicPlaylistGrid;
import 'package:pure_live/modules/music/widgets/music_actions.dart';
import 'package:pure_live/modules/music/widgets/music_detail_chrome.dart' show musicScrollableCenter;
import 'package:pure_live/modules/music/widgets/music_widgets.dart';
import 'package:pure_live/shared/network/failure_text.dart' show networkFailureText;
import 'package:pure_live/shared/shared.dart' show CardLayout, FeedWallSkeleton;
import 'package:pure_live/shared/widgets/app_dialog.dart';
import 'package:pure_live/shared/widgets/app_panel.dart';

/// The `我的歌单 / 在线歌单` tabs row shared by the songlists page.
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
            semanticLabel: t.music.songlistTabGroup,
          ),
        ),
        if (actions.isNotEmpty) Row(mainAxisSize: MainAxisSize.min, spacing: DsSpace.s4, children: actions),
      ],
    );
  }
}

/// The plaza's chosen view — source, sort, category, tag and page depth —
/// held by the songlists page so tab flips and detail round-trips keep it.
final class MusicOnlineBrowseHand {
  String? sourceId;
  String? order;
  String group = '';
  String? tag;
  int page = 1;
}

const String _moreTagsValue = '__music_more_tags__';

/// The 在线歌单 plaza browser: source selector gated to `OnlinePlaylists`
/// sources, sort menu, paste-link opener, category chips + tag chips (with an
/// 全部 tags grid panel when there are many), and a paged square-cover wall.
final class MusicOnlinePlaylistBrowse extends ConsumerStatefulWidget {
  const MusicOnlinePlaylistBrowse({
    required this.hand,
    required this.onOpen,
    this.mineCount = 0,
    this.onBackToMine,
    super.key,
  });

  final MusicOnlineBrowseHand hand;
  final ValueChanged<MusicPlaylistInfo> onOpen;
  final int mineCount;
  final VoidCallback? onBackToMine;

  @override
  ConsumerState<MusicOnlinePlaylistBrowse> createState() => MusicOnlinePlaylistBrowseState();
}

final class MusicOnlinePlaylistBrowseState extends ConsumerState<MusicOnlinePlaylistBrowse> {
  int _stalls = 0;
  int _lastLoadMoreLength = -1;

  MusicOnlineBrowseHand get _hand => widget.hand;

  Future<void> _openByLink() async {
    final t = context.t;
    final field = TextEditingController();
    final opened = await showAppDialog<String>(
      context: context,
      builder: (dialogContext) => AppDialog(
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
              child: Text(t.music.openPlaylistTip, style: DsTheme.of(context).typography.caption),
            ),
          ],
        ),
        actions: [
          DsButton(
            variant: DsButtonVariant.secondary,
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(t.common.cancel),
          ),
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
    field.dispose();
    final target = opened?.trim();
    if (target == null || target.isEmpty || !mounted) return;
    // Parent pushes detail route on the same sourceId.
    widget.onOpen(MusicPlaylistInfo(id: target, name: target, cover: '', author: '', trackCount: 0));
  }

  void _chooseSource(String sourceId) {
    setState(() {
      _hand
        ..sourceId = sourceId
        ..order = null
        ..group = ''
        ..tag = null
        ..page = 1;
      _stalls = 0;
      _lastLoadMoreLength = -1;
    });
  }

  Future<void> _showAllTagsPanel(List<MusicPlaylistTag> chips, String currentTag, String order) async {
    final t = context.t;
    final groupAtOpen = _hand.group;
    await showAppPanel<void>(
      context: context,
      builder: (panelContext) => AppPanel(
        title: Text(t.music.plazaFilterTags),
        child: Wrap(
          spacing: DsSpace.s8,
          runSpacing: DsSpace.s8,
          children: [
            for (final tag in chips)
              DsChip(
                label: Text(tag.name),
                selected: tag.id == currentTag,
                onChanged: (_) {
                  Navigator.of(panelContext).pop();
                  choose(order, groupAtOpen, tag.id);
                },
              ),
          ],
        ),
      ),
    );
  }

  void choose(String order, String group, String? tag) {
    setState(() {
      _hand
        ..order = order
        ..group = group
        ..tag = tag
        ..page = 1;
      _stalls = 0;
      _lastLoadMoreLength = -1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final sources = ref.watch(musicSourceListProvider);
    final allSources = ref.watch(musicAllSourcesProvider);
    final defaultSourceId = ref.watch(musicSourceProvider.select((s) => s.id));
    final plazaSources = musicPlazaSources(sources);
    final rawSourceId = _hand.sourceId ?? defaultSourceId;
    final sourceId = musicSourceHasPlaza(sources, rawSourceId)
        ? rawSourceId
        : (plazaSources.firstOrNull?.id ?? rawSourceId);
    final matchedSource = [
      for (final s in [...sources, ...allSources])
        if (s.id == sourceId) s,
    ].firstOrNull;
    final plaza = matchedSource == null ? null : musicCapabilityOf<OnlinePlaylists>(matchedSource);
    final supported = plaza != null;
    final sorts = plaza?.sorts ?? const [];
    final validOrder = sorts.any((s) => s.id == _hand.order) ? _hand.order! : (sorts.firstOrNull?.id ?? '');

    final hotTags = ref.watch(musicPlazaHotTagsForProvider(sourceId));
    final tree = ref.watch(musicPlazaTagGroupsForProvider(sourceId));
    final tagGroups = tree.value ?? const <MusicPlaylistTagGroup>[];
    final hotValues = [
      for (final tag in hotTags.value ?? const <MusicPlaylistTag>[])
        if (tag.name.trim().isNotEmpty && tag.id.isNotEmpty) tag,
    ];
    final groupNames = {for (final g in tagGroups) g.name};
    final effectiveGroup = groupNames.contains(_hand.group) ? _hand.group : '';
    final chips = effectiveGroup.isEmpty
        ? (hotValues.isNotEmpty ? hotValues : tagGroups.firstOrNull?.tags ?? const <MusicPlaylistTag>[])
        : tagGroups.where((group) => group.name == effectiveGroup).firstOrNull?.tags ?? const <MusicPlaylistTag>[];
    final chipIds = {for (final tag in chips) tag.id};
    final effectiveTag = _hand.tag != null && chipIds.contains(_hand.tag) ? _hand.tag : chips.firstOrNull?.id;

    final pages = <AsyncValue<MusicPlaylistPage>>[
      if (supported && effectiveTag != null)
        for (var page = 1; page <= _hand.page; page++)
          ref.watch(musicPlazaPageForProvider((sourceId: sourceId, tag: effectiveTag, order: validOrder, page: page))),
    ];
    final seen = <String>{};
    final items = <MusicPlaylistInfo>[
      for (final page in pages)
        for (final info in page.value?.items ?? const <MusicPlaylistInfo>[])
          if (seen.add(info.id)) info,
    ];
    final loading = pages.any((page) => page.isLoading);
    final total = pages.lastOrNull?.value?.total ?? 0;
    final statedMore = pages.lastOrNull?.value?.hasMore;
    final failedIndex = pages.indexWhere((page) => page.hasError);
    final pageError = pages.where((page) => page.hasError).firstOrNull?.error;

    void chooseLocal(String order, String group, String? tag) => choose(order, group, tag);

    final settings = ref.watch(musicPlaybackSettingsProvider);
    final plazaLabels = {
      for (final s in plazaSources) s.id: musicSourceDisplayName(t, settings.sourceNameType, s.id, s.name),
    };
    final sourceMenu = DsMenuAnchor(
      semanticLabel: t.music.searchSourceMenu,
      items: [
        for (final s in plazaSources)
          DsMenuItem(
            label: Text(plazaLabels[s.id] ?? s.name),
            trailing: s.id == sourceId ? const DsIcon(DsIcons.check, size: 14) : null,
            onPressed: () => _chooseSource(s.id),
          ),
      ],
      builder: (context, menu, _) {
        final label = plazaLabels[sourceId] ?? sourceId;
        return DsButton(
          variant: DsButtonVariant.secondary,
          size: DsSize.sm,
          semanticLabel: t.music.searchSourceMenu,
          onPressed: menu.toggle,
          trailing: const DsIcon(DsIcons.chevronDown, size: 14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 96),
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        );
      },
    );

    final sortsMenu = sorts.length > 1
        ? DsMenuAnchor(
            semanticLabel: t.music.plazaFilterSorts,
            align: DsAlign.end,
            items: [
              for (final sort in sorts)
                DsMenuItem(
                  label: Text(musicPlaylistSortLabel(t, sort)),
                  trailing: sort.id == validOrder ? const DsIcon(DsIcons.check, size: 14) : null,
                  onPressed: () => chooseLocal(sort.id, effectiveGroup, _hand.tag),
                ),
            ],
            builder: (context, controller, _) => DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticLabel:
                  '${t.music.plazaFilterSorts} · ${musicPlaylistSortLabel(t, sorts.firstWhere((s) => s.id == validOrder, orElse: () => sorts.first))}',
              onPressed: controller.toggle,
              icon: const DsIcon(DsIcons.arrowUpDown, size: 16),
            ),
          )
        : const SizedBox.shrink();

    final openLinkButton = DsButton.icon(
      variant: DsButtonVariant.ghost,
      size: DsSize.sm,
      semanticLabel: t.music.openPlaylistTitle,
      onPressed: supported ? () => unawaited(_openByLink()) : null,
      icon: const DsIcon(DsIcons.link, size: 16),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s4),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              sourceMenu,
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: DsSpace.s4,
                    children: [sortsMenu, openLinkButton],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (supported && tagGroups.isNotEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, 0),
            child: DsChoiceChips<String>(
              value: effectiveGroup,
              onChanged: (name) => chooseLocal(validOrder, name, null),
              semanticLabel: t.music.plazaFilterGroups,
              options: [
                DsChipOption(value: '', label: Text(t.music.playlistHotTags)),
                for (final tagGroup in tagGroups) DsChipOption(value: tagGroup.name, label: Text(tagGroup.name)),
              ],
            ),
          ),
        if (supported && chips.length > 1)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s8),
            child: chips.length <= 8
                ? DsChoiceChips<String>(
                    value: effectiveTag ?? '',
                    onChanged: (id) => chooseLocal(validOrder, effectiveGroup, id),
                    semanticLabel: t.music.plazaFilterTags,
                    options: [for (final tag in chips) DsChipOption(value: tag.id, label: Text(tag.name))],
                  )
                : DsChoiceChips<String>(
                    value:
                        chips.any((tag) => tag.id == effectiveTag) && chips.take(7).any((tag) => tag.id == effectiveTag)
                        ? effectiveTag ?? ''
                        : (chips.firstOrNull?.id ?? ''),
                    onChanged: (id) {
                      if (id == _moreTagsValue) {
                        unawaited(_showAllTagsPanel(chips, effectiveTag ?? '', validOrder));
                        return;
                      }
                      chooseLocal(validOrder, effectiveGroup, id);
                    },
                    semanticLabel: t.music.plazaFilterTags,
                    options: [
                      for (final tag in chips.take(7)) DsChipOption(value: tag.id, label: Text(tag.name)),
                      DsChipOption(value: _moreTagsValue, label: Text(t.common.more)),
                    ],
                  ),
          ),
        if (supported && chips.length <= 1) const SizedBox(height: DsSpace.s8),
        if (!supported)
          Expanded(
            child: musicScrollableCenter(
              DsEmptyState(
                icon: const DsIcon(DsIcons.listMusic),
                title: Text(t.music.onlineUnsupported),
                actions: [
                  for (final s in plazaSources.take(5))
                    DsButton(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      onPressed: () => _chooseSource(s.id),
                      child: Text(t.music.switchToSource(name: s.name)),
                    ),
                ],
              ),
            ),
          )
        else
          Expanded(
            child: switch ((effectiveTag, hotTags, failedIndex, loading, items.isEmpty)) {
              (null, _, _, _, _) when hotTags.isLoading || tree.isLoading => const Padding(
                padding: EdgeInsets.all(DsSpace.s16),
                child: FeedWallSkeleton(layout: CardLayout.grid),
              ),
              (null, _, _, _, _) when hotTags.hasError || tree.hasError => musicScrollableCenter(
                DsEmptyState(
                  icon: const DsIcon(DsIcons.listMusic),
                  title: Text(t.music.onlineLoadFailed),
                  description: Text(
                    networkFailureText(hotTags.hasError ? (hotTags.error ?? 'error') : (tree.error ?? 'error')),
                  ),
                  actions: [
                    DsButton(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      onPressed: () => ref
                        ..invalidate(musicPlazaHotTagsForProvider(sourceId))
                        ..invalidate(musicPlazaTagGroupsForProvider(sourceId)),
                      child: Text(t.common.retry),
                    ),
                  ],
                ),
              ),
              (null, _, _, _, _) => musicScrollableCenter(
                DsEmptyState(icon: const DsIcon(DsIcons.listMusic), title: Text(t.music.onlineNoTags)),
              ),
              (_, _, _, true, _) || (_, _, _, false, false) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (failedIndex >= 0)
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: inset, vertical: DsSpace.s4),
                      child: Row(
                        spacing: DsSpace.s8,
                        children: [
                          Expanded(
                            child: Text(
                              t.music.onlineLoadFailed,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: DsTheme.of(context).typography.caption
                                  .copyWith(color: DsTheme.colorsOf(context).textMuted),
                            ),
                          ),
                          DsButton(
                            variant: DsButtonVariant.secondary,
                            size: DsSize.sm,
                            onPressed: () {
                              final tag = effectiveTag;
                              if (tag == null) return;
                              ref.invalidate(
                                musicPlazaPageForProvider((
                                  sourceId: sourceId,
                                  tag: tag,
                                  order: validOrder,
                                  page: failedIndex + 1,
                                )),
                              );
                            },
                            child: Text(t.common.retry),
                          ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: MusicPlaylistGrid<MusicPlaylistInfo>(
                      key: PageStorageKey('music-online-plaza-$sourceId-$effectiveTag-$validOrder'),
                      items: items,
                      isLoading: loading,
                      hasMore:
                          failedIndex < 0 &&
                          (statedMore ?? true) &&
                          (total == 0 || items.length < total) &&
                          _stalls < 2,
                      padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s24),
                      onLoadMore: () async {
                        setState(() {
                          _stalls = items.length == _lastLoadMoreLength ? _stalls + 1 : 0;
                          _lastLoadMoreLength = items.length;
                          _hand.page += 1;
                        });
                      },
                      onRefresh: () async {
                        ref
                          ..invalidate(musicPlazaHotTagsForProvider(sourceId))
                          ..invalidate(musicPlazaTagGroupsForProvider(sourceId));
                        final tag = effectiveTag;
                        if (tag != null) {
                          for (var page = 1; page <= _hand.page; page++) {
                            ref.invalidate(
                              musicPlazaPageForProvider((sourceId: sourceId, tag: tag, order: validOrder, page: page)),
                            );
                          }
                        }
                        setState(() {
                          _hand.page = 1;
                          _stalls = 0;
                          _lastLoadMoreLength = -1;
                        });
                      },
                      itemBuilder: (context, playlist) => MusicPlaylistCard.online(
                        info: playlist,
                        onOpen: () => widget.onOpen(playlist),
                        onPlay: () => unawaited(
                          playOnlinePlaylistById(context, ref, sourceId: sourceId, playlistId: playlist.id),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              (_, _, _, false, true) => musicScrollableCenter(
                DsEmptyState(
                  icon: const DsIcon(DsIcons.listMusic),
                  title: Text(pageError != null ? t.music.onlineLoadFailed : t.music.onlineEmpty),
                  description: Text(pageError != null ? networkFailureText(pageError) : t.music.onlineEmptyDesc),
                  actions: [
                    if (pageError != null)
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: () {
                          final tag = effectiveTag;
                          if (tag == null) return;
                          for (var page = 1; page <= _hand.page; page++) {
                            ref.invalidate(
                              musicPlazaPageForProvider((sourceId: sourceId, tag: tag, order: validOrder, page: page)),
                            );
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
