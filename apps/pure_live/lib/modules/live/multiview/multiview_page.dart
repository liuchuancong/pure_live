import 'dart:async' show Timer, unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart' show GoRouterHelper;
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_sites/live_sites.dart' show LivePlayQuality, LiveRoom, LiveRoomRefIdentity;
import 'package:media_core/media_core.dart' show MediaPlayerView;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_head_actions.dart';
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/live/favorites/favorites.dart';
import 'package:pure_live/modules/live/history/history.dart';
import 'package:pure_live/modules/live/multiview/multiview_controller.dart';
import 'package:pure_live/modules/live/multiview/multiview_playback.dart';
import 'package:pure_live/modules/live/multiview/multiview_search_handoff.dart';
import 'package:pure_live/modules/live/search/room_search_picker.dart' show showRoomSearchPicker;
import 'package:pure_live/shared/shared.dart';

/// The multi-view wall (the reference's multiview): the 1×1, 1×2, 2×2,
/// 1+3 and 1×4 arrangements, each pane holding a followed room, with the
/// layout chosen from drawn thumbnails in the header and every pane
/// picking, playing, selecting, clearing or exchanging its room. The
/// arrangement persists in the multiview store, so a revisit opens the
/// same wall.
///
/// The wall reads as a grid of cards before anything plays: an empty pane
/// is a solid slot with a circled invite and its number, not a dashed
/// placeholder, so the arrangement's shape is visible the moment the page
/// opens. The layout switcher draws each arrangement as a thumbnail rather
/// than naming it in figures.
///
/// Every assigned pane plays live through its own `LivePlaybackController`
/// and `MediaPlayerView`; the selected pane owns the sound, and leaving the
/// page releases every engine. A pane without a session yet shows its
/// room's cover. In the 1+3 arrangement the selected pane is the large one,
/// so choosing a small pane brings it forward and gives it the sound.
///
/// Picking a room happens beside the wall on a wide window — the cell a
/// pick lands in stays in sight — and as a sheet over the wall on a narrow
/// one, so the wall never gives up height to the picker.
final class MultiviewPage extends ConsumerStatefulWidget {
  /// The multi-view page.
  const MultiviewPage({super.key});

  @override
  ConsumerState<MultiviewPage> createState() => _MultiviewPageState();
}

final class _MultiviewPageState extends ConsumerState<MultiviewPage> {
  /// The pane a pending swap starts from; null while none is pending.
  int? _swapSource;

  /// Whether the wall is the branch on screen; the branch keeps its widgets
  /// while another branch shows, so this — not disposal — ends playback.
  bool _visible = false;

  /// The cell the picker is choosing for, or null while no pick is running.
  /// On a wide window this is the dock beside the wall; on a narrow one it
  /// names the cell the sheet is filling.
  int? _pickingSlot;

  /// Whether the first ready wall has been looked at once; the dock opens
  /// on arrival, not on every rebuild.
  bool _dockConsidered = false;

  /// Captured while the page is alive; `ref` is refused by the time dispose
  /// runs, and leaving must still tell the playback owner the wall is gone.
  late final MultiviewPlaybackController _playbackNotifier;

  /// The phone's view of the wall, registered for as long as the page is:
  /// the verbs the selected (audible) pane honestly serves.
  late final RemotePlaybackTarget _remoteTarget;

  @override
  void initState() {
    super.initState();
    _playbackNotifier = ref.read(multiviewPlaybackProvider.notifier);
    ref.listenManual(multiviewPlaybackProvider.select((state) => state.pendingRestore), (previous, next) {
      if (next && previous != true) unawaited(_askRestore());
    });
    // The toolbar's word opens the room search picker over the wall: the
    // room found there lands in the current cell. The listener catches a
    // word handed while the page is showing; the post-frame take catches
    // one handed as the page arrives.
    ref.listenManual(multiviewSearchHandoffProvider, (_, _) => _takeHandoff());
    WidgetsBinding.instance.addPostFrameCallback((_) => _takeHandoff());
    // The closures read the provider at call time, so a pane switch inside
    // the page cannot answer with the pane that was audible before.
    _remoteTarget = RemotePlaybackTarget(
      available: () => mounted && (ModalRoute.isCurrentOf(context) ?? true),
      scope: () => 'multiview',
      snapshot: () {
        final playback = ref.read(multiviewPlaybackProvider);
        final selected = playback.selected;
        final pane = selected == null ? null : playback.panes[selected];
        if (pane == null) return const {'scope': 'multiview', 'commands': <String>[]};
        return {
          'nick': pane.room?.anchor?.name ?? '',
          'title': pane.room?.content.title ?? '',
          'paused': pane.paused,
          'volume': pane.volume,
          'commands': ['play', 'pause', 'refresh', 'volume', 'mute', 'previous', 'next', 'up', 'down'],
        };
      },
      execute: (command, value) async {
        if (!mounted) return false;
        final playback = ref.read(multiviewPlaybackProvider);
        final controller = ref.read(multiviewPlaybackProvider.notifier);
        final selected = playback.selected;
        if (selected == null) return false;
        switch (command) {
          case 'play':
            if (playback.panes[selected]?.paused ?? false) await controller.togglePause(selected);
            return true;
          case 'pause':
            if (!(playback.panes[selected]?.paused ?? true)) await controller.togglePause(selected);
            return true;
          case 'refresh':
            await controller.retry(selected);
            return true;
          case 'volume':
            if (value == null) return false;
            await controller.setVolume(selected, value);
            return true;
          case 'mute':
            controller.toggleMuteAll();
            return true;
          case 'previous':
          case 'up':
            _stepSelection(-1);
            return true;
          case 'next':
          case 'down':
            _stepSelection(1);
            return true;
        }
        return false;
      },
    );
    playbackRemote.register(_remoteTarget);
  }

  /// Walks the audible pane across the wall's assigned panes, wrapping at
  /// the ends; the phone's previous and next are the tap a finger cannot
  /// make on a wall that far away.
  void _stepSelection(int step) {
    final playback = ref.read(multiviewPlaybackProvider);
    final slots = playback.panes.keys.toList()..sort();
    if (slots.isEmpty) return;
    final at = playback.selected == null ? -step : slots.indexOf(playback.selected!);
    ref.read(multiviewPlaybackProvider.notifier).select(slots[(at + step + slots.length) % slots.length]);
  }

  /// The saved wall's ask on arrival: open what it kept, or start blank.
  Future<void> _askRestore() async {
    final t = context.t;
    final wall = ref.read(multiviewProvider);
    final count = wall.slots.where((slot) => slot != null).length;
    final accepted = await showAppConfirm(
      context: context,
      title: t.multiview.restoreAskTitle,
      description: t.multiview.restoreAskBody(count: count),
      confirmLabel: t.multiview.restoreAccept,
      cancelLabel: t.multiview.restoreDecline,
    );
    if (!mounted) return;
    if (accepted) {
      ref.read(multiviewPlaybackProvider.notifier).acceptRestoreWall();
    } else {
      await ref.read(multiviewPlaybackProvider.notifier).declineRestoreWall();
    }
  }

  void _takeHandoff() {
    final word = ref.read(multiviewSearchHandoffProvider.notifier).take();
    if (word == null || word.isEmpty || !mounted) return;
    unawaited(
      showRoomSearchPicker(context, query: word, title: context.t.multiview.searchHint, onPick: _assignFromSearch),
    );
  }

  /// Puts the picked room in the current cell: the one the picker is open
  /// for, else the selected (audible) pane, else the first empty cell,
  /// else the first.
  Future<void> _assignFromSearch(LiveRoom room) async {
    final slots = ref.read(multiviewProvider).slots;
    final selected = ref.read(multiviewPlaybackProvider).selected;
    var target = _pickingSlot ?? ((selected != null && selected >= 0 && selected < slots.length) ? selected : null);
    target ??= slots.indexWhere((slot) => slot == null);
    if (target < 0) target = 0;
    await ref.read(multiviewProvider.notifier).assign(target, room);
  }

  @override
  void dispose() {
    playbackRemote.unregister(_remoteTarget);
    // Leaving publishes provider state, refused during teardown; the wall
    // hears it after the frame instead.
    Timer.run(() => _playbackNotifier.setActive(active: false));
    super.dispose();
  }

  /// Tells the playback owner whether the wall is on screen. The shell's
  /// branches stay mounted, so the selected destination (and a route's
  /// ticker mode) is what decides — never disposal alone.
  void _syncVisibility(bool visible) {
    if (visible == _visible) return;
    _visible = visible;
    // A provider write inside the build phase is rejected.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(multiviewPlaybackProvider.notifier).setActive(active: visible);
    });
  }

  /// One back order for Escape, the remote and the system gesture: cancel the
  /// wall's own swap/picker first, then leave the route. The page intercepts
  /// even a root TV branch so the shell's exit confirmation is not the first
  /// thing a back press meets.
  void _leave() {
    if (!mounted) return;
    if (_swapSource != null || _pickingSlot != null) {
      setState(() {
        _swapSource = null;
        _pickingSlot = null;
      });
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RouteNames.popular);
    }
  }

  Widget _withBackScope(Widget child) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _leave();
    },
    child: CallbackShortcuts(
      // Escape and the system gesture share the page's one back order.
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): _leave},
      child: child,
    ),
  );

  /// Whether the picker docks beside the wall. The adaptive area is the
  /// shell's body width, not the window width behind its navigation rail.
  bool get _docksBesideWall => AdaptiveLayoutScope.of(context).area.size.width >= 760;

  PlaybackLayout _layoutOf(BuildContext context, BoxConstraints constraints) => PlaybackLayout.fromFacts(
    facts: AdaptiveLayoutScope.of(context),
    device: ref.watch(adaptiveDeviceProvider),
    containerSize: constraints.biggest,
    barWidth: constraints.maxWidth,
  );

  /// The pick the sheet was last asked for, so a rebuild while the sheet
  /// stands — the wall's playback state changes constantly — does not ask
  /// again.
  int? _sheetFor;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    _syncVisibility(
      TickerMode.valuesOf(context).enabled && ref.watch(selectedNavItemProvider) == NavigationItem.multiview,
    );
    final wall = ref.watch(multiviewProvider);
    if (wall.ready) _openDockForFirstEmptyCell(wall);
    if (!wall.ready) {
      // An open that failed is not an open still running: the page
      // names what went wrong and offers the retry the spinner never
      // could.
      if (wall.error case final error?) {
        return _withBackScope(
          Center(
            child: DsEmptyState(
              icon: const DsIcon(DsIcons.cloudOff),
              title: Text(t.multiview.wallFailed),
              description: Text(error),
              actions: [
                DsButton(onPressed: () => ref.invalidate(multiviewRepositoryProvider), child: Text(t.common.retry)),
              ],
            ),
          ),
        );
      }
      return _withBackScope(const SkeletonGrid());
    }
    final rooms = ref.watch(followsProvider.select((state) => state.rooms));
    final playback = ref.watch(multiviewPlaybackShellProvider);
    final selected = playback.selected;
    final byIdentity = {for (final room in rooms) room.ref.identityKey: room};
    final slots = [
      for (var index = 0; index < wall.slots.length; index++)
        _slotOf(index, wall.slots[index], byIdentity[wall.slots[index]], playback.rooms[index]),
    ];
    // The toolbar's focus pill names the pane that owns the sound; a
    // selection without a place in the wall (a layout just shrunk) shows
    // nothing rather than a stale name.
    final audibleName = selected == null || selected < 0 || selected >= slots.length ? null : slots[selected].title;
    return _withBackScope(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              PageLayoutScope.insetOf(context),
              DsSpace.s12,
              PageLayoutScope.insetOf(context),
              DsSpace.s8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s8,
              children: [
                _header(wall, playback, hasPanes: playback.rooms.isNotEmpty, audibleName: audibleName),
                if (selected != null) _SelectedPaneControls(slot: selected),
              ],
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final playbackLayout = _layoutOf(context, constraints);
                final picking = _pickingSlot;
                if (picking == null || picking >= slots.length) {
                  return _wall(wall, slots, playback);
                }
                // The picker beside the wall needs the room to keep both
                // legible. Below the split the wall alone keeps the body,
                // and the sheet — asked for once per pick, opened after
                // the frame, where a route may rise — rides above it.
                if (playbackLayout.containerSize.width >= 760) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _wall(wall, slots, playback)),
                      SizedBox(
                        width: 340,
                        child: _PanePickerDock(
                          slotIndex: picking,
                          onAssign: (room) => unawaited(_assign(picking, room)),
                          onClose: () => setState(() => _pickingSlot = null),
                        ),
                      ),
                    ],
                  );
                }
                if (_sheetFor != picking) {
                  _sheetFor = picking;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted || _pickingSlot != picking) {
                      _sheetFor = null;
                      return;
                    }
                    unawaited(
                      _openPickerSheet(picking).then((_) {
                        if (!mounted) return;
                        // The sheet's dismissal — any dismissal — ends
                        // the pick: the cell's highlight goes with it,
                        // whatever way the sheet was closed.
                        if (_pickingSlot == picking) setState(() => _pickingSlot = null);
                        if (_sheetFor == picking) _sheetFor = null;
                      }),
                    );
                  });
                }
                return _wall(wall, slots, playback);
              },
            ),
          ),
        ],
      ),
    );
  }

  /// The page's toolbar: the arrangements, the pill naming the pane that
  /// owns the sound, and — once a pane plays — mute-all and pause-all, with
  /// the danmaku hint and the add action at the row's right end. A narrow
  /// window folds everything into the shell's head-line more menu.
  Widget _header(
    MultiviewState wall,
    MultiviewPlaybackShell playback, {
    required bool hasPanes,
    required String? audibleName,
  }) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final controls = ref.read(multiviewPlaybackProvider.notifier);
    final selected = playback.selected;
    // The app-wide mute is a second reason the wall can be silent; the
    // button reflects either and clears both in one press.
    final globallyMuted = ref.watch(playbackSettingsProvider.select((settings) => settings.globalMute));
    final hasPlaying = ref.watch(
      multiviewPlaybackProvider.select(
        (state) => state.panes.values.any((pane) => pane.stage == MultiviewPaneStage.playing),
      ),
    );
    final anyPlaying = ref.watch(
      multiviewPlaybackProvider.select(
        (state) => state.panes.values.any((pane) => pane.stage == MultiviewPaneStage.playing && !pane.paused),
      ),
    );
    final wallMuted = playback.allMuted || globallyMuted;
    final layout = DsSegmentedControl<MultiviewLayout>(
      segments: [
        for (final arrangement in MultiviewLayout.values)
          DsSegment(value: arrangement, label: Text(_arrangementLabel(arrangement))),
      ],
      value: wall.layout,
      semanticLabel: t.multiview.layoutLabel,
      onChanged: (arrangement) {
        setState(() => _swapSource = null);
        unawaited(ref.read(multiviewProvider.notifier).setLayout(arrangement));
      },
    );
    // The focus pill names the pane that owns the sound and opens the
    // picker on it, so replacing what plays there moves the sound with the
    // pane.
    final audibleFocus = selected == null || audibleName == null || audibleName.isEmpty
        ? null
        : _AudibleFocusButton(
            name: audibleName,
            semanticLabel: t.multiview.audibleFocus,
            onPressed: () => _pickForSlot(selected),
          );
    final addRoom = DsButton(
      variant: DsButtonVariant.primary,
      size: DsSize.sm,
      semanticLabel: t.multiview.addRoom,
      leading: const DsIcon(DsIcons.plus, size: 14),
      onPressed: _addRoom,
      child: Text(t.multiview.addRoom),
    );
    final switches = [
      if (hasPanes)
        _ToolbarButton(
          iconAsset: wallMuted ? 'assets/icons/volume-muted.svg' : 'assets/icons/volume.svg',
          semanticLabel: wallMuted ? t.multiview.unmuteAll : t.multiview.muteAll,
          active: wallMuted,
          onPressed: () {
            // The global switch outranks the wall's own: while it mutes, the
            // fix is clearing it, not flipping the wall's flag under it.
            if (globallyMuted) {
              unawaited(ref.read(playbackSettingsProvider.notifier).setGlobalMute(value: false));
            } else {
              controls.toggleMuteAll();
            }
          },
        ),
      if (hasPlaying)
        _ToolbarButton(
          iconAsset: anyPlaying ? 'assets/icons/pause.svg' : 'assets/icons/play.svg',
          semanticLabel: anyPlaying ? t.multiview.pauseAll : t.multiview.resumeAll,
          active: !anyPlaying,
          onPressed: () => unawaited(controls.togglePauseAll()),
        ),
    ];
    // A stacked toolbar hands the arrangements and playback verbs to the
    // shell's head line; the page keeps only the wall below.
    if (PageLayoutScope.isNarrow(context)) {
      void chooseLayout(MultiviewLayout arrangement) {
        setState(() => _swapSource = null);
        unawaited(ref.read(multiviewProvider.notifier).setLayout(arrangement));
      }

      void toggleMute() {
        if (globallyMuted) {
          unawaited(ref.read(playbackSettingsProvider.notifier).setGlobalMute(value: false));
        } else {
          controls.toggleMuteAll();
        }
      }

      final layoutChoice = DsButton(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: t.multiview.layoutLabel,
        leading: const DsIcon(DsIcons.layoutGrid, size: 16),
        onPressed: () async {
          final picked = await showChoiceDialog<MultiviewLayout>(
            context: context,
            title: t.multiview.layoutLabel,
            value: wall.layout,
            options: [
              for (final arrangement in MultiviewLayout.values)
                DsSelectOption(value: arrangement, label: _arrangementLabel(arrangement)),
            ],
          );
          if (picked != null && context.mounted) chooseLayout(picked);
        },
        child: Text(_arrangementLabel(wall.layout)),
      );
      return PageHeadActionsScope(
        owner: NavigationItem.multiview,
        actions: [
          addRoom,
          layoutChoice,
          if (hasPanes)
            DsButton.icon(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              semanticLabel: wallMuted ? t.multiview.unmuteAll : t.multiview.muteAll,
              icon: DsIcon(wallMuted ? DsIcons.volumeOff : DsIcons.volume, size: 16),
              onPressed: toggleMute,
            ),
          ?audibleFocus,
          if (hasPlaying)
            DsButton.icon(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              semanticLabel: anyPlaying ? t.multiview.pauseAll : t.multiview.resumeAll,
              icon: DsIcon(anyPlaying ? DsIcons.pause : DsIcons.play, size: 16),
              onPressed: () => unawaited(controls.togglePauseAll()),
            ),
        ],
        child: const SizedBox.shrink(),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final playbackLayout = _layoutOf(context, constraints);
        if (playbackLayout.containerSize.width < 560) {
          return Wrap(
            spacing: DsSpace.s8,
            runSpacing: DsSpace.s6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [layout, ?audibleFocus, ...switches, addRoom],
          );
        }
        // The reference's 44 px toolbar line: the arrangements and the
        // wall's switches left, the danmaku hint and the add action right,
        // the stretch between the two groups the row's own.
        return ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              layout,
              ?audibleFocus,
              ...switches,
              const Spacer(),
              Flexible(
                child: Text(
                  t.multiview.danmakuHint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.small.copyWith(color: colors.textSubtle),
                ),
              ),
              addRoom,
            ],
          ),
        );
      },
    );
  }

  /// One pane's data: its place in the wall, the identity it holds and the
  /// room that identity resolves to.
  _Slot _slotOf(int index, String? key, LiveRoom? followed, LiveRoom? played) {
    final room = followed ?? played;
    return (index: index, key: key, room: room, title: _slotTitle(key, room), platform: _slotPlatform(key, room));
  }

  /// The pane's platform's badge text (the brand without the 直播 suffix),
  /// the title tag's first word; a pane whose site is gone falls back to the
  /// raw id, an empty pane to nothing.
  String _slotPlatform(String? key, LiveRoom? room) {
    final at = key?.indexOf(':') ?? -1;
    final id = room?.ref.platform ?? (key == null || at < 0 ? '' : key.substring(0, at));
    if (id.isEmpty) return '';
    final site = ref.read(sitesProvider).getById(id);
    return site == null ? id : localizedSiteShortName(site);
  }

  /// The wall: the layout's grid of panes, each an equal share of the
  /// body's width and height; the 1+3 arrangement instead gives its
  /// selected pane the large place and the other three a rail.
  Widget _wall(MultiviewState wall, List<_Slot> slots, MultiviewPlaybackShell playback) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        PageLayoutScope.insetOf(context),
        DsSpace.s4,
        PageLayoutScope.insetOf(context),
        DsSpace.s20,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final layout = _layoutOf(context, constraints);
          // Tight windows tighten the gaps before the panes give up
          // anything else.
          final gap = layout.containerSize.width < 560 ? DsSpace.s4 : DsSpace.s8;
          if (wall.layout == MultiviewLayout.focus) {
            return _focusWall(slots, playback, gap, layout);
          }
          final (columns, rows) = _gridOf(wall.layout, wide: layout.facts!.area.orientation == Orientation.landscape);
          return Column(
            spacing: gap,
            children: [
              for (var row = 0; row < rows; row++)
                Expanded(
                  child: Row(
                    spacing: gap,
                    children: [
                      for (var column = 0; column < columns; column++)
                        Expanded(child: _pane(slots, playback, row * columns + column)),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// The 1+3 wall: the selected pane large, the other three in a rail
  /// beside it (or below it when that leaves the large pane more room).
  /// A tap on a small pane selects it, so it moves into the large place.
  Widget _focusWall(List<_Slot> slots, MultiviewPlaybackShell playback, double gap, PlaybackLayout layout) {
    final largeAt = _largeSlot(slots, playback);
    final smalls = [
      for (final slot in slots)
        if (slot.index != largeAt) slot.index,
    ];
    final side = _focusSideRail(layout, gap);
    final large = Expanded(flex: 3, child: _pane(slots, playback, largeAt));
    final rail = Expanded(
      child: side
          ? Column(
              spacing: gap,
              children: [for (final at in smalls) Expanded(child: _pane(slots, playback, at))],
            )
          : Row(
              spacing: gap,
              children: [for (final at in smalls) Expanded(child: _pane(slots, playback, at))],
            ),
    );
    return side ? Row(spacing: gap, children: [large, rail]) : Column(spacing: gap, children: [large, rail]);
  }

  /// The pane that fills the large place: the audible one while it holds a
  /// room, the first assigned one otherwise, and slot 0 for an empty wall.
  int _largeSlot(List<_Slot> slots, MultiviewPlaybackShell playback) {
    final selected = playback.selected;
    if (selected != null && selected >= 0 && selected < slots.length && slots[selected].key != null) {
      return selected;
    }
    for (final slot in slots) {
      if (slot.key != null) return slot.index;
    }
    return 0;
  }

  /// Whether the small panes sit beside the large one: whichever of the
  /// rail and the bottom row lets the large pane be wider (the
  /// reference's `WallGeometry.focus`).
  static bool _focusSideRail(PlaybackLayout layout, double gap) {
    final width = layout.containerSize.width;
    final height = layout.availableHeight;
    if (!width.isFinite || !height.isFinite) return true;
    // Below: w is a small pane's width.
    final belowByWidth = (width - gap * 2) / 3;
    final belowByHeight = ((height - gap) * 16 / 9 - gap * 2) / 4;
    final below = math.max(0, math.min(belowByWidth, belowByHeight));
    final belowLarge = below * 3 + gap * 2;
    // Beside: s is a small pane's height.
    final besideByWidth = ((width - gap) * 9 / 16 - gap * 2) / 4;
    final besideByHeight = (height - gap * 2) / 3;
    final beside = math.max(0, math.min(besideByWidth, besideByHeight));
    final besideLarge = (beside * 3 + gap * 2) * 16 / 9;
    return besideLarge > belowLarge;
  }

  /// The (columns, rows) a layout's pane count fills (the 1+3 arrangement
  /// lays itself out and never asks).
  static (int, int) _gridOf(MultiviewLayout layout, {required bool wide}) => switch (layout) {
    MultiviewLayout.single => (1, 1),
    MultiviewLayout.dual => (2, 1),
    MultiviewLayout.quad || MultiviewLayout.focus => (2, 2),
    // Four across when the wall is wide, stacked when it is tall.
    MultiviewLayout.strip => wide ? (4, 1) : (1, 4),
  };

  /// One pane of the wall, wired to the page's handlers.
  Widget _pane(List<_Slot> slots, MultiviewPlaybackShell playback, int at) {
    final slot = slots[at];
    return _PaneTile(
      slot: slot,
      selected: playback.selected == slot.index,
      swapSource: _swapSource,
      picking: _pickingSlot == slot.index,
      onPick: () => _pickForSlot(slot.index),
      onSelect: () => ref.read(multiviewPlaybackProvider.notifier).select(slot.index, promote: true),
      onPause: () => unawaited(ref.read(multiviewPlaybackProvider.notifier).togglePause(slot.index)),
      onOpen: () => unawaited(_openSlot(slot.key, slot.room)),
      onRetry: () => unawaited(ref.read(multiviewPlaybackProvider.notifier).retry(slot.index)),
      onClear: () => _clearSlot(slot.index),
      onSwapStart: () => setState(() => _swapSource = slot.index),
      onSwapWith: () => _handleSwapTap(slot.index),
    );
  }

  /// The pane's title: the room's own title, or the identity a pane holds
  /// whose room left the follows (the pane keeps its place until cleared).
  String _slotTitle(String? key, LiveRoom? room) {
    if (room != null) return room.content.title;
    if (key == null) return '';
    final at = key.indexOf(':');
    final platform = at < 0 ? key : key.substring(0, at);
    final roomId = at < 0 ? '' : key.substring(at + 1);
    final site = ref.read(sitesProvider).getById(platform);
    return '${site == null ? platform : localizedSiteName(site)} · $roomId';
  }

  /// Opens the room a pane holds above the shell. The wall's engines are
  /// released first (the room page plays the sound now) and start again when
  /// the room closes back onto this page.
  Future<void> _openSlot(String? key, LiveRoom? room) async {
    if (key == null) return;
    final at = key.indexOf(':');
    if (at < 0) return;
    final platform = room?.ref.platform ?? key.substring(0, at);
    final roomId = room?.ref.roomId ?? key.substring(at + 1);
    final playback = ref.read(multiviewPlaybackProvider.notifier)..setActive(active: false);
    await openRoom(context, platform: platform, roomId: roomId, room: room);
    if (!mounted) return;
    playback.setActive(active: TickerMode.valuesOf(context).enabled);
  }

  /// Empties a pane; a pending swap that starts here ends too.
  void _clearSlot(int index) {
    setState(() {
      if (_swapSource == index) _swapSource = null;
    });
    unawaited(ref.read(multiviewProvider.notifier).clearSlot(index));
  }

  /// A tap on a pane while a swap is pending: the source pane cancels,
  /// any other pane exchanges its room with the source's (an empty one
  /// receives it).
  void _handleSwapTap(int index) {
    final source = _swapSource;
    setState(() => _swapSource = null);
    if (source == null || source == index) return;
    unawaited(ref.read(multiviewProvider.notifier).swapSlots(source, index));
  }

  /// A wall that has never been arranged opens with its picker on the
  /// first empty cell: an empty wall with nothing to look at is the one
  /// case where the picker is the page's subject. A narrow window picks in
  /// a sheet, and a sheet rising to meet a page that is still settling is
  /// an interruption, not an invitation — there the empty panes invite on
  /// their own.
  void _openDockForFirstEmptyCell(MultiviewState wall) {
    if (_dockConsidered) return;
    _dockConsidered = true;
    if (_pickingSlot != null) return;
    if (wall.slots.every((slot) => slot != null)) return;
    final at = wall.slots.indexOf(null);
    if (at < 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _pickingSlot != null) return;
      // The width decides here, after the frame's layout, not at build
      // time: the frame that first finds the wall ready has never run the
      // body's LayoutBuilder — the skeleton above it returns early — so
      // the width at build time is still the unset default, read as wide,
      // and a narrow window would find a sheet rising on its own.
      if (!_docksBesideWall) return;
      setState(() => _pickingSlot = at);
    });
  }

  /// Opens the picker for slot [index]: beside the wall on a wide window —
  /// the cell a pick lands in stays visible — and as a sheet over the wall
  /// on a narrow one, where a dock under the wall would take the height
  /// the pictures need. Which of the two is the body's own measure, decided
  /// where the body is laid out (see the build's LayoutBuilder).
  void _pickForSlot(int index) {
    setState(() => _pickingSlot = index);
  }

  /// The sheet that picks a room for slot [index] on a narrow window. One
  /// pick per open: a phone fills a wall in opens, not in a running list.
  Future<void> _openPickerSheet(int index) {
    final t = context.t;
    return showAppPanel<void>(
      context: context,
      detents: const [0.7, 1],
      builder: (context) => AppPanel(
        title: Text(t.multiview.pickerTitle(index: index + 1)),
        scrollable: false,
        child: _PanePickerBody(
          slotIndex: index,
          onAssign: (room) {
            Navigator.of(context).pop();
            unawaited(_assignFromSheet(index, room));
          },
        ),
      ),
    );
  }

  /// Puts [room] in slot [index] from the sheet and ends the pick.
  Future<void> _assignFromSheet(int index, LiveRoom room) async {
    await ref.read(multiviewProvider.notifier).assign(index, room);
    if (!mounted) return;
    setState(() => _pickingSlot = null);
  }

  /// The toolbar's add action: the picker opens on the first empty cell; a
  /// full wall says so instead of pointing at a cell that is not there.
  void _addRoom() {
    final at = ref.read(multiviewProvider).slots.indexOf(null);
    if (at < 0) {
      showDsToast(context: context, title: context.t.multiview.wallFull);
      return;
    }
    _pickForSlot(at);
  }

  /// Puts [room] in slot [index] and moves the dock to the next empty
  /// cell — filling a wall is a run of picks, not one — closing it
  /// once the wall is full.
  Future<void> _assign(int index, LiveRoom room) async {
    await ref.read(multiviewProvider.notifier).assign(index, room);
    if (!mounted) return;
    setState(() => _pickingSlot = _nextFreeSlot(index));
  }

  /// The next cell with nothing in it, after [after]; null when the
  /// wall is full, which is where the dock closes itself.
  int? _nextFreeSlot(int after) {
    final slots = ref.read(multiviewProvider).slots;
    for (var index = after + 1; index < slots.length; index++) {
      if (slots[index] == null) return index;
    }
    for (var index = 0; index < after; index++) {
      if (slots[index] == null) return index;
    }
    return null;
  }
}

/// One pane's place in the wall: the slot, the identity it holds (null for
/// an empty pane), the room that identity resolves to, its title, and its
/// platform's badge text.
typedef _Slot = ({int index, String? key, LiveRoom? room, String title, String platform});

/// One pane of the wall: an assigned one plays its room edge to edge, with
/// its title on a glass tag at the top left, its controls on a glass island
/// at the top right, and the stream facts on a glass badge at the bottom
/// left — a full pane is a picture, and a picture carries no frame of its
/// own; the ring appears when it is hovered, owns the sound, or starts a
/// swap. An empty one is a solid slot: the theme's control surface, a
/// hairline edge, a circled invite and its number — a place in the grid the
/// viewer can name, not a dashed hole. A pane narrower than the whole
/// island keeps sound, more and close; the menu carries pause, swap and
/// open. The pane's own measure decides, whichever arrangement produced
/// it. While a swap is pending ([swapSource]), every pane joins in — the
/// source rings and each tap elsewhere exchanges.
final class _PaneTile extends ConsumerWidget {
  const _PaneTile({
    required this.slot,
    required this.selected,
    required this.swapSource,
    required this.picking,
    required this.onPick,
    required this.onSelect,
    required this.onPause,
    required this.onOpen,
    required this.onRetry,
    required this.onClear,
    required this.onSwapStart,
    required this.onSwapWith,
  });

  /// The pane's data: its place in the wall, the identity it holds and
  /// the room that identity resolves to.
  final _Slot slot;

  /// Whether this pane owns the sound.
  final bool selected;

  /// The pane a pending swap starts from, null while none is pending.
  final int? swapSource;

  /// Whether the picker is choosing for this cell right now.
  final bool picking;

  final VoidCallback onPick;
  final VoidCallback onSelect;
  final VoidCallback onPause;
  final VoidCallback onOpen;
  final VoidCallback onRetry;
  final VoidCallback onClear;
  final VoidCallback onSwapStart;
  final VoidCallback onSwapWith;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final fit = ref.watch(playbackSettingsProvider.select((settings) => settings.fit.boxFit));
    final playback = ref.watch(multiviewPanePlaybackProvider(slot.index));
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final paneInset = DsTheme.sizesOf(context).minTapTarget > 26 ? 0.0 : DsSpace.s6;
    final assigned = slot.key != null;
    final swapping = swapSource != null;
    final isSource = swapSource == slot.index;
    // The stream facts, bottom-left: what plays and on which line, hidden
    // whole while the pane has no stream to name.
    final pane = playback;
    final streamNote = pane == null || pane.stage != MultiviewPaneStage.playing || pane.quality == null
        ? null
        : [
            pane.quality!.displayLabel,
            if (pane.lines.length > 1) t.player.lineNumber(n: pane.lineIndex + 1),
          ].join(' · ');
    return DsPressable(
      onPressed: swapping
          ? onSwapWith
          : assigned
          ? onSelect
          : onPick,
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        // A full pane is a picture — no frame while it rests; the ring is
        // the pointer's, the sound's or the swap's. An empty pane keeps a
        // hairline edge at rest so the grid's slots stay legible, and the
        // accent when the picker or a swap is aiming at it.
        final List<DsShadow> shadows;
        if (assigned) {
          final ring = isSource
              ? colors.channel
              : selected
              ? colors.accent
              : lit
              ? colors.border
              : null;
          shadows = [if (ring case final color?) DsShadow.innerRing(color, width: isSource || selected ? 2 : 1)];
        } else {
          shadows = swapping || picking
              ? [DsShadow.innerRing(colors.accent, width: 2)]
              : [DsShadow.innerRing(colors.border)];
        }
        // DsBoxDecoration paints corners but cannot clip: the Container
        // asks a decoration for its clip path when clipBehavior is set, and
        // DsBoxDecoration refuses that. The clip therefore lives above it.
        return ClipRRect(
          borderRadius: BorderRadius.circular(theme.radii.card),
          child: Container(
            decoration: DsBoxDecoration(
              color: colors.control,
              borderRadius: BorderRadius.circular(theme.radii.card),
              shadows: shadows,
            ),
            child: assigned
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      _picture(context, colors, theme, lit, fit: fit, playback: pane),
                      // One row holds both floating pieces, so a long
                      // title yields to the island instead of sliding
                      // under it. The island's set answers the pane's own
                      // measure, taken after this frame's layout: a small
                      // pane keeps the pair that matters — the sound and
                      // the way out — and a pressable's minimum tap
                      // target is what the buttons really measure, wide
                      // on touch density however thin the icon paints.
                      PositionedDirectional(
                        top: DsSpace.s6,
                        start: paneInset,
                        end: paneInset,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final tap = DsTheme.sizesOf(context).minTapTarget;
                            final touch = tap > 26;
                            final button = touch ? tap : 26.0;
                            // Touch targets keep their full 44 px even when
                            // the painted icons and island chrome compact.
                            final islandGap = touch ? 0.0 : DsSpace.s3;
                            const border = 2.0;
                            final islandChrome = border + (touch ? 0 : DsSpace.s3 * 2);
                            final islandFull = border + DsSpace.s3 * 2 + button * 5 + DsSpace.s3 * 4;
                            final islandNarrow = islandChrome + button * 3 + islandGap * 2;
                            const rowSpacing = DsSpace.s6;
                            // Padding and border survive even when both words
                            // ellipsize; the platform gap is present only when
                            // that badge exists.
                            final tagFloor = 2.0 + DsSpace.s8 * 2 + (slot.platform.isNotEmpty ? DsSpace.s6 : 0.0);
                            final wholeSetFits = constraints.maxWidth >= islandFull + rowSpacing + tagFloor;
                            final tagFits = constraints.maxWidth >= islandNarrow + rowSpacing + tagFloor;
                            final island = _PaneIsland(
                              compact: !wholeSetFits,
                              buttons: [
                                _PaneIslandButton(
                                  icon: pane?.audible ?? false ? DsIcons.volume2 : DsIcons.volumeX,
                                  semanticLabel: t.multiview.setAudible,
                                  active: pane?.audible ?? false,
                                  onPressed: onSelect,
                                ),
                                // The middle three earn their place
                                // only on a pane wide enough to
                                // carry them beside a real tag.
                                if (wholeSetFits) ...[
                                  _PaneIslandButton(
                                    iconAsset: pane?.paused ?? false
                                        ? 'assets/icons/play.svg'
                                        : 'assets/icons/pause.svg',
                                    semanticLabel: pane?.paused ?? false ? t.multiview.playPane : t.multiview.pausePane,
                                    onPressed: onPause,
                                  ),
                                  _PaneIslandButton(
                                    icon: DsIcons.arrowLeftRight,
                                    semanticLabel: t.multiview.swapPane,
                                    active: isSource,
                                    onPressed: isSource ? onSwapWith : onSwapStart,
                                  ),
                                  _PaneIslandButton(
                                    icon: DsIcons.externalLink,
                                    semanticLabel: t.multiview.openRoom,
                                    onPressed: onOpen,
                                  ),
                                ] else
                                  _PaneMoreMenu(
                                    roomName: slot.title,
                                    paused: pane?.paused ?? false,
                                    swapSource: isSource,
                                    onPause: onPause,
                                    onSwapStart: onSwapStart,
                                    onSwapWith: onSwapWith,
                                    onOpen: onOpen,
                                  ),
                                _PaneIslandButton(
                                  icon: DsIcons.x,
                                  semanticLabel: t.multiview.clearPane,
                                  dangerHover: true,
                                  onPressed: onClear,
                                ),
                              ],
                            );
                            return Row(
                              spacing: tagFits ? rowSpacing : 0,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (tagFits) Flexible(child: _titleTag(theme)) else const Spacer(),
                                island,
                              ],
                            );
                          },
                        ),
                      ),
                      if (streamNote case final note?)
                        PositionedDirectional(
                          bottom: DsSpace.s6,
                          start: DsSpace.s6,
                          child: _PaneStreamBadge(text: note),
                        ),
                    ],
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      // The invitation, centred: a quiet glyph over the one
                      // word the cell needs — the accent speaks when the
                      // picker or a swap is aiming here, and the pointer
                      // tints the glyph.
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          spacing: DsSpace.s8,
                          children: [
                            DsIcon(
                              swapping ? DsIcons.arrowLeftRight : DsIcons.plus,
                              size: theme.sizes.iconLg,
                              color: swapping || picking
                                  ? colors.accentText
                                  : lit
                                  ? colors.text
                                  : colors.textSubtle,
                            ),
                            Text(
                              swapping
                                  ? t.multiview.swapHere
                                  : picking
                                  ? t.multiview.panePicking
                                  : t.multiview.addRoom,
                              style: theme.typography.caption.copyWith(
                                color: swapping || picking ? colors.accentText : colors.textMuted,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      // The cell's number, so the picker's "第 N 格"
                      // names a cell the viewer can see.
                      PositionedDirectional(
                        top: DsSpace.s8,
                        start: DsSpace.s12,
                        child: Text(
                          '${slot.index + 1}',
                          style: theme.typography.caption.copyWith(
                            color: swapping || picking ? colors.accentText : colors.textSubtle,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }

  /// The pane's picture: the live stream once an engine is attached, the
  /// room's cover while it opens or after a failure; a paused pane dims and
  /// says so, and a quality switch spins over the old picture while the new
  /// lines resolve.
  Widget _picture(
    BuildContext context,
    DsColors colors,
    DsThemeData theme,
    bool lit, {
    required BoxFit fit,
    required MultiviewPanePlayback? playback,
  }) {
    final handle = playback?.handle;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (handle != null)
          IgnorePointer(
            child: MediaPlayerView(
              handle: handle,
              fit: fit,
              backgroundColor: colors.overlay,
              // A wall of players pays for no capture boundary it never uses.
              captureBoundary: false,
            ),
          )
        else ...[
          _cover(colors, theme, lit),
          if (playback?.stage == MultiviewPaneStage.opening)
            const Center(child: DsSpinner(style: DsSpinnerStyle(size: 22))),
          if (playback?.stage == MultiviewPaneStage.failed) _failure(context, colors, theme, playback),
        ],
        if (handle != null && playback?.switching == true)
          const Positioned.fill(
            child: IgnorePointer(
              child: Center(child: DsSpinner(style: DsSpinnerStyle(size: 22))),
            ),
          ),
        if (handle != null && playback?.paused == true) _pausedBadge(context, theme),
      ],
    );
  }

  /// A paused pane: the picture dims under a small "paused" badge, as the
  /// reference's cells do.
  Widget _pausedBadge(BuildContext context, DsThemeData theme) {
    final t = context.t;
    return Positioned.fill(
      child: IgnorePointer(
        child: ColoredBox(
          color: OnVideoColors.dimLight,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Container(
                height: 26,
                padding: const EdgeInsetsDirectional.only(start: DsSpace.s8, end: DsSpace.s12),
                decoration: BoxDecoration(color: OnVideoColors.scrim, borderRadius: BorderRadius.circular(13)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: DsSpace.s6,
                  children: [
                    const DsIcon(DsIcons.pause, size: 14, color: OnVideoColors.foreground),
                    Text(
                      t.multiview.panePaused,
                      style: theme.typography.caption.copyWith(color: OnVideoColors.foreground),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The room's cover, cropped to fill the pane under the floating
  /// pieces; a room the follows no longer know shows the stand-in only.
  Widget _cover(DsColors colors, DsThemeData theme, bool lit) {
    final url = slot.room?.content.coverUrl ?? '';
    final fallback = ColoredBox(
      color: colors.channel,
      child: Center(
        child: DsIcon(DsIcons.tv, size: theme.sizes.iconLg, color: colors.textSubtle),
      ),
    );
    if (url.isEmpty) return fallback;
    return DsImage(
      image: cachedImage(url, policy: ImageCachePolicies.liveRoomCover),
      aspectRatio: 16 / 9,
      semanticLabel: slot.title,
      fallback: fallback,
      style: DsImageStyle(borderRadius: lit ? BorderRadius.zero : null),
    );
  }

  /// Why the pane is not playing, with a way to try again; the site's own
  /// words ride in the tooltip, the pane keeps its room.
  Widget _failure(BuildContext context, DsColors colors, DsThemeData theme, MultiviewPanePlayback? playback) {
    final t = context.t;
    return Positioned.fill(
      child: DsTooltip(
        message: playback?.error ?? t.multiview.paneFailed,
        child: ColoredBox(
          color: OnVideoColors.scrim,
          // A small pane may be shorter than the words and the button;
          // scaling down keeps them whole.
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.all(DsSpace.s8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: DsSpace.s6,
                  children: [
                    Text(
                      t.multiview.paneFailed,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.typography.caption.copyWith(color: colors.text),
                    ),
                    DsButton(
                      size: DsSize.sm,
                      semanticLabel: t.multiview.retryPane,
                      onPressed: onRetry,
                      child: Text(t.common.retry),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The pane's title tag, top-left: the platform's badge text and the
  /// room's own title on the pane glass, the way the room cards name their
  /// covers. It yields its width to the island beside it and ellipsizes.
  Widget _titleTag(DsThemeData theme) {
    final platform = slot.platform;
    return Container(
      constraints: const BoxConstraints(minHeight: 22),
      padding: const EdgeInsetsDirectional.only(start: DsSpace.s8, end: DsSpace.s8),
      decoration: BoxDecoration(
        color: _paneGlass,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: _paneGlassEdge),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Both words bend: a tiny cell must never see the tag paint
          // past its bounds, whatever the platform's name measures.
          if (platform.isNotEmpty) ...[
            Flexible(
              child: Text(
                platform,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.caption.copyWith(fontWeight: FontWeight.w700, color: OnVideoColors.foreground),
              ),
            ),
            const SizedBox(width: DsSpace.s6),
          ],
          Flexible(
            child: Text(
              slot.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(color: OnVideoColors.inkMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// The translucent glass the pane's floating pieces sit on. Dark enough to
/// read over any stream, light enough to see through; the hairline edge is
/// the pane-scale stand-in for the blur the room's big glass cards use —
/// a wall of live decoders pays for every filter it carries.
const Color _paneGlass = OnVideoColors.paneGlass;
const Color _paneGlassEdge = OnVideoColors.inkHover;

/// A pane's floating island, top-right: a strip of pane glass holding the
/// pane's small controls, so they ride over the picture instead of taking
/// a bar away from it.
final class _PaneIsland extends StatelessWidget {
  const _PaneIsland({required this.buttons, this.compact = false});

  /// The buttons, in order.
  final List<Widget> buttons;

  /// Removes horizontal chrome without shrinking any button's tap target.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: math.max(30, DsTheme.sizesOf(context).minTapTarget)),
      padding: EdgeInsetsDirectional.symmetric(horizontal: compact ? 0 : DsSpace.s3),
      decoration: BoxDecoration(
        color: _paneGlass,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _paneGlassEdge),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, spacing: compact ? 0 : DsSpace.s3, children: buttons),
    );
  }
}

/// One of the island's buttons: 26 px, the icon alone, a soft ink fill
/// around it when the pointer arrives.
final class _PaneIslandButton extends StatelessWidget {
  const _PaneIslandButton({
    required this.semanticLabel,
    required this.onPressed,
    this.icon,
    this.iconAsset,
    this.active = false,
    this.dangerHover = false,
  }) : assert((icon == null) != (iconAsset == null), 'give exactly one glyph source: icon or iconAsset');

  /// The icon shown.
  final DsIconData? icon;

  /// A bundled svg glyph drawn instead of [icon].
  final String? iconAsset;

  /// The name screen readers hear.
  final String semanticLabel;

  final VoidCallback onPressed;

  /// Whether the button marks a state (the pane owning the sound, a
  /// pending swap's source) and so stays strong when idle.
  final bool active;

  /// Whether hovering takes the danger tone (a destructive action).
  final bool dangerHover;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    return DsPressable(
      semanticLabel: semanticLabel,
      onPressed: onPressed,
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Container(
          width: 26,
          height: 26,
          decoration: DsBoxDecoration(
            color: lit ? OnVideoColors.inkHover : null,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Center(
            child: switch (iconAsset) {
              final String asset => SvgPicture.asset(
                asset,
                width: 14,
                height: 14,
                colorFilter: ColorFilter.mode(
                  lit && dangerHover
                      ? colors.danger.fill
                      : lit || active
                      ? OnVideoColors.foreground
                      : OnVideoColors.inkMuted,
                  BlendMode.srcIn,
                ),
              ),
              _ => DsIcon(
                icon!,
                size: 14,
                color: lit && dangerHover
                    ? colors.danger.fill
                    : lit || active
                    ? OnVideoColors.foreground
                    : OnVideoColors.inkMuted,
              ),
            },
          ),
        );
      },
    );
  }
}

/// The narrow pane's overflow: the three verbs a wider island draws for
/// themselves. Its nested pressable owns the tap, so opening the menu never
/// also selects the pane underneath.
final class _PaneMoreMenu extends StatelessWidget {
  const _PaneMoreMenu({
    required this.roomName,
    required this.paused,
    required this.swapSource,
    required this.onPause,
    required this.onSwapStart,
    required this.onSwapWith,
    required this.onOpen,
  });

  final String roomName;
  final bool paused;
  final bool swapSource;
  final VoidCallback onPause;
  final VoidCallback onSwapStart;
  final VoidCallback onSwapWith;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final label = '$roomName · ${t.common.more}';
    return DsMenuAnchor(
      semanticLabel: label,
      align: DsAlign.end,
      items: [
        DsMenuItem(
          leading: DsIcon(paused ? DsIcons.play : DsIcons.pause),
          label: Text(paused ? t.multiview.playPane : t.multiview.pausePane),
          onPressed: onPause,
        ),
        DsMenuItem(
          leading: const DsIcon(DsIcons.arrowLeftRight),
          label: Text(swapSource ? t.multiview.swapHere : t.multiview.swapPane),
          onPressed: swapSource ? onSwapWith : onSwapStart,
        ),
        DsMenuItem(leading: const DsIcon(DsIcons.externalLink), label: Text(t.multiview.openRoom), onPressed: onOpen),
      ],
      builder: (context, controller, _) => DsPressable(
        semanticLabel: label,
        onPressed: controller.toggle,
        builder: (context, states, _) {
          final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
          return DsFocusRing(
            focused: states.contains(WidgetState.focused),
            borderRadius: BorderRadius.circular(7),
            child: Container(
              width: 26,
              height: 26,
              decoration: DsBoxDecoration(
                color: lit ? OnVideoColors.inkHover : null,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Center(
                child: DsIcon(
                  DsIcons.ellipsis,
                  size: 14,
                  color: lit ? OnVideoColors.foreground : OnVideoColors.inkMuted,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A pane's stream badge, bottom-left: the quality and the line it plays
/// (「原画 · 线路 2」) on the pane glass. Nothing draws while the pane has
/// no stream facts to name.
final class _PaneStreamBadge extends StatelessWidget {
  const _PaneStreamBadge({required this.text});

  /// The joined note, e.g. 原画 · 线路 2.
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 20, maxWidth: 160),
      padding: const EdgeInsetsDirectional.only(start: DsSpace.s6, end: DsSpace.s8),
      alignment: AlignmentDirectional.center,
      decoration: BoxDecoration(
        color: _paneGlass,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _paneGlassEdge),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.typography.overline.copyWith(color: OnVideoColors.inkMuted),
      ),
    );
  }
}

/// The toolbar's sound-focus pill: an accent outline naming the pane that
/// owns the sound; pressing it opens the picker on that pane, so replacing
/// what plays there moves the sound with it.
final class _AudibleFocusButton extends StatelessWidget {
  const _AudibleFocusButton({required this.name, required this.semanticLabel, required this.onPressed});

  /// The audible pane's name, the pill's text.
  final String name;

  /// The name screen readers hear.
  final String semanticLabel;

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    return DsTooltip(
      message: semanticLabel,
      excludeFromSemantics: true,
      child: DsPressable(
        semanticLabel: semanticLabel,
        onPressed: onPressed,
        builder: (context, states, _) {
          final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
          return Container(
            constraints: BoxConstraints(minHeight: theme.sizes.sm, maxWidth: 220),
            padding: const EdgeInsetsDirectional.only(start: DsSpace.s8, end: DsSpace.s12),
            decoration: DsBoxDecoration(
              color: lit ? colors.accentTint : null,
              borderRadius: BorderRadius.circular(theme.sizes.sm / 2),
              shadows: [DsShadow.ring(colors.accent)],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: DsSpace.s6,
              children: [
                DsIcon(DsIcons.volume2, size: 14, color: colors.accent),
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(fontWeight: FontWeight.w600, color: colors.accentText),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// A toolbar switch: an icon alone in the header, filled while its state is
/// on (mute-all, pause-all), with the words in a tooltip.
final class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.semanticLabel,
    required this.onPressed,
    this.icon,
    this.iconAsset,
    this.active = false,
  }) : assert((icon == null) != (iconAsset == null), 'give exactly one glyph source: icon or iconAsset');

  /// The icon shown.
  final DsIconData? icon;

  /// A bundled svg glyph drawn instead of [icon].
  final String? iconAsset;

  /// The name screen readers hear and the pointer reads on hover.
  final String semanticLabel;

  final VoidCallback? onPressed;

  /// Whether the switch's state is on and so filled.
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    return DsTooltip(
      message: semanticLabel,
      excludeFromSemantics: true,
      child: DsPressable(
        semanticLabel: semanticLabel,
        onPressed: onPressed,
        selected: active,
        builder: (context, states, _) {
          final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
          return Container(
            width: theme.sizes.sm,
            height: theme.sizes.sm,
            decoration: DsBoxDecoration(
              color: active
                  ? colors.accentTint
                  : lit
                  ? colors.hover
                  : null,
              borderRadius: theme.radii.controlCorners(null, theme.sizes.sm),
            ),
            child: Center(
              child: switch (iconAsset) {
                final String asset => SvgPicture.asset(
                  asset,
                  width: theme.sizes.iconSm,
                  height: theme.sizes.iconSm,
                  colorFilter: ColorFilter.mode(active ? colors.accentText : colors.textMuted, BlendMode.srcIn),
                ),
                _ => DsIcon(icon!, size: theme.sizes.iconSm, color: active ? colors.accentText : colors.textMuted),
              },
            ),
          );
        },
      ),
    );
  }
}

/// Subscribes only the selected pane's controls to that pane's transport.
final class _SelectedPaneControls extends ConsumerWidget {
  const _SelectedPaneControls({required this.slot});

  final int slot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pane = ref.watch(multiviewPanePlaybackProvider(slot));
    if (pane == null || pane.stage != MultiviewPaneStage.playing) return const SizedBox.shrink();
    final controls = ref.read(multiviewPlaybackProvider.notifier);
    return _PaneControls(
      pane: pane,
      onPause: () => unawaited(controls.togglePause(slot)),
      onQuality: (quality) => unawaited(() async {
        final opened = await controls.selectQuality(slot, quality);
        if (!opened && context.mounted) {
          showDsToast(context: context, title: context.t.multiview.qualityFailed);
        }
      }()),
      onLine: (index) => unawaited(controls.selectLine(slot, index)),
      onVolume: (value) => unawaited(controls.setVolume(slot, value, commit: false)),
      onVolumeCommit: (value) => unawaited(controls.setVolume(slot, value)),
    );
  }
}

/// The selected pane's controls, under the toolbar: pause, quality, line and
/// volume. A pane's own settings are reached by selecting it — the audible
/// pane is the one the wall controls, as the reference's cell column does.
final class _PaneControls extends StatelessWidget {
  const _PaneControls({
    required this.pane,
    required this.onPause,
    required this.onQuality,
    required this.onLine,
    required this.onVolume,
    required this.onVolumeCommit,
  });

  final MultiviewPanePlayback pane;
  final VoidCallback onPause;
  final ValueChanged<LivePlayQuality> onQuality;
  final ValueChanged<int> onLine;

  /// Moves the slider while it drags.
  final ValueChanged<double> onVolume;

  /// Lands the slider's value when the finger lifts.
  final ValueChanged<double> onVolumeCommit;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final line = pane.lines.isEmpty ? null : pane.lines[pane.lineIndex.clamp(0, pane.lines.length - 1)];
    final pause = _ToolbarButton(
      icon: pane.paused ? DsIcons.play : DsIcons.pause,
      semanticLabel: pane.paused ? t.multiview.playPane : t.multiview.pausePane,
      onPressed: onPause,
    );
    final quality = _StreamChip(
      icon: DsIcons.gauge,
      label: pane.quality?.displayLabel ?? t.multiview.paneQuality,
      semanticLabel: t.multiview.paneQuality,
      enabled: !pane.switching && pane.qualities.isNotEmpty,
      items: [
        for (final quality in pane.qualities)
          DsMenuItem(
            label: Text(quality.displayLabel),
            checked: quality == pane.quality,
            onPressed: () => onQuality(quality),
          ),
      ],
    );
    final lineChip = pane.lines.length > 1
        ? _StreamChip(
            icon: DsIcons.route,
            label: line?.lineLabel ?? t.player.lineNumber(n: pane.lineIndex + 1),
            semanticLabel: t.player.line,
            enabled: !pane.switching,
            items: [
              for (final (index, option) in pane.lines.indexed)
                DsMenuItem(
                  label: Text(option.lineLabel ?? t.player.lineNumber(n: index + 1)),
                  checked: index == pane.lineIndex,
                  onPressed: () => onLine(index),
                ),
            ],
          )
        : null;
    final volume = Row(
      spacing: DsSpace.s8,
      children: [
        DsTooltip(
          message: t.player.volume,
          excludeFromSemantics: true,
          child: DsIcon(DsIcons.volume, size: theme.sizes.iconSm, color: colors.textMuted),
        ),
        Expanded(
          child: _PaneVolume(
            value: pane.volume,
            semanticLabel: t.player.volume,
            onChanged: onVolume,
            onCommitted: onVolumeCommit,
          ),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        // The pane's switches and its slider cannot share one row down to
        // the window's 300 px floor — two capped chips, the pause switch
        // and the gaps already total ~430 px — so below that the switches
        // wrap and the volume takes the line beneath.
        if (constraints.maxWidth < 440) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DsSpace.s8,
            children: [
              Wrap(
                spacing: DsSpace.s8,
                runSpacing: DsSpace.s8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [pause, quality, ?lineChip],
              ),
              volume,
            ],
          );
        }
        // The volume row holds an Expanded slider: only the fitted row's
        // remaining space gives it the bounded width that asks for — loose
        // in an outer row it would meet unbounded constraints and die.
        return Row(
          spacing: DsSpace.s8,
          children: [
            pause,
            quality,
            ?lineChip,
            const SizedBox(width: DsSpace.s4),
            Expanded(child: volume),
          ],
        );
      },
    );
  }
}

/// A compact menu over one of the pane's stream dimensions: its current
/// choice, a chevron and the catalogue in a menu; disabled while the pane
/// switches quality.
final class _StreamChip extends StatelessWidget {
  const _StreamChip({
    required this.icon,
    required this.label,
    required this.semanticLabel,
    required this.items,
    this.enabled = true,
  });

  final DsIconData icon;
  final String label;
  final String semanticLabel;
  final List<Widget> items;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    Widget chip({required bool lit}) => ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 180),
      child: Container(
        height: theme.sizes.sm,
        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8),
        decoration: DsBoxDecoration(
          color: lit ? colors.hover : null,
          borderRadius: theme.radii.controlCorners(null, theme.sizes.sm),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s4,
          children: [
            DsIcon(icon, size: theme.sizes.iconSm, color: enabled ? colors.textMuted : colors.textSubtle),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.caption.copyWith(color: enabled ? colors.text : colors.textSubtle),
              ),
            ),
            if (enabled) DsIcon(DsIcons.chevronDown, size: 12, color: colors.textMuted),
          ],
        ),
      ),
    );
    if (!enabled) return chip(lit: false);
    return DsMenuAnchor(
      semanticLabel: semanticLabel,
      items: items,
      builder: (context, controller, _) => DsPressable(
        semanticLabel: semanticLabel,
        onPressed: controller.toggle,
        builder: (context, states, _) =>
            chip(lit: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)),
      ),
    );
  }
}

/// The selected pane's volume: the slider follows the finger; the engine is
/// told every step, the wall rebuilds only when the finger lifts.
final class _PaneVolume extends StatefulWidget {
  const _PaneVolume({
    required this.value,
    required this.semanticLabel,
    required this.onChanged,
    required this.onCommitted,
  });

  final double value;
  final String semanticLabel;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onCommitted;

  @override
  State<_PaneVolume> createState() => _PaneVolumeState();
}

final class _PaneVolumeState extends State<_PaneVolume> {
  double? _dragging;

  @override
  Widget build(BuildContext context) {
    final value = (_dragging ?? widget.value).clamp(0.0, 1.0);
    return DsSlider(
      value: value,
      semanticLabel: widget.semanticLabel,
      onChanged: (next) {
        setState(() => _dragging = next);
        widget.onChanged(next);
      },
      onChangeEnd: (next) {
        setState(() => _dragging = null);
        widget.onCommitted(next);
      },
    );
  }
}

/// The picker dock beside the wall: the followed rooms and the watched
/// ones, in a panel next to the panes rather than over them — the cell a
/// pick lands in stays visible while the list is read. The header names
/// the cell and carries the close; the hint lives on its own quiet line;
/// the list itself is [_PanePickerBody], the same body the narrow window's
/// sheet hosts.
final class _PanePickerDock extends StatelessWidget {
  const _PanePickerDock({required this.slotIndex, required this.onAssign, required this.onClose});

  /// The pane (0-based) the picked room lands in.
  final int slotIndex;

  /// Hands the picked room to the wall.
  final void Function(LiveRoom room) onAssign;

  /// Closes the dock.
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Container(
      decoration: DsBoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(theme.radii.card),
        shadows: [DsShadow.innerRing(colors.border)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s8, DsSpace.s6, DsSpace.s3),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    t.multiview.pickerTitle(index: slotIndex + 1),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.bodyStrong.copyWith(color: colors.text),
                  ),
                ),
                DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  semanticLabel: t.common.close,
                  onPressed: onClose,
                  icon: const DsIcon(DsIcons.x, size: 16),
                ),
              ],
            ),
          ),
          // The hint on its own quiet line, where it can say a whole
          // sentence instead of bending inside the header's row.
          Padding(
            padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s3, DsSpace.s12, DsSpace.s6),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                t.multiview.pickerHint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.caption.copyWith(color: colors.textSubtle),
              ),
            ),
          ),
          Expanded(
            child: _PanePickerBody(slotIndex: slotIndex, onAssign: onAssign),
          ),
        ],
      ),
    );
  }
}

/// The picker's working part — the follows/history tabs, the search field
/// and the room rows — shared by the wide dock beside the wall and the
/// narrow window's sheet. One row per identity, no duplicates; the search
/// narrows by title, streamer, room id or platform; a room already on the
/// wall names its pane instead of moving.
final class _PanePickerBody extends ConsumerStatefulWidget {
  const _PanePickerBody({required this.slotIndex, required this.onAssign});

  /// The pane (0-based) the picked room lands in.
  final int slotIndex;

  /// Hands the picked room to the wall.
  final void Function(LiveRoom room) onAssign;

  @override
  ConsumerState<_PanePickerBody> createState() => _PanePickerBodyState();
}

final class _PanePickerBodyState extends ConsumerState<_PanePickerBody> {
  /// The filter's current words.
  String _query = '';

  /// Which list the picker is showing: follows, or what was watched.
  bool _fromHistory = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    // Only the chosen tab owns this picker's loading and failure: a broken
    // history store must not block follows, nor a broken follows store history.
    final source = _fromHistory
        ? ref.watch(
            historyProvider.select(
              (history) =>
                  (ready: history.ready, error: history.error, rooms: [for (final (room, _) in history.records) room]),
            ),
          )
        : ref.watch(
            followsProvider.select((follows) => (ready: follows.ready, error: follows.error, rooms: follows.rooms)),
          );
    final wall = ref.watch(multiviewProvider);
    final shown = <String, int>{};
    for (var index = 0; index < wall.slots.length; index++) {
      final key = wall.slots[index];
      if (key != null && index != widget.slotIndex) shown[key] = index;
    }
    // One row per identity, no duplicates: a room followed and watched
    // still appears once, in whichever list the tab is showing.
    final rooms = <LiveRoom>[];
    final seen = <String>{};
    for (final room in source.rooms) {
      if (seen.add(room.ref.identityKey)) rooms.add(room);
    }
    final needle = _query.trim().toLowerCase();
    final visible = needle.isEmpty
        ? rooms
        : [
            for (final room in rooms)
              if (_matches(room, needle)) room,
          ];
    final loading = !source.ready;
    final error = source.error;
    final Widget content;
    if (error != null) {
      content = Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.cloudOff),
          title: Text(t.common.loadFailed),
          description: Text(error),
          actions: [
            DsButton(
              onPressed: () {
                if (_fromHistory) {
                  ref
                    ..invalidate(historyRepositoryProvider)
                    ..invalidate(historyProvider);
                } else {
                  ref
                    ..invalidate(followRepositoryProvider)
                    ..invalidate(followsProvider);
                }
              },
              child: Text(t.common.retry),
            ),
          ],
        ),
      );
    } else if (loading) {
      content = const Padding(padding: EdgeInsets.all(DsSpace.s8), child: SkeletonRows(rows: 6));
    } else if (rooms.isEmpty) {
      content = Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.heart),
          title: Text(t.multiview.pickerEmptyTitle),
          description: Text(t.multiview.pickerEmptyHint),
        ),
      );
    } else if (visible.isEmpty) {
      content = Center(
        child: DsEmptyState(icon: const DsIcon(DsIcons.searchX), title: Text(t.multiview.pickerNoMatch)),
      );
    } else {
      content = ListView.builder(
        padding: const EdgeInsets.fromLTRB(DsSpace.s8, DsSpace.s3, DsSpace.s8, DsSpace.s8),
        itemCount: visible.length,
        itemBuilder: (context, index) {
          final room = visible[index];
          return _PickerRow(
            room: room,
            shownAt: shown[room.ref.identityKey],
            platformName: _platformName(context, ref, room.ref.platform),
            onTap: () {
              final shownAt = shown[room.ref.identityKey];
              if (shownAt != null) {
                showDsToast(
                  context: context,
                  title: t.multiview.alreadyShown(index: shownAt + 1),
                );
                return;
              }
              widget.onAssign(room);
            },
          );
        },
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s4, DsSpace.s12, DsSpace.s6),
          child: DsSegmentedControl<bool>(
            segments: [
              DsSegment(value: false, label: Text(t.multiview.pickerTabFollows)),
              DsSegment(value: true, label: Text(t.multiview.pickerTabHistory)),
            ],
            value: _fromHistory,
            semanticLabel: t.multiview.pickerTitle(index: widget.slotIndex + 1),
            onChanged: (value) => setState(() => _fromHistory = value),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s3, DsSpace.s12, DsSpace.s8),
          child: TvInputField(
            placeholder: t.multiview.pickerSearchShort,
            semanticLabel: t.multiview.pickerSearch,
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        Expanded(child: content),
      ],
    );
  }

  /// Whether [room] matches the picker's [needle] in any of its names.
  bool _matches(LiveRoom room, String needle) {
    final platform = _platformName(context, ref, room.ref.platform).toLowerCase();
    return room.content.title.toLowerCase().contains(needle) ||
        (room.anchor?.name ?? '').toLowerCase().contains(needle) ||
        room.ref.roomId.toLowerCase().contains(needle) ||
        room.ref.platform.toLowerCase().contains(needle) ||
        platform.contains(needle);
  }

  /// A platform id's display name, or the id itself when the registry
  /// does not know it.
  String _platformName(BuildContext context, WidgetRef ref, String platform) {
    final site = ref.read(sitesProvider).getById(platform);
    return site == null ? platform : localizedSiteName(site);
  }
}

/// One room in the picker: its cover as a small picture — a thumbnail says
/// in one glance what a platform letter never did — the title and its
/// anchor and platform beside it, and the pane it already sits in at the
/// row's end.
final class _PickerRow extends StatelessWidget {
  const _PickerRow({required this.room, required this.shownAt, required this.platformName, required this.onTap});

  /// The room the row offers.
  final LiveRoom room;

  /// The pane the room already sits in, null when it is free.
  final int? shownAt;

  /// The platform's display name, for the row's second line.
  final String platformName;

  /// Fired on the row: assigns the room, or names the pane it is in.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final title = room.content.title;
    final anchor = room.anchor?.name ?? '';
    final url = room.content.coverUrl;
    final thumb = ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: 64,
        height: 36,
        child: url.isEmpty
            ? ColoredBox(
                color: colors.channel,
                child: Center(child: DsIcon(DsIcons.tv, size: 14, color: colors.textSubtle)),
              )
            : DsImage(
                image: cachedImage(url, policy: ImageCachePolicies.liveRoomCover),
                aspectRatio: 16 / 9,
                semanticLabel: title,
                fallback: ColoredBox(
                  color: colors.channel,
                  child: Center(child: DsIcon(DsIcons.tv, size: 14, color: colors.textSubtle)),
                ),
              ),
      ),
    );
    return DsPressable(
      semanticLabel: title,
      onPressed: onTap,
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Container(
          constraints: const BoxConstraints(minHeight: 52),
          margin: const EdgeInsetsDirectional.only(bottom: DsSpace.s3),
          padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s8),
          decoration: DsBoxDecoration(color: lit ? colors.hover : null, borderRadius: BorderRadius.circular(8)),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              thumb,
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s3,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(fontWeight: FontWeight.w600, color: colors.text),
                    ),
                    Text(
                      [if (anchor.isNotEmpty) anchor else room.ref.roomId, platformName].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(color: colors.textSubtle),
                    ),
                  ],
                ),
              ),
              if (shownAt != null)
                DsBadge(
                  label: Text(context.t.multiview.shownIn(index: shownAt! + 1)),
                  dot: false,
                  style: const DsBadgeStyle(height: 18),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// The arrangement's own word on the tooltips, the screen reader and the
/// more menu.
String _arrangementLabel(MultiviewLayout arrangement) => switch (arrangement) {
  MultiviewLayout.single => '1×1',
  MultiviewLayout.dual => '1×2',
  MultiviewLayout.quad => '2×2',
  MultiviewLayout.focus => '1+3',
  MultiviewLayout.strip => '1×4',
};
