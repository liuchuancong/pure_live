import 'dart:async' show Timer, scheduleMicrotask, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_iptv/live_iptv.dart';
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:media_core/media_core.dart' show PresentationMode;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/iptv/browse/iptv_browse_settings.dart'
    show IptvChannelOrder, iptvBrowseSettingsProvider;
import 'package:pure_live/modules/iptv/channel_selection/iptv_channel_selection.dart';
import 'package:pure_live/modules/iptv/epg/iptv_epg_controller.dart';
import 'package:pure_live/modules/iptv/library/iptv_controller.dart';
import 'package:pure_live/modules/iptv/now_playing/iptv_now_playing.dart' show iptvNowPlayingProvider;
import 'package:pure_live/modules/iptv/pages/iptv_play_page.dart' show IptvPlayPage;
import 'package:pure_live/modules/iptv/reminders/iptv_reminders.dart' show iptvRemindersProvider;
import 'package:pure_live/modules/iptv/sources/iptv_sources_controller.dart';
import 'package:pure_live/modules/iptv/views/iptv_channel_preview.dart';
import 'package:pure_live/modules/iptv/views/iptv_group_rail.dart';
import 'package:pure_live/modules/iptv/views/iptv_guide_panel.dart' show showIptvGuide;
import 'package:pure_live/modules/iptv/views/iptv_import_dialog.dart';
import 'package:pure_live/modules/iptv/views/iptv_panels.dart';
import 'package:pure_live/shared/shared.dart';

/// How often the page re-reads "what is on now": a programme that started
/// on the minute should not wait for the viewer to reopen the page.
const Duration _slotRefreshInterval = Duration(minutes: 1);

/// The channel scope strip's shape: the module's content-tabs measure — 44
/// tall, flush with the line that holds it, and no hairline under the row —
/// the same shape the music module's feed tabs wear, against the kit's own
/// defaults (46 tall over a border-coloured rule) that would contradict it.
const DsTabsStyle _iptvScopeTabsStyle = DsTabsStyle(
  height: 44,
  padding: EdgeInsets.zero,
  dividerColor: Color(0x00000000),
);

/// The IPTV module's entry page: the channel browser, one list.
///
/// The page's whole chrome is the two source pickers at its top-left — the
/// playlist the channel list reads, and the guide its programme line reads —
/// with the import and sync verbs folded into their menus. The channels
/// themselves are the reference's two panes: the library's groups down the
/// first column, and the channels of the open group as a resource table —
/// logo, group, what is on now with its progress, the favourite heart and
/// the player action. A window too narrow for the column keeps the same
/// group list behind one line over the table, and the table itself stacks
/// its rows instead of scrolling sideways.
final class IptvPage extends ConsumerStatefulWidget {
  /// The IPTV module's channels page.
  const IptvPage({super.key});

  @override
  ConsumerState<IptvPage> createState() => _IptvPageState();
}

final class _IptvPageState extends ConsumerState<IptvPage> {
  Timer? _slotRefresh;
  final TextEditingController _channelSearch = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    // The toolbar's word lands in the channel search in place. The listener
    // catches a word handed while the page is showing; the post-frame take
    // catches one handed as the page arrives.
    ref.listenManual(iptvSearchHandoffProvider, (_, _) => _takeHandoff());
    WidgetsBinding.instance.addPostFrameCallback((_) => _takeHandoff());
    _slotRefresh = Timer.periodic(_slotRefreshInterval, (_) {
      // A tick queued as the page leaves must not reach a defunct ref.
      if (!mounted) return;
      ref.read(iptvChannelsProvider.notifier).refreshSlots();
    });
  }

  /// Moves the handed word into the channel search: the field reads it and
  /// the channels controller narrows to it.
  void _takeHandoff() {
    // Same rule as the periodic tick above: a post-frame callback queued as
    // the page leaves must not reach a defunct ref.
    if (!mounted) return;
    final word = ref.read(iptvSearchHandoffProvider.notifier).take();
    if (word == null || word.isEmpty) return;
    _channelSearch.value = TextEditingValue(
      text: word,
      selection: TextSelection.collapsed(offset: word.length),
    );
    ref.read(iptvChannelsProvider.notifier).setQuery(word);
  }

  @override
  void dispose() {
    _slotRefresh?.cancel();
    _channelSearch.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  /// The reference's Ctrl+F: the toolbar's search field takes the keyboard.
  void _focusSearch() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocus.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    // Reading the reminders here arms the module's stored ones: the timer
    // lives in the controller, and a reminder set before a restart has no
    // other reason to bring it back.
    ref.watch(iptvRemindersProvider);
    final libraryAsync = ref.watch(iptvLibraryProvider);
    final library = libraryAsync.value;
    if (libraryAsync.isLoading && library == null) {
      // The waiting face keeps the page's own gutter, as the channel
      // skeleton below does — a fixed 16 sat inside the loaded rows' inset
      // on a wide window.
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: PageLayoutScope.insetOf(context), vertical: DsSpace.s16),
        child: const SkeletonRows(),
      );
    }
    if (libraryAsync.hasError && library == null) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.cloudOff),
          title: Text(t.iptv.openFailed),
          description: Text(t.iptv.openFailedDescription),
          actions: [DsButton(onPressed: () => ref.invalidate(iptvLibraryProvider), child: Text(t.common.retry))],
        ),
      );
    }
    final channels = ref.watch(iptvChannelsProvider);
    final sources = ref.watch(iptvSourcesProvider);
    final epg = ref.watch(iptvEpgProvider);
    final blocked = sources.importing || epg.importing || sources.syncAll != null || !sources.ready || !epg.ready;
    void importPlaylist() => unawaited(runIptvPlaylistImport(context));
    final hasRemote = sources.playlists.any(iptvPlaylistIsRemote) || epg.sources.any((source) => source.isRemote);
    final canSyncAll = hasRemote && !blocked && sources.busy.isEmpty && epg.busy.isEmpty;
    return CallbackShortcuts(
      bindings: <SingleActivator, VoidCallback>{
        // The reference's page shortcuts: the page's own refresh is the
        // shared sync-all, F lands in the channel search, O opens the
        // playlist import.
        if (canSyncAll)
          const SingleActivator(LogicalKeyboardKey.keyR, control: true): () =>
              unawaited(syncAllIptvSources(context, ref)),
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): _focusSearch,
        if (!blocked) const SingleActivator(LogicalKeyboardKey.keyO, control: true): importPlaylist,
      },
      child: Focus(
        autofocus: true,
        child: _ChannelsView(channels: channels, search: _channelSearch, searchFocus: _searchFocus),
      ),
    );
  }
}

/// The channel surface: the library's groups down a first column (behind one
/// entry where the window has no room for a column), and over the open
/// group's channels a resource table — the scope and a name search above it.
/// The table fills the pane and pages in as it nears its end.
final class _ChannelsView extends ConsumerStatefulWidget {
  const _ChannelsView({required this.channels, required this.search, required this.searchFocus});

  final IptvChannelsState channels;
  final TextEditingController search;

  /// The page's Ctrl+F lands here: the search field's focus stop, owned by
  /// the page so the shortcut can take the keyboard.
  final FocusNode searchFocus;

  @override
  ConsumerState<_ChannelsView> createState() => _ChannelsViewState();
}

final class _ChannelsViewState extends ConsumerState<_ChannelsView> {
  final ScrollController _scroll = ScrollController();
  final GlobalKey _playerKey = GlobalKey();
  final FocusNode _channelListFocus = FocusNode(debugLabel: 'iptv-channels');
  late final IptvChannelSelectionController _selection;

  @override
  void initState() {
    super.initState();
    _selection = ref.read(iptvChannelSelectionProvider.notifier);
    _scroll.addListener(_loadMoreNearEnd);
    ref.listenManual(iptvNowPlayingProvider, (_, channelId) {
      if (channelId == null || !mounted) return;
      if (ref.read(iptvLibraryProvider).value?.channelById(channelId) == null) return;
      // A channel this browser already points at needs no re-selection — and
      // one playing in the embedded pane must not have its play ask demoted
      // by its own on-air mark: the stream reaching playing is what fired
      // this follow, so the demotion would swap the live player for the
      // quiet door about a second in, every time.
      if (ref.read(iptvChannelSelectionProvider).channelId == channelId) return;
      _selection.select(channelId);
    });
    ref.listenManual(iptvLibraryProvider, (_, library) {
      if (!library.hasValue) return;
      final value = library.value;
      _selection.clearIfMissing((id) => value?.channelById(id) != null);
    });
  }

  @override
  void dispose() {
    if (_selection.playRequested()) scheduleMicrotask(_selection.clearPlayRequest);
    _scroll
      ..removeListener(_loadMoreNearEnd)
      ..dispose();
    _channelListFocus.dispose();
    super.dispose();
  }

  /// Back from the embedded player returns the keyboard to its channel list.
  void _restoreChannelFocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _channelListFocus.requestFocus();
    });
  }

  void _loadMoreNearEnd() {
    if (!mounted || !_scroll.hasClients || _scroll.position.extentAfter >= 600) return;
    unawaited(ref.read(iptvChannelsProvider.notifier).loadMore());
  }

  /// A page smaller than the window leaves no scroll to invite the next
  /// one: reveal another page after the frame, until the viewport fills or
  /// the list ends. Its own rebuild schedules the next check.
  void _fillViewport() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients || _scroll.position.maxScrollExtent > 0) return;
      final channels = ref.read(iptvChannelsProvider);
      if (channels.loadingMore || channels.shown >= channels.channels.length) return;
      unawaited(ref.read(iptvChannelsProvider.notifier).loadMore());
    });
  }

  void _open(IptvChannel channel, {EpgProgramme? catchup}) {
    unawaited(
      context.push(
        RouteNames.iptvPlay.replaceFirst(':channelId', channel.id),
        extra: (channel: channel, catchupProgramme: catchup, startAt: null),
      ),
    );
  }

  Future<void> _showGuide(IptvChannel channel) => showIptvGuide(
    context,
    channel: channel,
    catchup: null,
    onCatchup: (programme) async => _open(channel, catchup: programme),
    onBackToLive: () async => _open(channel),
  );

  /// Opens [group] (null for every channel at once) on the browser's own
  /// state, so the column, the entry and the table all follow one choice.
  void _selectGroup(String? group) => ref.read(iptvChannelsProvider.notifier).selectGroup(group);

  /// The group half of the browser's state, in the shape the module's group
  /// column and its entry read.
  IptvGroupFilter get _groupFilter {
    final channels = widget.channels;
    return (
      groups: channels.groups,
      groupCounts: channels.groupCounts,
      totalCount: channels.totalCount,
      selectedGroup: channels.selectedGroup,
    );
  }

  /// The three-pane's third column: the module's own player, embedded — a
  /// selection plays here, in place; nothing selected yet is a quiet door,
  /// not an error.
  Widget _embeddedPane() {
    final selection = ref.watch(iptvChannelSelectionProvider);
    final id = selection.channelId;
    final channel = id == null ? null : ref.watch(iptvLibraryProvider).value?.channelById(id);
    // A selection without the play ask is a link from another surface (the
    // now-playing follow), not a playback here: mounting the player with
    // autoPlay off would idle in a spinner that never ends, reading as stuck
    // loading. The pane stays the quiet door instead, pointed at the linked
    // channel when there is one.
    final quickTarget = channel ?? widget.channels.channels.firstOrNull;
    if (channel == null || !selection.play) {
      return _PlayerIdle(
        broken: channel == null && id != null,
        onQuickPlay: quickTarget == null
            ? null
            : () => ref.read(iptvChannelSelectionProvider.notifier).select(quickTarget.id, play: true),
      );
    }
    return IptvPlayPage(
      key: _playerKey,
      channelId: channel.id,
      channel: channel,
      autoPlay: selection.play,
      embedded: true,
      onEmbeddedLeave: _restoreChannelFocus,
    );
  }

  @override
  Widget build(BuildContext context) {
    final presentation = ref.watch(roomPresentationProvider);
    // A picture-in-picture window is a player window: the list and the
    // shell's frames leave, the embedded player fills it, and leaving the
    // compact window brings this very page back — nothing was pushed on top
    // of it.
    final fullscreen =
        presentation == PresentationMode.fullscreen ||
        presentation == PresentationMode.windowFullscreen ||
        presentation == PresentationMode.pip;
    final channels = widget.channels;
    if (!channels.ready && !fullscreen) {
      // The waiting face keeps the page's own gutter — a fixed 16 left the
      // skeleton proud of the loaded rows beside it on a wide window.
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: PageLayoutScope.insetOf(context), vertical: DsSpace.s16),
        child: const SkeletonRows(),
      );
    }
    if (channels.libraryCount == 0 && !fullscreen) {
      return const _StartView();
    }
    _fillViewport();
    final filter = _groupFilter;
    final onAir = ref.watch(iptvNowPlayingProvider);
    // The embedded player is the wide window's preview pane; the switch
    // takes it away and hands every pick to the play page's route. An
    // embedded player already owning the window (fullscreen, PiP) keeps
    // its pane — the switch is about the browsing shape, not about
    // evicting a picture the viewer put up.
    final embeddedPreview = ref.watch(iptvBrowseSettingsProvider.select((settings) => settings.embeddedPreview));
    final t = context.t;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // Keep the embedded video dominant: fold groups into the channel pane
        // until the workspace has enough width for groups + channels + a wide
        // cinema stage side by side.
        final hasGroups = channels.groups.length > 1;
        final rail = hasGroups && width >= 1080;
        final inset = PageLayoutScope.insetOf(context);
        final panel = IptvTablePanel(
          fill: true,
          toolbar: _ChannelsToolbar(
            channels: channels,
            search: widget.search,
            searchFocus: widget.searchFocus,
            // The compact panel's groups chip rides the search's line; the
            // three-pane's side column stacks its own below the search.
            groupsEntry: hasGroups ? IptvGroupEntry(filter: filter, onSelect: _selectGroup) : null,
          ),
          child: _ChannelsList(
            channels: channels,
            scrollController: _scroll,
            // The stacked list carries the pane's own focus node: whichever
            // list the window shows answers the same keyboard walk.
            focusNode: _channelListFocus,
            selected: onAir,
            onOpen: _open,
            onOpenGuide: _showGuide,
          ),
        );
        // Keep the embedded IptvPlayPage inside the exact same LayoutBuilder +
        // Row slot across normal <-> fullscreen/picture-in-picture transitions
        // so Flutter never disposes/re-creates IptvPlayPage or restarts the
        // stream. The side panes keep their places and are only hidden: a
        // removed child would shift the player to another index, and a compact
        // window that re-created the page re-opened the channel from zero.
        // A real stage needs a real window: the three-pane only spans the
        // widths where groups + channels + a wide picture fit side by side
        // (the rail's own threshold). Below it the page is the list alone
        // and a pick rides the play page's route — a half window with an
        // empty pane beside the list read as a filler block.
        final embeds = width >= 1080;
        final showEmbedded = fullscreen || (embeds && embeddedPreview);
        return Padding(
          padding: fullscreen ? EdgeInsets.zero : EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: fullscreen ? 0 : DsSpace.s8,
            children: [
              // The page's own head, the modules' shared 44px line: the page
              // names itself and reads the facts beside it — the channel count
              // the list shows now (a filter narrows it with the list) and the
              // group count beside it while there is more than one. The
              // source pickers keep their own row under it; the verbs stay
              // with the toolbar they act on.
              Offstage(
                offstage: fullscreen,
                child: ModulePageHead(
                  title: t.iptv.channelsTitle,
                  description: [
                    t.iptv.channelCount(count: channels.shown),
                    if (hasGroups) t.iptv.groupCount(count: channels.groups.length),
                  ].join('  ·  '),
                ),
              ),
              Offstage(
                offstage: fullscreen,
                child: const Align(alignment: AlignmentDirectional.centerStart, child: _IptvSourcePickers()),
              ),
              Expanded(
                child: showEmbedded
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: fullscreen ? 0 : DsSpace.s12,
                        children: [
                          if (rail)
                            Offstage(
                              offstage: fullscreen,
                              child: IptvGroupsColumn(filter: filter, onSelect: _selectGroup),
                            ),
                          SizedBox(
                            width: fullscreen ? 0 : (width >= 1160 ? 300.0 : 268.0),
                            child: Offstage(
                              offstage: fullscreen,
                              child: _ChannelListPane(
                                channels: channels,
                                slots: channels.slots,
                                search: widget.search,
                                searchFocus: widget.searchFocus,
                                scrollController: _scroll,
                                listFocus: _channelListFocus,
                                selected: onAir,
                                showGroupEntry: hasGroups && !rail,
                                filter: filter,
                                onSelectGroup: _selectGroup,
                                onOpenGuide: _showGuide,
                                onSelect: (channel) => embeddedPreview
                                    ? ref.read(iptvChannelSelectionProvider.notifier).select(channel.id, play: true)
                                    : _open(channel),
                                onToggleFavourite: (channel) =>
                                    unawaited(ref.read(iptvChannelsProvider.notifier).toggleFavorite(channel.id)),
                              ),
                            ),
                          ),
                          Expanded(child: _embeddedPane()),
                        ],
                      )
                    : panel,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The channel list pane's head row: the scope tabs and the name search.
/// The playlist picker and the sync verbs live in the page's top-left source
/// row; this line is the list's own two controls and nothing else.
final class _ChannelsToolbar extends ConsumerWidget {
  const _ChannelsToolbar({required this.channels, required this.search, required this.searchFocus, this.groupsEntry});

  final IptvChannelsState channels;
  final TextEditingController search;

  /// The search field's focus stop, owned by the page (its Ctrl+F names it).
  final FocusNode searchFocus;

  /// The groups chip, when the library holds groups: it trails the search
  /// instead of hanging alone under it. The pane's own 268px column keeps
  /// its vertical stack and passes none.
  final Widget? groupsEntry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final scope = _ScopeSegments(scope: channels.scope);
    // The list's order: the library's ranking or the alphabet — a menu,
    // the same two choices a settings pane would carry, said beside the
    // list they act on.
    final order = ref.watch(iptvBrowseSettingsProvider.select((settings) => settings.order));
    final orderButton = DsMenuAnchor(
      semanticLabel: t.iptv.sort,
      items: [
        DsMenuItem(
          checked: order == IptvChannelOrder.defaultOrder,
          label: Text(t.iptv.sortDefault),
          onPressed: () => ref.read(iptvBrowseSettingsProvider.notifier).setOrder(value: IptvChannelOrder.defaultOrder),
        ),
        DsMenuItem(
          checked: order == IptvChannelOrder.name,
          label: Text(t.iptv.sortByName),
          onPressed: () => ref.read(iptvBrowseSettingsProvider.notifier).setOrder(value: IptvChannelOrder.name),
        ),
      ],
      builder: (context, menuController, _) => DsButton(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: t.iptv.sort,
        leading: const DsIcon(DsIcons.arrowDownUp, size: 14),
        onPressed: menuController.toggle,
        child: Text(order == IptvChannelOrder.name ? t.iptv.sortByName : t.iptv.sortDefault),
      ),
    );
    // A TV build reads the field as text until OK: a live search field would
    // eat the remote's arrows for caret moves. The other form factors keep
    // the search field's own shape — its magnifier and clear — the sources
    // page's same swap; the bare text field read as a filter box, not a
    // search.
    final field = ref.watch(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv
        ? TvInputField(
            controller: search,
            focusNode: searchFocus,
            placeholder: t.iptv.searchChannels,
            semanticLabel: t.iptv.searchChannels,
            onChanged: (value) => ref.read(iptvChannelsProvider.notifier).setQuery(value),
          )
        : DsSearchField(
            controller: search,
            focusNode: searchFocus,
            placeholder: t.iptv.searchChannels,
            semanticLabel: t.iptv.searchChannels,
            onChanged: (value) => ref.read(iptvChannelsProvider.notifier).setQuery(value),
          );
    return LayoutBuilder(
      builder: (context, constraints) {
        // Large accessibility text makes the three intrinsic segments exceed
        // the row even where the width fits: the vod personal and hongguo
        // download toolbars stack on the same guard.
        final stacked =
            LiveWindow.stacksToolbar(constraints.maxWidth) || AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;
        if (!stacked) {
          return Row(
            spacing: DsSpace.s12,
            children: [
              scope,
              const Spacer(),
              if (groupsEntry == null)
                SizedBox(width: 200, child: field)
              else ...[
                // The search caps at 200 and the groups chip keeps the
                // line's end; a loose Flexible is what makes the cap real —
                // a tight Expanded would enforce the full leftover width
                // over it, and a hard SizedBox would fight the chip on the
                // narrow end of the band.
                Flexible(
                  child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 200), child: field),
                ),
                groupsEntry!,
              ],
              // The order closes the line, beside the field it orders — not
              // beside the tabs, where it read as a third tab.
              orderButton,
            ],
          );
        }
        // The chip and the order are the secondary filters. Where the line
        // cannot hold them beside a usable field — the chip runs to its own
        // cap and the order to its label's width — the field keeps the line
        // (the list's primary filter) and the two share the next, the chip
        // bending first. On one line the chip pinned the field to a sliver
        // on a phone, and a long group name at its cap striped the row.
        final sharesLine = constraints.maxWidth >= LiveWindow.table;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            // The scope alone on its line, the way a tab row reads; the
            // list's controls (the search and the order) share the line
            // under it. The order button used to ride the tabs' end, where
            // it read as a third tab and sat off their baseline.
            scope,
            if (sharesLine)
              // The search and the groups chip share the second line: two
              // filters of the same list, not two stray rows. The order
              // closes the line, beside the field it orders.
              Row(
                spacing: DsSpace.s8,
                children: [
                  Expanded(child: field),
                  if (groupsEntry case final entry?) Flexible(child: entry),
                  orderButton,
                ],
              )
            else ...[
              field,
              Row(
                spacing: DsSpace.s8,
                children: [
                  if (groupsEntry case final entry?) Flexible(child: entry),
                  orderButton,
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

/// The page's top-left corner, its whole chrome: the playlist the channel
/// list reads and the guide its programme line reads — one menu each, with
/// the import verb (and the shared sync-all, on the playlist's menu) folded
/// under the same press. The page head they replace counted what the library
/// held; these name what it is open on, and the active picks travel with the
/// list.
final class _IptvSourcePickers extends ConsumerWidget {
  const _IptvSourcePickers();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final channels = ref.watch(iptvChannelsProvider);
    final sources = ref.watch(iptvSourcesProvider);
    final epg = ref.watch(iptvEpgProvider);
    final blocked = sources.importing || epg.importing || sources.syncAll != null || !sources.ready || !epg.ready;
    final hasRemote = sources.playlists.any(iptvPlaylistIsRemote) || epg.sources.any((source) => source.isRemote);
    final canSyncAll = hasRemote && !blocked && sources.busy.isEmpty && epg.busy.isEmpty;

    void importPlaylist() => unawaited(runIptvPlaylistImport(context));
    void importGuide() => unawaited(runIptvGuideImport(context));

    // The open source's own name on the button; a list of one still picks
    // (a second import arrives under the first), so the menu never folds
    // away.
    var playlist = t.iptv.sourceAll;
    for (final source in sources.playlists) {
      if (source.id == channels.playlistId) playlist = source.name;
    }
    var guide = t.iptv.guideTitle;
    for (final source in epg.sources) {
      if (source.id == epg.activeId) guide = source.name;
    }
    final playlistPicker = IptvPlaylistMenu(
      playlists: sources.playlists,
      activeId: channels.playlistId,
      currentLabel: playlist,
      loading: sources.syncAll != null,
      onSelect: (id) => ref.read(iptvChannelsProvider.notifier).selectPlaylist(id),
      extraItems: [
        DsMenuItem(
          leading: const DsIcon(DsIcons.plus, size: 16),
          label: Text(t.iptv.importPlaylist),
          onPressed: blocked ? null : importPlaylist,
        ),
        if (hasRemote)
          DsMenuItem(
            leading: const DsIcon(DsIcons.refreshCw, size: 16),
            label: Text(t.iptv.syncAll),
            onPressed: canSyncAll ? () => unawaited(syncAllIptvSources(context, ref)) : null,
          ),
      ],
    );
    final guidePicker = DsMenuAnchor(
      semanticLabel: t.iptv.guideTitle,
      items: [
        for (final source in epg.sources)
          DsMenuItem(
            leading: const DsIcon(DsIcons.calendarClock, size: 16),
            checked: source.id == epg.activeId,
            label: Text(source.name),
            onPressed: () => unawaited(ref.read(iptvEpgProvider.notifier).selectGuide(source)),
          ),
        if (epg.sources.isNotEmpty) const DsMenuDivider(),
        DsMenuItem(
          leading: const DsIcon(DsIcons.plus, size: 16),
          label: Text(t.iptv.importGuide),
          onPressed: blocked ? null : importGuide,
        ),
      ],
      builder: (context, controller, _) => DsButton(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: t.iptv.guideTitle,
        trailing: const DsIcon(DsIcons.chevronDown, size: 14),
        onPressed: controller.toggle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220),
          child: Text(guide, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final pickers = [playlistPicker, guidePicker];
        if (constraints.maxWidth < 360) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: DsSpace.s8, children: pickers);
        }
        return Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s8,
          children: [for (final picker in pickers) Flexible(child: picker)],
        );
      },
    );
  }
}

/// The every-channel-or-favourites switch: the module's 44px content tabs,
/// announced as a tab bar; the table below follows at once.
final class _ScopeSegments extends ConsumerWidget {
  const _ScopeSegments({required this.scope});

  /// The scope the list is in now.
  final IptvChannelScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    return DsTabs<IptvChannelScope>(
      value: scope,
      onChanged: (next) => ref.read(iptvChannelsProvider.notifier).selectScope(next),
      semanticLabel: t.iptv.scopeLabel,
      style: _iptvScopeTabsStyle,
      tabs: [
        DsTab(value: IptvChannelScope.all, label: Text(t.iptv.scopeAll)),
        DsTab(value: IptvChannelScope.favourites, label: Text(t.iptv.scopeFavourites)),
      ],
    );
  }
}

/// What an empty channel list says: a search that matched nothing, a
/// favourites scope with nothing in it, or a library with no channels at
/// all. Shared by the table's window and the stacked list's.
Widget _channelsEmptyView(BuildContext context, IptvChannelsState channels) {
  final t = context.t;
  if (channels.query.isNotEmpty) {
    return Center(
      child: DsEmptyState(
        icon: const DsIcon(DsIcons.searchX),
        title: Text(t.iptv.noChannelMatch),
        description: Text(t.iptv.noChannelMatchDesc),
      ),
    );
  }
  if (channels.scope == IptvChannelScope.favourites) {
    return Center(
      child: DsEmptyState(
        icon: const DsIcon(DsIcons.heart),
        title: Text(t.iptv.noFavoritesTitle),
        description: Text(t.iptv.noFavoritesDescription),
      ),
    );
  }
  return Center(
    child: DsEmptyState(
      icon: const DsIcon(DsIcons.tv),
      title: Text(t.iptv.channelsEmptyTitle),
      description: Text(t.iptv.channelsEmptyDesc),
    ),
  );
}

/// The channel's group, named by the interface when the playlist left the
/// channel ungrouped — the same wording the group column and the guide page's
/// rows use.
String _groupOf(Translations t, IptvChannel channel) => iptvGroupLabel(t, iptvGroupKeyOf(channel));

/// The stacked form of the channel rows: the channel's logo and name over
/// what is on it, with the dial number, the heart and the player action at
/// its end. The same three columns as the table, in the row language the
/// module's 最近观看 page already uses, and it pages off the same scroll
/// controller.
final class _ChannelsList extends ConsumerWidget {
  const _ChannelsList({
    required this.channels,
    required this.scrollController,
    required this.selected,
    required this.onOpen,
    required this.onOpenGuide,
    this.focusNode,
  });

  final IptvChannelsState channels;
  final ScrollController scrollController;

  /// The stacked list's focus, the three-pane column's own node: one node so
  /// the page's keyboard walk lands on whichever list the window shows.
  final FocusNode? focusNode;
  final String? selected;
  final ValueChanged<IptvChannel> onOpen;
  final ValueChanged<IptvChannel> onOpenGuide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final browse = ref.watch(iptvBrowseSettingsProvider);
    final rows = channels.channels.take(channels.shown).toList(growable: false);
    // The stacked list answers the same three empties the three-pane's
    // column does — a search that matched nothing, a favourites scope with
    // nothing in it, a library with no channels at all.
    if (rows.isEmpty) return _channelsEmptyView(context, channels);
    final list = ListView.separated(
      controller: scrollController,
      // A new group, scope, source, search or order owns a new list: the key
      // remounts the scroll body, so the depth the old content was read at
      // never opens as the new content's position — the controller's own
      // "never opens half-scrolled" rule, kept on the pixel axis too. The
      // sort rides along: re-sorted rows under a kept offset would open
      // mid-alphabet with no cue (the search results' slot rule).
      key: ValueKey(
        '${channels.scope}|${channels.playlistId}|${channels.selectedGroup}|${channels.query}|${browse.order}',
      ),
      // The glass tab shell floats its nav bar over the page and names the
      // covered strip in MediaQuery; the list keeps that strip clear so the
      // last channel scrolls out from behind the capsule.
      padding: EdgeInsets.fromLTRB(0, DsSpace.s4, 0, DsSpace.s4 + MediaQuery.paddingOf(context).bottom),
      itemCount: rows.length,
      separatorBuilder: (context, _) => const DsDivider(),
      itemBuilder: (context, index) {
        final channel = rows[index];
        // The stacked list wears the module's one channel row — the same
        // tile the desktop pane draws, so the two surfaces never drift: a
        // press plays another channel, the current channel opens its guide,
        // the heart sits in its trailing slot, and the row names its group
        // only when the list spans several.
        // The glance rides the rows the module is not already playing — the
        // rule the three-pane's column keeps: the on-air channel's stream
        // runs in the play page, and a second window of it says nothing.
        return selected == channel.id
            ? IptvChannelTile(
                channel: channel,
                slot: browse.showProgrammeLine ? channels.slots[channel.id] : null,
                selected: selected == channel.id,
                showNumber: browse.showChannelNumber,
                groupLine: channels.selectedGroup != null ? null : _groupOf(t, channel),
                onPlay: () => selected == channel.id ? onOpenGuide(channel) : onOpen(channel),
                onOpenGuide: () => onOpenGuide(channel),
                onToggleFavourite: () => unawaited(ref.read(iptvChannelsProvider.notifier).toggleFavorite(channel.id)),
              )
            : IptvChannelHoverPreview(
                channel: channel,
                child: IptvChannelTile(
                  channel: channel,
                  slot: browse.showProgrammeLine ? channels.slots[channel.id] : null,
                  selected: selected == channel.id,
                  showNumber: browse.showChannelNumber,
                  groupLine: channels.selectedGroup != null ? null : _groupOf(t, channel),
                  onPlay: () => selected == channel.id ? onOpenGuide(channel) : onOpen(channel),
                  onOpenGuide: () => onOpenGuide(channel),
                  onToggleFavourite: () =>
                      unawaited(ref.read(iptvChannelsProvider.notifier).toggleFavorite(channel.id)),
                ),
              );
      },
    );
    // The stacked list carries the pane's own focus the way the three-pane
    // column holds it: a Focus wrapper, whichever list the window shows.
    if (focusNode == null) return list;
    return Focus(focusNode: focusNode, child: list);
  }
}

/// The channels surface of an empty library: what the module is for and
/// the two ways to fill it. The reference's onboarding is this same shape —
/// centred, the module's mark, and a short pair of doors, nothing to
/// browse first and nothing to undo.
final class _StartView extends StatelessWidget {
  const _StartView();

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Center(
      child: DsEmptyState(
        icon: const DsIcon(DsIcons.tvMinimalPlay),
        title: Text(t.iptv.emptyStartTitle),
        description: Text(t.iptv.emptyStartDescription),
        actions: [
          DsButton(
            onPressed: () => unawaited(runIptvPlaylistImport(context)),
            leading: const DsIcon(DsIcons.plus, size: 16),
            child: Text(t.iptv.emptyStartImportAction),
          ),
          DsButton(
            variant: DsButtonVariant.secondary,
            onPressed: () => unawaited(runIptvGuideImport(context)),
            leading: const DsIcon(DsIcons.calendarDays, size: 16),
            child: Text(t.iptv.importGuide),
          ),
        ],
      ),
    );
  }
}

/// The three-pane's middle column: the module's channels as the reference's
/// own rows — mark, name with the dial number, what is on now under it, the
/// heart, and the tally on the row that has reached playback. Another channel
/// plays on click; the current channel opens its guide. The search and the
/// scope tabs ride the pane's head.
final class _ChannelListPane extends ConsumerWidget {
  const _ChannelListPane({
    required this.channels,
    required this.slots,
    required this.search,
    required this.searchFocus,
    required this.scrollController,
    required this.listFocus,
    required this.selected,
    required this.onSelect,
    required this.onOpenGuide,
    required this.onToggleFavourite,
    required this.filter,
    required this.onSelectGroup,
    this.showGroupEntry = false,
  });

  final IptvChannelsState channels;
  final Map<String, IptvProgrammeSlot> slots;
  final TextEditingController search;
  final FocusNode searchFocus;
  final ScrollController scrollController;
  final FocusNode listFocus;
  final String? selected;
  final ValueChanged<IptvChannel> onSelect;
  final ValueChanged<IptvChannel> onOpenGuide;
  final ValueChanged<IptvChannel> onToggleFavourite;

  /// The group picker rides the pane's head where the window has no room
  /// for the group column beside it.
  final bool showGroupEntry;
  final IptvGroupFilter filter;
  final ValueChanged<String?> onSelectGroup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final browse = ref.watch(iptvBrowseSettingsProvider);
    final rows = channels.channels.take(channels.shown).toList(growable: false);
    final pane = IptvTablePanel(
      fill: true,
      toolbar: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s6,
        children: [
          _ChannelsToolbar(channels: channels, search: search, searchFocus: searchFocus),
          if (showGroupEntry) IptvGroupEntry(filter: filter, onSelect: onSelectGroup),
        ],
      ),
      child: rows.isEmpty
          ? _channelsEmptyView(context, channels)
          : Focus(
              focusNode: listFocus,
              child: ListView.separated(
                controller: scrollController,
                // The stacked list's identity key: a switch of group, scope,
                // source, search or order remounts the body and opens at the
                // top, exactly where the pane's own comment says it should.
                key: ValueKey(
                  '${channels.scope}|${channels.playlistId}|${channels.selectedGroup}|${channels.query}|${browse.order}',
                ),
                // The glass tab shell floats its nav bar over the page in the
                // width band where the three-pane still shows (600–768); the
                // compact list below keeps that strip clear the same way, so
                // the last channel scrolls out from behind the capsule here
                // too.
                padding: EdgeInsets.fromLTRB(0, DsSpace.s4, 0, DsSpace.s4 + MediaQuery.paddingOf(context).bottom),
                itemCount: rows.length,
                separatorBuilder: (context, _) => const DsDivider(indent: 60),
                itemBuilder: (context, index) {
                  final channel = rows[index];
                  final row = IptvChannelTile(
                    channel: channel,
                    // The stacked list's same setting rules this pane too:
                    // browse is already in scope, and a tile gate does not
                    // exist inside IptvChannelTile to fall back on.
                    slot: browse.showProgrammeLine ? slots[channel.id] : null,
                    selected: selected == channel.id,
                    showNumber: browse.showChannelNumber,
                    groupLine: channels.selectedGroup == null ? iptvGroupLabel(t, iptvGroupKeyOf(channel)) : null,
                    onPlay: () => selected == channel.id ? onOpenGuide(channel) : onSelect(channel),
                    onOpenGuide: () => onOpenGuide(channel),
                    onToggleFavourite: () => onToggleFavourite(channel),
                  );
                  // The glance rides the rows the pane is not already playing:
                  // the selected channel's own stream runs in the player
                  // beside the list, and a second window of it says nothing.
                  return selected == channel.id ? row : IptvChannelHoverPreview(channel: channel, child: row);
                },
              ),
            ),
    );
    return pane;
  }
}

/// The third column before anything plays: a refined studio stage card with
/// subtle ambient tint and a direct quick-play action.
final class _PlayerIdle extends StatelessWidget {
  const _PlayerIdle({required this.broken, this.onQuickPlay});

  final bool broken;
  final VoidCallback? onQuickPlay;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    // The shared empty state, on the pane's own quiet surface: the standard
    // icon-word-door language every other empty pane draws, not a tinted
    // block of its own.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(theme.radii.card),
        color: colors.surface,
        border: Border.all(color: colors.border),
      ),
      child: Center(
        // The card's texts wrap and grow with the text scale; a short embed
        // (phone landscape pane, small window) needs the scroll to keep the
        // centered look without striping the bottom edge.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(DsSpace.s24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: DsEmptyState(
              icon: DsIcon(DsIcons.tvMinimalPlay, size: 28, color: colors.textMuted),
              title: Text(broken ? t.iptv.playerChannelMissing : t.iptv.playerIdleTitle),
              description: Text(t.iptv.playerIdleHint),
              actions: [
                if (onQuickPlay != null)
                  DsButton(
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.play, size: 15),
                    onPressed: onQuickPlay,
                    child: Text(t.player.play),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
