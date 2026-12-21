import 'dart:async' show scheduleMicrotask, unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_sites/live_sites.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/favorites/favorites.dart';
import 'package:pure_live/modules/live/history/history.dart' show historyProvider;
import 'package:pure_live/modules/live/room/page/layout/room_layout_mode.dart' show RoomLayoutScope;
import 'package:pure_live/modules/live/room/player/playlist/room_playlist.dart' show roomPlaylistProvider;
import 'package:pure_live/modules/live/search/search/search_controller.dart';
import 'package:pure_live/shared/shared.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'room_switcher.g.dart';

/// The switcher's sources: the followed rooms on air, the list this room was
/// opened from (hot, an area, …), the rooms this viewer watched earlier, and
/// a search across every enabled platform. The source and history groups only
/// appear when they have rooms to show.
enum RoomSwitchGroup { follows, source, history, search }

/// Whether the theater workspace's right column shows the switcher panel in
/// the chat column's place. Session state on the room's own scale — the same
/// semantics the chat fold carries, shared by every room window — and the
/// workspace itself decides what the flag means: outside that layout the
/// switch verb keeps the dialog.
@Riverpod(keepAlive: true, name: 'roomSwitcherDockedProvider')

final class RoomSwitcherDockedController extends _$RoomSwitcherDockedController {
  @override
  bool build() => false;

  /// Docks the switcher panel into the chat column's place.
  void show() => state = true;

  /// Hands the column back to the chat.
  void close() => state = false;

  /// The switch verb where the layout docks: a second press closes.
  void toggle() => state = !state;
}

/// The followed rooms' refresh ride: the header's button starts it, the
/// progress line under the tabs reads it, and a dialog and a docked panel
/// opened at once would drive the same run.
typedef SwitcherRefreshState = ({bool refreshing, int done, int total});

@Riverpod(name: 'switcherRefreshProvider')
final class SwitcherRefreshController extends _$SwitcherRefreshController {
  @override
  SwitcherRefreshState build() => (refreshing: false, done: 0, total: 0);

  void _start(int total) => state = (refreshing: true, done: 0, total: total);

  void _progress(int done, int total) => state = (refreshing: true, done: done, total: total);

  void _finish() => state = (refreshing: false, done: 0, total: 0);
}

/// Refreshes every followed room's live status with live progress. The
/// header's refresh button runs it; a warning toast names how many rooms
/// refused.
Future<void> refreshSwitcherFollows(BuildContext context, WidgetRef ref) async {
  if (ref.read(switcherRefreshProvider).refreshing) return;
  final rooms = ref.read(followsProvider).rooms;
  if (rooms.isEmpty) return;
  final controller = ref.read(switcherRefreshProvider.notifier).._start(rooms.length);
  var failed = 0;
  try {
    failed = await ref
        .read(followsProvider.notifier)
        .refreshRooms(rooms, quiet: true, bypassCooldown: true, onProgress: controller._progress);
  } on Object catch (error) {
    // The per-room asks swallow their own errors, but the sweep's closing
    // writes (merge/mark) sit outside that net: one throwing would ride the
    // caller's `unawaited` into the zone with the progress bar already
    // cleared — the picker's twin catch, word for word.
    appLog.forCategory('room.switcher').warning('follow refresh threw', fields: {'error': '$error'});
    if (!context.mounted) return;
    showDsToast(context: context, title: context.t.favorites.refreshPassFailed, status: DsStatus.danger);
    return;
  } finally {
    controller._finish();
  }
  if (!context.mounted) return;
  if (failed > 0) {
    showDsToast(
      context: context,
      title: context.t.favorites.refreshFailed(count: failed),
      status: DsStatus.warning,
    );
  }
}

/// Replaces the room page with the room the viewer picked: back does not
/// return to the room the switcher was opened on. The dialog pops itself
/// first; the docked panel stays open for the next hop.
void switchToRoom(BuildContext context, WidgetRef ref, LiveRoom room) {
  unawaited(
    ref
        .read(appRouterProvider)
        .pushReplacement(
          RoomRoute(platform: room.ref.platform, roomId: room.ref.roomId).location,
          extra: room,
        ),
  );
}

/// Opens the switcher where the viewer is: when the theater workspace's right
/// column is on screen, it docks the panel in the chat column's place — a
/// second press on the verb closes it — and every other layout (including
/// desktop fullscreen) keeps the dialog. Every entrance routes through here,
/// so the two forms can never drift apart.
Future<void> openRoomSwitcher(BuildContext context, WidgetRef ref, {required LiveRoom current}) async {
  if (RoomLayoutScope.maybeOf(context)?.canDockSwitcher ?? false) {
    ref.read(roomSwitcherDockedProvider.notifier).toggle();
    return;
  }
  await showRoomSwitcher(context, current: current);
}

/// The portrait fullscreen's swipe list: followed rooms on air, or the
/// history when none is on. The current room stays in the list so its
/// neighbours can be found; an absent current room starts from the
/// first/last.
List<LiveRoom> roomSwipeList({
  required List<LiveRoom> follows,
  required List<LiveRoom> history,
  required LiveRoom current,
}) {
  final onAir = [
    for (final room in follows)
      if (room.broadcast.isLiveNow) room,
  ];
  final watched = [for (final room in history) room];
  if (onAir.any((room) => room.ref.identityKey == current.ref.identityKey)) return onAir;
  if (watched.any((room) => room.ref.identityKey == current.ref.identityKey)) return watched;
  return onAir.isNotEmpty ? onAir : watched;
}

/// Opens the room switcher over [current] as a dialog: live followed rooms
/// with one-tap refresh, the source list the room was opened from, the watch
/// history, and an always-visible search bar that filters locally and
/// searches across every enabled platform. A pick replaces the room page, so
/// going back does not return to the old room.
Future<void> showRoomSwitcher(BuildContext context, {required LiveRoom current}) => showAppDialog<void>(
  context: context,
  builder: (context) => _RoomSwitcherDialog(current: current),
);

final class _RoomSwitcherDialog extends StatelessWidget {
  const _RoomSwitcherDialog({required this.current});

  final LiveRoom current;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final dialogWidth = math.max(300, math.min(820, screen.width - 40)).toDouble();
    // The 320 floor holds on a desk and folds away on a short screen: a
    // landscape phone cannot show a 320 body plus the header, and a dialog
    // taller than its window makes the viewer scroll past the search box to
    // reach the list.
    final dialogHeight = math.max(math.min(320, screen.height * 0.6), math.min(560, screen.height - 110)).toDouble();
    final compact = dialogWidth < 540;
    return AppDialog(
      title: RoomSwitcherHeader(current: current, compact: compact, onClose: () => Navigator.of(context).pop()),
      description: SizedBox(
        width: dialogWidth,
        height: dialogHeight,
        child: RoomSwitcherBody(
          current: current,
          onOpen: (context, ref, room) {
            Navigator.of(context).pop();
            switchToRoom(context, ref, room);
          },
        ),
      ),
      style: DsDialogStyle(width: dialogWidth + 40),
    );
  }
}

/// The switcher's heading row, the dialog's title slot and the docked
/// panel's first row alike: the title with the on-air count, then the
/// refresh, the grid/list toggle and the close.
final class RoomSwitcherHeader extends ConsumerWidget {
  const RoomSwitcherHeader({required this.current, required this.compact, this.onClose, super.key});

  final LiveRoom current;

  /// A narrow host draws the refresh as an icon verb.
  final bool compact;

  /// Close verb; absent where the host carries its own way out.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final follows = ref.watch(followsProvider).rooms;
    final refresh = ref.watch(switcherRefreshProvider);
    final layout = ref.watch(roomSwitcherLayoutProvider);
    final onAir = [
      for (final room in follows)
        if (room.broadcast.isLiveNow && room.ref.identityKey != current.ref.identityKey) room,
    ];

    final refreshButton = compact
        ? DsTooltip(
            // The button already speaks its own label; the tip is for the
            // pointer, not a second thing to hear.
            excludeFromSemantics: true,
            message: t.room.switchRefreshFollows,
            child: DsButton.icon(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              semanticLabel: t.room.switchRefreshFollows,
              onPressed: refresh.refreshing || follows.isEmpty
                  ? null
                  : () => unawaited(refreshSwitcherFollows(context, ref)),
              icon: refresh.refreshing
                  ? const DsSpinner(style: DsSpinnerStyle(size: 14))
                  : const DsIcon(DsIcons.refreshCw, size: 15),
            ),
          )
        : DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            leading: refresh.refreshing
                ? const DsSpinner(style: DsSpinnerStyle(size: 14))
                : const DsIcon(DsIcons.refreshCw, size: 15),
            onPressed: refresh.refreshing || follows.isEmpty
                ? null
                : () => unawaited(refreshSwitcherFollows(context, ref)),
            child: Text(
              refresh.refreshing
                  ? t.room.switchRefreshingFollows(done: refresh.done, total: refresh.total)
                  : t.room.switchRefreshFollows,
            ),
          );

    return Row(
      spacing: DsSpace.s8,
      children: [
        Expanded(
          child: Row(
            spacing: DsSpace.s8,
            children: [
              Flexible(
                child: Text(
                  t.room.switchRoom,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (compact ? theme.typography.heading : theme.typography.title).copyWith(color: colors.text),
                ),
              ),
              if (onAir.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: 3),
                  decoration: BoxDecoration(
                    color: colors.accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(DsRadii.pill),
                    border: Border.all(color: colors.accent.withValues(alpha: 0.28)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: DsSpace.s4,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(color: colors.danger.signal, shape: BoxShape.circle),
                      ),
                      Text(
                        '${onAir.length}',
                        style: theme.typography.numeric(
                          theme.typography.caption.copyWith(color: colors.accent, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        refreshButton,
        DsTooltip(
          // The button already speaks its own label; the tip is for the
          // pointer, not a second thing to hear.
          excludeFromSemantics: true,
          message: layout == RoomSwitcherLayout.grid ? t.room.switchShowList : t.room.switchShowGrid,
          child: DsButton.icon(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            semanticLabel: layout == RoomSwitcherLayout.grid ? t.room.switchShowList : t.room.switchShowGrid,
            onPressed: () => unawaited(
              ref
                  .read(roomSwitcherLayoutProvider.notifier)
                  .set(layout == RoomSwitcherLayout.grid ? RoomSwitcherLayout.list : RoomSwitcherLayout.grid),
            ),
            icon: DsIcon(layout == RoomSwitcherLayout.grid ? DsIcons.list : DsIcons.layoutGrid, size: 15),
          ),
        ),
        if (onClose != null)
          DsTooltip(
            // The button already speaks its own label; the tip is for the
            // pointer, not a second thing to hear.
            excludeFromSemantics: true,
            message: t.common.close,
            child: DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticLabel: t.common.close,
              onPressed: onClose,
              icon: const DsIcon(DsIcons.x, size: 16),
            ),
          ),
      ],
    );
  }
}

/// The switcher's working area: the always-visible search bar, the source
/// tabs, and the grid or list of rooms. The dialog and the docked panel host
/// the same body; the pick verb is the host's.
final class RoomSwitcherBody extends ConsumerStatefulWidget {
  const RoomSwitcherBody({required this.current, required this.onOpen, this.compact = false, super.key});

  final LiveRoom current;

  /// The pick verb: what opening a room means on this host (the dialog pops
  /// itself, the docked panel stays open so the viewer can hop rooms) before
  /// the room route is replaced.
  final void Function(BuildContext context, WidgetRef ref, LiveRoom room) onOpen;

  /// True inside the 360px docked column: compacts the search button to an
  /// icon and uses a tighter 2-column 16:9 card grid.
  final bool compact;

  @override
  ConsumerState<RoomSwitcherBody> createState() => _RoomSwitcherBodyState();
}

final class _RoomSwitcherBodyState extends ConsumerState<RoomSwitcherBody> {
  RoomSwitchGroup? _group;
  late final TextEditingController _field = TextEditingController();
  final ScrollController _scroll = ScrollController();

  /// The scope writer the body talks to; `ref` is refused by the time
  /// dispose runs, so the notifier is captured while the body is alive (the
  /// multiview picker's own capture rule).
  late final SearchSiteController _scopeNotifier;

  String _query = '';

  @override
  void initState() {
    super.initState();
    _scopeNotifier = ref.read(searchSiteIdProvider.notifier);
  }

  @override
  void dispose() {
    // The forced "all" below is a passing surface's word: it goes back to
    // the viewer's *persisted* choice after the frame — moving provider
    // state is refused during teardown (the multiview picker's own
    // restore).
    scheduleMicrotask(_scopeNotifier.restorePersistedScope);
    _field.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Runs a full-platform live search across every enabled site and switches
  /// to the search tab so results surface immediately.
  void _runGlobalSearch(String word) {
    final query = word.trim();
    if (query.isEmpty) return;
    if (_group != RoomSwitchGroup.search) {
      setState(() => _group = RoomSwitchGroup.search);
    }
    // Transient, not the persisting setter: a switcher passing by must not
    // rewrite the viewer's stored search scope (the multiview picker's own
    // rule — `selected=` writes through to storage).
    _scopeNotifier.showTransient(kSearchAllPlatforms);
    // This surface reads `search.rooms` only, so the target is pinned: the
    // viewer's remembered anchors/areas tab must not empty the picker
    // (room_search_picker's rule for its own embedded face).
    unawaited(ref.read(searchProvider.notifier).search(query, target: LiveSearchTarget.rooms));
  }

  bool _matchesFilter(LiveRoom room, String needle, LiveSiteRegistry sites) {
    if (needle.isEmpty) return true;
    final title = room.content.title.toLowerCase();
    final anchor = (room.anchor?.name ?? '').toLowerCase();
    final area = (room.area?.areaName ?? '').toLowerCase();
    final roomId = room.ref.roomId.toLowerCase();
    final site = sites.getById(room.ref.platform);
    final platform = (site == null ? room.ref.platform : localizedSiteName(site)).toLowerCase();
    return title.contains(needle) ||
        anchor.contains(needle) ||
        area.contains(needle) ||
        roomId.contains(needle) ||
        platform.contains(needle);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final sites = ref.watch(sitesProvider);
    final follows = ref.watch(followsProvider).rooms;
    final playlist = ref.watch(roomPlaylistProvider);
    final history = ref.watch(historyProvider).records;
    final refresh = ref.watch(switcherRefreshProvider);
    bool other(LiveRoom room) => room.ref.identityKey != widget.current.ref.identityKey;
    final followsOnAir = [
      for (final room in follows)
        if (room.broadcast.isLiveNow && other(room)) room,
    ];
    final sourceRooms = [
      for (final room in playlist?.rooms ?? const <LiveRoom>[])
        if (other(room)) room,
    ];
    final historyRooms = [
      for (final (room, _) in history)
        if (other(room)) room,
    ];
    final groups = [
      RoomSwitchGroup.follows,
      if (sourceRooms.isNotEmpty) RoomSwitchGroup.source,
      if (historyRooms.isNotEmpty) RoomSwitchGroup.history,
      RoomSwitchGroup.search,
    ];
    // The panel opens on the first group that has a room to switch to. A
    // viewer who follows nobody, or whose follows are all off the air, would
    // otherwise land on an empty "on air" with the list one chip away.
    final group = _group != null && groups.contains(_group)
        ? _group!
        : followsOnAir.isNotEmpty
        ? RoomSwitchGroup.follows
        : groups.firstWhere(
            (value) => value != RoomSwitchGroup.follows && value != RoomSwitchGroup.search,
            orElse: () => RoomSwitchGroup.follows,
          );
    final layout = ref.watch(roomSwitcherLayoutProvider);
    final search = ref.watch(searchProvider);
    final needle = _query.trim().toLowerCase();

    final visibleFollows = [
      for (final room in followsOnAir)
        if (_matchesFilter(room, needle, sites)) room,
    ];
    final visibleSource = [
      for (final room in sourceRooms)
        if (_matchesFilter(room, needle, sites)) room,
    ];
    final visibleHistory = [
      for (final room in historyRooms)
        if (_matchesFilter(room, needle, sites)) room,
    ];

    final counts = {
      RoomSwitchGroup.follows: followsOnAir.length,
      RoomSwitchGroup.source: sourceRooms.length,
      RoomSwitchGroup.history: historyRooms.length,
    };
    String label(RoomSwitchGroup value) => switch (value) {
      RoomSwitchGroup.follows => t.room.switchOnAir,
      RoomSwitchGroup.source => t.room.switchSource,
      RoomSwitchGroup.history => t.navigation.history,
      RoomSwitchGroup.search => t.room.switchSearchAllPlatforms,
    };
    DsIconData iconOf(RoomSwitchGroup value) => switch (value) {
      RoomSwitchGroup.follows => DsIcons.heart,
      RoomSwitchGroup.source => DsIcons.listVideo,
      RoomSwitchGroup.history => DsIcons.history,
      RoomSwitchGroup.search => DsIcons.search,
    };

    final listRooms = switch (group) {
      RoomSwitchGroup.follows => visibleFollows,
      RoomSwitchGroup.source => visibleSource,
      RoomSwitchGroup.history => visibleHistory,
      RoomSwitchGroup.search => const <LiveRoom>[],
    };

    Widget body() {
      if (group == RoomSwitchGroup.search) {
        final hasAsked = search.query.trim().isNotEmpty || search.loading || search.rooms.isNotEmpty;
        if (!hasAsked && search.error == null) {
          return Center(
            child: DsEmptyState(
              icon: const DsIcon(DsIcons.search),
              title: Text(t.room.switchSearchAllPlatforms),
              description: Text(t.search.idleDescription),
              actions: [
                if (_query.trim().isNotEmpty)
                  DsButton(
                    onPressed: () => _runGlobalSearch(_query),
                    child: Text(t.room.switchSearchEmptyAction(query: _query.trim())),
                  ),
              ],
            ),
          );
        }
        return PagedCardGrid<LiveRoom>(
          scrollController: _scroll,
          items: search.rooms,
          hasMore: search.hasMore,
          isLoading: search.loading,
          onLoadMore: ref.read(searchProvider.notifier).loadMore,
          layout: layout == RoomSwitcherLayout.grid ? CardLayout.grid : CardLayout.list,
          listMatchesGridWidth: true,
          listMainAxisExtent: 86,
          listItemBuilder: (context, room) =>
              _SwitcherRow(room: room, onPressed: () => widget.onOpen(context, ref, room)),
          crossSpacing: DsSpace.s12,
          mainSpacing: DsSpace.s12,
          padding: const EdgeInsets.all(DsSpace.s4),
          error: search.error?.message,
          onRetry: () => unawaited(ref.read(searchProvider.notifier).retry(target: LiveSearchTarget.rooms)),
          emptyIcon: DsIcons.searchX,
          emptyTitle: t.search.noResultsTitle,
          itemBuilder: (context, room) => _SwitcherCard(room: room, onPressed: () => widget.onOpen(context, ref, room)),
        );
      }

      if (listRooms.isEmpty) {
        // Local filter found nothing: let the user jump straight into a global
        // cross-platform search with the same keyword in one click.
        if (needle.isNotEmpty) {
          return Center(
            child: DsEmptyState(
              icon: const DsIcon(DsIcons.searchX),
              title: Text(t.search.noResultsTitle),
              actions: [
                DsButton(
                  leading: const DsIcon(DsIcons.search, size: 15),
                  onPressed: () => _runGlobalSearch(_query),
                  child: Text(t.room.switchSearchEmptyAction(query: _query.trim())),
                ),
              ],
            ),
          );
        }
        return Center(
          child: DsEmptyState(
            icon: DsIcon(switch (group) {
              RoomSwitchGroup.follows => DsIcons.heart,
              RoomSwitchGroup.source => DsIcons.tv,
              _ => DsIcons.history,
            }),
            title: Text(t.room.switchEmpty),
            actions: [
              if (group == RoomSwitchGroup.follows && follows.isNotEmpty)
                DsButton(
                  leading: refresh.refreshing
                      ? const DsSpinner(style: DsSpinnerStyle(size: 14))
                      : const DsIcon(DsIcons.refreshCw, size: 15),
                  onPressed: refresh.refreshing ? null : () => unawaited(refreshSwitcherFollows(context, ref)),
                  child: Text(t.room.switchRefreshFollows),
                ),
              DsButton(
                variant: DsButtonVariant.secondary,
                leading: const DsIcon(DsIcons.search, size: 15),
                onPressed: () => setState(() => _group = RoomSwitchGroup.search),
                child: Text(t.favorites.searchLive),
              ),
            ],
          ),
        );
      }

      final gridExtent = widget.compact ? 156.0 : 196.0;
      final gridSpacing = widget.compact ? DsSpace.s8 : DsSpace.s12;
      return layout == RoomSwitcherLayout.grid
          ? GridView.builder(
              padding: const EdgeInsets.all(DsSpace.s4),
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: widget.compact ? 200 : 256,
                mainAxisExtent: math.max(gridExtent, AdaptiveLayoutScope.textScalerOf(context).scale(gridExtent)),
                crossAxisSpacing: gridSpacing,
                mainAxisSpacing: gridSpacing,
              ),
              itemCount: listRooms.length,
              itemBuilder: (context, index) =>
                  _SwitcherCard(room: listRooms[index], onPressed: () => widget.onOpen(context, ref, listRooms[index])),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(DsSpace.s4),
              itemCount: listRooms.length,
              separatorBuilder: (_, _) => const SizedBox(height: DsSpace.s6),
              itemBuilder: (context, index) =>
                  _SwitcherRow(room: listRooms[index], onPressed: () => widget.onOpen(context, ref, listRooms[index])),
            );
    }

    final searchActive = group == RoomSwitchGroup.search || _query.trim().isNotEmpty;
    final onSearchTap = _query.trim().isEmpty
        ? () => setState(() => _group = RoomSwitchGroup.search)
        : () => _runGlobalSearch(_query);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: widget.compact ? DsSpace.s8 : DsSpace.s12,
      children: [
        // Always-visible search bar: filters local lists live and triggers
        // full-platform search on Enter or button tap.
        Row(
          spacing: DsSpace.s8,
          children: [
            Expanded(
              child: DsSearchField(
                controller: _field,
                placeholder: group == RoomSwitchGroup.search ? t.common.searchHint : t.room.switchFilterHint,
                semanticLabel: t.room.switchSearchAllPlatforms,
                onChanged: (value) => setState(() => _query = value),
                onSubmitted: _runGlobalSearch,
              ),
            ),
            if (widget.compact)
              DsTooltip(
                // The button already speaks its own label; the tip is for
                // the pointer, not a second thing to hear.
                excludeFromSemantics: true,
                message: t.room.switchSearch,
                child: DsButton.icon(
                  variant: searchActive ? DsButtonVariant.primary : DsButtonVariant.secondary,
                  semanticLabel: t.room.switchSearch,
                  onPressed: onSearchTap,
                  icon: const DsIcon(DsIcons.search, size: 15),
                ),
              )
            else
              DsButton(
                variant: searchActive ? DsButtonVariant.primary : DsButtonVariant.secondary,
                leading: const DsIcon(DsIcons.search, size: 15),
                onPressed: onSearchTap,
                child: Text(t.room.switchSearch),
              ),
          ],
        ),
        // Source switcher tabs + refresh progress indicator.
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s6,
          children: [
            // The segments outgrow a narrow column: the edge that hides one
            // fades, so the cut reads as more to scroll rather than as a
            // sliced label.
            DsEdgeFadeScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: DsSegmentedControl<RoomSwitchGroup>(
                value: group,
                semanticLabel: t.room.switchRoom,
                segments: [
                  for (final value in groups)
                    DsSegment(
                      value: value,
                      icon: DsIcon(iconOf(value), size: 14),
                      label: Text(counts.containsKey(value) ? '${label(value)} ${counts[value]}' : label(value)),
                    ),
                ],
                onChanged: (value) => setState(() => _group = value),
              ),
            ),
            if (refresh.refreshing)
              DsProgressBar(
                value: refresh.total > 0 ? (refresh.done / refresh.total).clamp(0.0, 1.0) : null,
                semanticLabel: t.room.switchRefreshFollows,
              ),
          ],
        ),
        Expanded(child: body()),
      ],
    );
  }
}

/// Grid room tile: 16:9 cover with frosted platform/live/audience/area badges,
/// streamer avatar, room title and streamer name.
final class _SwitcherCard extends ConsumerWidget {
  const _SwitcherCard({required this.room, required this.onPressed});

  final LiveRoom room;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final site = ref.watch(sitesProvider).getById(room.ref.platform);
    final platform = site == null ? room.ref.platform : localizedSiteName(site);
    final cover = room.content.coverUrl.trim();
    final title = room.content.title.trim().isEmpty ? room.ref.roomId : room.content.title.trim();
    final anchor = (room.anchor?.name ?? '').trim();
    final avatar = (room.anchor?.avatarUrl ?? '').trim();
    final area = (room.area?.areaName ?? '').trim();
    final audience = room.audience.onlineViewers ?? room.audience.popularity ?? room.audience.totalViewers;
    final live = room.broadcast.isLiveNow;

    return DsPressable(
      semanticLabel: '$title · ${anchor.isEmpty ? platform : anchor}',
      onPressed: onPressed,
      builder: (context, states, _) {
        final hot = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return AnimatedContainer(
          duration: PlMotion.of(context).tone,
          curve: PlMotion.of(context).toneCurve,
          decoration: BoxDecoration(
            color: hot ? colors.control : colors.surface,
            borderRadius: BorderRadius.circular(theme.radii.card),
            border: Border.all(
              color: hot ? colors.accent.withValues(alpha: 0.72) : colors.border,
              width: hot ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (cover.isEmpty)
                      ColoredBox(
                        color: colors.control,
                        child: Center(child: DsIcon(DsIcons.tv, size: 24, color: colors.textSubtle)),
                      )
                    else
                      LayoutBuilder(
                        builder: (context, constraints) => DsImage(
                          image: cachedImage(cover, policy: ImageCachePolicies.liveRoomCover),
                          width: constraints.maxWidth,
                          height: constraints.maxHeight,
                        ),
                      ),
                    // Soft bottom scrim so overlay badges stay legible over bright
                    // covers — the shared cover tokens, not a third spelling of
                    // the same band.
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [OnVideoColors.veil, OnVideoColors.clear, OnVideoColors.coverMark],
                          stops: [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                    // Top-left platform badge.
                    PositionedDirectional(
                      top: DsSpace.s6,
                      start: DsSpace.s6,
                      child: _CoverGlassBadge(text: platform),
                    ),
                    // Top-right live status or viewer count pill.
                    if (live || audience != null)
                      PositionedDirectional(
                        top: DsSpace.s6,
                        end: DsSpace.s6,
                        child: _CoverGlassBadge(
                          liveDot: live,
                          icon: !live && audience != null ? DsIcons.eye : null,
                          text: audience != null ? AudienceFormat.format(audience) : t.room.switchLive,
                        ),
                      ),
                    // Bottom-left area tag.
                    if (area.isNotEmpty)
                      PositionedDirectional(
                        bottom: DsSpace.s6,
                        start: DsSpace.s6,
                        end: DsSpace.s6,
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: _CoverGlassBadge(text: area),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s8),
                child: Row(
                  spacing: DsSpace.s8,
                  children: [
                    DsAvatar(
                      initials: avatarInitials(anchor.isEmpty ? title : anchor),
                      image: avatar.isEmpty ? null : cachedImage(avatar, policy: ImageCachePolicies.avatar),
                      size: DsSize.sm,
                      semanticLabel: anchor.isEmpty ? title : anchor,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        spacing: 2,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.small.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                          ),
                          Text(
                            anchor.isEmpty ? platform : anchor,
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
            ],
          ),
        );
      },
    );
  }
}

/// Horizontal room row: 16:9 thumbnail with live badge, title, streamer avatar
/// and metadata, right-aligned viewer metric and hover chevron.
final class _SwitcherRow extends ConsumerWidget {
  const _SwitcherRow({required this.room, required this.onPressed});

  final LiveRoom room;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final site = ref.watch(sitesProvider).getById(room.ref.platform);
    final platform = site == null ? room.ref.platform : localizedSiteName(site);
    final cover = room.content.coverUrl.trim();
    final title = room.content.title.trim().isEmpty ? room.ref.roomId : room.content.title.trim();
    final anchor = (room.anchor?.name ?? '').trim();
    final avatar = (room.anchor?.avatarUrl ?? '').trim();
    final area = (room.area?.areaName ?? '').trim();
    final audience = room.audience.onlineViewers ?? room.audience.popularity ?? room.audience.totalViewers;
    final live = room.broadcast.isLiveNow;
    final meta = [if (anchor.isNotEmpty) anchor, platform, if (area.isNotEmpty) area].join(' · ');

    return DsPressable(
      semanticLabel: '$title · $meta',
      onPressed: onPressed,
      builder: (context, states, _) {
        final hot = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return AnimatedContainer(
          duration: PlMotion.of(context).tone,
          curve: PlMotion.of(context).toneCurve,
          padding: const EdgeInsets.all(DsSpace.s8),
          decoration: BoxDecoration(
            color: hot ? colors.control : colors.surface,
            borderRadius: BorderRadius.circular(theme.radii.card),
            border: Border.all(
              color: hot ? colors.accent.withValues(alpha: 0.72) : colors.border,
              width: hot ? 1.5 : 1,
            ),
          ),
          child: Row(
            spacing: DsSpace.s12,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 120,
                  height: 68,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (cover.isEmpty)
                        ColoredBox(
                          color: colors.control,
                          child: Center(child: DsIcon(DsIcons.tv, size: 18, color: colors.textSubtle)),
                        )
                      else
                        DsImage(
                          image: cachedImage(cover, policy: ImageCachePolicies.liveRoomCover),
                          width: 120,
                          height: 68,
                        ),
                      if (live)
                        PositionedDirectional(
                          top: DsSpace.s4,
                          start: DsSpace.s4,
                          child: _CoverGlassBadge(liveDot: true, text: t.room.switchLive),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: DsSpace.s6,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.bodyStrong.copyWith(color: colors.text),
                    ),
                    Row(
                      spacing: DsSpace.s6,
                      children: [
                        DsAvatar(
                          initials: avatarInitials(anchor.isEmpty ? title : anchor),
                          image: avatar.isEmpty ? null : cachedImage(avatar, policy: ImageCachePolicies.avatar),
                          size: DsSize.xs,
                          semanticLabel: anchor.isEmpty ? title : anchor,
                        ),
                        Expanded(
                          child: Text(
                            meta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.caption.copyWith(color: colors.textMuted),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (audience != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: DsSpace.s3,
                  children: [
                    DsIcon(DsIcons.eye, size: 13, color: colors.textSubtle),
                    Text(
                      AudienceFormat.format(audience),
                      style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted)),
                    ),
                  ],
                ),
              DsIcon(DsIcons.chevronRight, size: 16, color: hot ? colors.accent : colors.textSubtle),
            ],
          ),
        );
      },
    );
  }
}

final class _CoverGlassBadge extends StatelessWidget {
  const _CoverGlassBadge({required this.text, this.liveDot = false, this.icon});

  final String text;
  final bool liveDot;
  final DsIconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: OnVideoColors.coverMark,
        borderRadius: BorderRadius.circular(DsRadii.pill),
        border: Border.all(color: OnVideoColors.edge, width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (liveDot)
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: colors.danger.signal, shape: BoxShape.circle),
            ),
          if (icon != null) DsIcon(icon!, size: 11, color: OnVideoColors.iconOnChip),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.overline.copyWith(
                fontWeight: FontWeight.w500,
                color: OnVideoColors.foreground,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
