import 'dart:async' show Timer, unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart' show GoRouterHelper;
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_sites/live_sites.dart' show LivePlayQuality, LiveRoom, LiveRoomRefIdentity, LiveSite, LiveSiteRegistry, RoomContent;
import 'package:media_core/media_core.dart' show MediaPlayerView;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/live/favorites/favorites.dart';
import 'package:pure_live/modules/live/history/history.dart';
import 'package:pure_live/modules/live/multiview/multiview_controller.dart';
import 'package:pure_live/modules/live/multiview/multiview_playback.dart';
import 'package:pure_live/modules/live/multiview/multiview_search_handoff.dart';
import 'package:pure_live/modules/live/popular/popular_controller.dart' show popularCatalogProvider;
import 'package:pure_live/modules/live/search/room_search_picker.dart' show showRoomSearchPicker;
import 'package:pure_live/modules/live/search/search_controller.dart'
    show kSearchAllPlatforms, searchProvider, searchSiteIdProvider;
import 'package:pure_live/shared/shared.dart';

part 'multiview_picker.dart';
part 'multiview_toolbar.dart';
part 'multiview_wall.dart';

/// The multi-view wall supporting up to 9 concurrent live streams with visual
/// thumbnail layout selection (`auto`, 1×1, 1×2, 2×2, 1+3, 2×3, 1+5, 3×3, 1×4),
/// unified single-row focus & wall controls, drag-and-drop room placement and
/// pane swapping, and a 4-in-1 rapid room picker (Follows + one-tap Fill,
/// Popular, Global Search, History, and Paste Link / `site:id` direct add).
final class MultiviewPage extends ConsumerStatefulWidget {
  /// The multi-view page.
  const MultiviewPage({super.key});

  @override
  ConsumerState<MultiviewPage> createState() => _MultiviewPageState();
}

final class _MultiviewPageState extends ConsumerState<MultiviewPage> {
  /// The pane a pending click-swap starts from; null while none is pending.
  int? _swapSource;

  /// Whether the wall is the active branch on screen.
  bool _visible = false;

  /// Whether the room picker dock/sheet is currently open.
  bool _pickerOpen = false;

  /// Specific target slot when replacing/filling one cell, or null in free
  /// multi-add toggle mode.
  int? _pickingSlot;

  /// Whether the first ready wall has been inspected for auto-opening the dock.
  bool _dockConsidered = false;

  /// Whether the toolbar is hidden for an edge-to-edge cinema wall.
  bool _immersive = false;

  /// Guards against re-opening a narrow picker sheet during rebuilds.
  bool _sheetOpen = false;

  late final MultiviewPlaybackController _playbackNotifier;
  late final RemotePlaybackTarget _remoteTarget;

  @override
  void initState() {
    super.initState();
    _playbackNotifier = ref.read(multiviewPlaybackProvider.notifier);
    ref.listenManual(multiviewPlaybackProvider.select((state) => state.pendingRestore), (previous, next) {
      if (next && previous != true) unawaited(_askRestore());
    });
    ref.listenManual(multiviewSearchHandoffProvider, (_, _) => _takeHandoff());
    WidgetsBinding.instance.addPostFrameCallback((_) => _takeHandoff());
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

  void _stepSelection(int step) {
    final playback = ref.read(multiviewPlaybackProvider);
    final slots = playback.panes.keys.toList()..sort();
    if (slots.isEmpty) return;
    final at = playback.selected == null ? -step : slots.indexOf(playback.selected!);
    ref.read(multiviewPlaybackProvider.notifier).select(slots[(at + step + slots.length) % slots.length]);
  }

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

  Future<void> _assignFromSearch(LiveRoom room) async {
    _playbackNotifier.rememberRoom(room);
    final target = _pickingSlot;
    if (target != null) {
      await ref.read(multiviewProvider.notifier).assign(target, room);
      return;
    }
    final result = await ref.read(multiviewProvider.notifier).addRoom(room, maxPanes: _deviceMaxPanes);
    if (!mounted) return;
    if (result.slot == null) {
      showDsToast(context: context, title: context.t.multiview.wallFull, status: DsStatus.warning);
    } else if (result.upgraded) {
      final panes = ref.read(multiviewProvider).layout.panes;
      showDsToast(context: context, title: context.t.multiview.pickerUpgradedLayout(panes: panes));
    }
  }

  int get _deviceMaxPanes {
    final device = ref.read(adaptiveDeviceProvider);
    if (device.isTv) return 6;
    return kMultiviewMaxPanes;
  }

  @override
  void dispose() {
    playbackRemote.unregister(_remoteTarget);
    Timer.run(() => _playbackNotifier.setActive(active: false));
    super.dispose();
  }

  void _syncVisibility(bool visible) {
    if (visible == _visible) return;
    _visible = visible;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(multiviewPlaybackProvider.notifier).setActive(active: visible);
    });
  }

  bool get _isEditingText => FocusManager.instance.primaryFocus?.context?.widget is EditableText;

  void _leave() {
    if (!mounted) return;
    if (_immersive) {
      setState(() => _immersive = false);
      return;
    }
    if (_swapSource != null || _pickerOpen || _pickingSlot != null) {
      setState(() {
        _swapSource = null;
        _pickerOpen = false;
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
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): _leave,
        const SingleActivator(LogicalKeyboardKey.keyF): () {
          if (_isEditingText) return;
          setState(() => _immersive = !_immersive);
        },
        const SingleActivator(LogicalKeyboardKey.keyM): () {
          if (_isEditingText) return;
          ref.read(multiviewPlaybackProvider.notifier).toggleMuteAll();
        },
        for (var i = 0; i < 9; i++)
          SingleActivator(_digitKey(i)): () {
            if (_isEditingText) return;
            ref.read(multiviewPlaybackProvider.notifier).select(i, promote: true);
          },
      },
      child: child,
    ),
  );

  static LogicalKeyboardKey _digitKey(int zeroBased) => switch (zeroBased) {
    0 => LogicalKeyboardKey.digit1,
    1 => LogicalKeyboardKey.digit2,
    2 => LogicalKeyboardKey.digit3,
    3 => LogicalKeyboardKey.digit4,
    4 => LogicalKeyboardKey.digit5,
    5 => LogicalKeyboardKey.digit6,
    6 => LogicalKeyboardKey.digit7,
    7 => LogicalKeyboardKey.digit8,
    _ => LogicalKeyboardKey.digit9,
  };

  /// Whether the picker docks beside the wall. Uses the adaptive area width
  /// (shell body, excluding rail), falling back to laid-out RenderBox size.
  bool get _docksBesideWall {
    final areaWidth = AdaptiveLayoutScope.maybeOf(context)?.area.size.width;
    if (areaWidth != null) return areaWidth >= 760;
    final box = context.findRenderObject();
    final width = box is RenderBox && box.hasSize ? box.size.width : MediaQuery.sizeOf(context).width;
    return width >= 760;
  }

  PlaybackLayout _layoutOf(BuildContext context, BoxConstraints constraints) => PlaybackLayout.fromFacts(
    facts: AdaptiveLayoutScope.of(context),
    device: ref.watch(adaptiveDeviceProvider),
    containerSize: constraints.biggest,
    barWidth: constraints.maxWidth,
  );

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    _syncVisibility(
      TickerMode.valuesOf(context).enabled && ref.watch(selectedNavItemProvider) == NavigationItem.multiview,
    );
    final wall = ref.watch(multiviewProvider);
    if (wall.ready) _openDockForFirstEmptyCell(wall);
    if (!wall.ready) {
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

    final follows = ref.watch(followsProvider.select((state) => state.rooms));
    final playback = ref.watch(multiviewPlaybackShellProvider);
    final selected = playback.selected;
    final byIdentity = {for (final room in follows) room.ref.identityKey: room};
    final slots = [
      for (var index = 0; index < wall.slots.length; index++)
        _slotOf(
          index,
          wall.slots[index],
          byIdentity[wall.slots[index]],
          playback.rooms[index] ?? _playbackNotifier.knownRoom(wall.slots[index]),
        ),
    ];
    final activeCount = slots.where((slot) => slot.key != null).length;
    final liveFollowCount = follows.where((room) => room.broadcast.isLiveNow).length;
    final audibleName = selected == null || selected < 0 || selected >= slots.length ? null : slots[selected].title;
    final globallyMuted = ref.watch(playbackSettingsProvider.select((settings) => settings.globalMute));
    final wallMuted = playback.allMuted || globallyMuted;

    final wallWidget = _MultiviewWall(
      wall: wall,
      slots: slots,
      playback: playback,
      liveFollowCount: liveFollowCount,
      swapSource: _swapSource,
      pickingSlot: _pickerOpen ? _pickingSlot : null,
      immersive: _immersive,
      onPickSlot: _pickForSlot,
      onSelectSlot: (slot) => ref.read(multiviewPlaybackProvider.notifier).select(slot, promote: true),
      onPauseSlot: (slot) => unawaited(ref.read(multiviewPlaybackProvider.notifier).togglePause(slot)),
      onOpenSlot: (key, room) => unawaited(_openSlot(key, room)),
      onRetrySlot: (slot) => unawaited(ref.read(multiviewPlaybackProvider.notifier).retry(slot)),
      onClearSlot: _clearSlot,
      onSwapStart: (slot) => setState(() => _swapSource = slot),
      onSwapTap: _handleSwapTap,
      onSwapDrop: (from, to) => unawaited(ref.read(multiviewProvider.notifier).swapSlots(from, to)),
      onDropRoom: (slot, room) => unawaited(_dropRoomIntoSlot(slot, room)),
      onFillLiveFollows: () => unawaited(_fillLiveFollows()),
      onOpenPicker: _openMultiPicker,
    );

    return _withBackScope(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!_immersive)
            Padding(
              padding: EdgeInsets.fromLTRB(
                PageLayoutScope.insetOf(context),
                DsSpace.s12,
                PageLayoutScope.insetOf(context),
                DsSpace.s6,
              ),
              child: _MultiviewToolbar(
                wall: wall,
                playback: playback,
                activeCount: activeCount,
                audibleName: audibleName,
                pickerOpen: _pickerOpen && _docksBesideWall,
                immersive: _immersive,
                onSelectLayout: (arrangement) {
                  setState(() {
                    _swapSource = null;
                    if (_pickingSlot != null && _pickingSlot! >= arrangement.panes) {
                      _pickingSlot = null;
                    }
                  });
                  unawaited(ref.read(multiviewProvider.notifier).setLayout(arrangement));
                },
                onPickForSelected: () {
                  if (selected != null) _pickForSlot(selected);
                },
                onTogglePicker: _toggleToolbarPicker,
                onFillLiveFollows: () => unawaited(_fillLiveFollows()),
                onRetryAll: () => unawaited(ref.read(multiviewPlaybackProvider.notifier).retryAll()),
                onClearAll: () => unawaited(_confirmClearAll(activeCount)),
                onToggleImmersive: () => setState(() => _immersive = !_immersive),
              ),
            ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final playbackLayout = _layoutOf(context, constraints);
                final canDock = playbackLayout.containerSize.width >= 760;

                if (_pickerOpen && !canDock && !_sheetOpen) {
                  _sheetOpen = true;
                  final targetSlot = _pickingSlot;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted || !_pickerOpen) {
                      _sheetOpen = false;
                      return;
                    }
                    unawaited(
                      _openPickerSheet(targetSlot).then((_) {
                        if (!mounted) return;
                        setState(() {
                          _pickerOpen = false;
                          _pickingSlot = null;
                          _sheetOpen = false;
                        });
                      }),
                    );
                  });
                }

                Widget content = wallWidget;
                if (_pickerOpen && canDock) {
                  content = Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: wallWidget),
                      SizedBox(
                        width: 344,
                        child: _MultiviewPickerDock(
                          slotIndex: _pickingSlot,
                          activeCount: activeCount,
                          capacity: wall.layout.panes,
                          onPickRoom: (room) => unawaited(_handleDockPick(room)),
                          onFillLiveFollows: () => unawaited(_fillLiveFollows()),
                          onClose: () => setState(() {
                            _pickerOpen = false;
                            _pickingSlot = null;
                          }),
                        ),
                      ),
                    ],
                  );
                }

                if (!_immersive) return content;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    content,
                    PositionedDirectional(
                      top: DsSpace.s12,
                      end: DsSpace.s12,
                      child: _ImmersiveWallBar(
                        wallMuted: wallMuted,
                        onToggleMute: () {
                          if (globallyMuted) {
                            unawaited(ref.read(playbackSettingsProvider.notifier).setGlobalMute(value: false));
                          } else {
                            ref.read(multiviewPlaybackProvider.notifier).toggleMuteAll();
                          }
                        },
                        onTogglePicker: _toggleToolbarPicker,
                        onExitImmersive: () => setState(() => _immersive = false),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  _Slot _slotOf(int index, String? key, LiveRoom? followed, LiveRoom? played) {
    final room = followed ?? played;
    return (index: index, key: key, room: room, title: _slotTitle(key, room), platform: _slotPlatform(key, room));
  }

  String _slotPlatform(String? key, LiveRoom? room) {
    final at = key?.indexOf(':') ?? -1;
    final id = room?.ref.platform ?? (key == null || at < 0 ? '' : key.substring(0, at));
    if (id.isEmpty) return '';
    final site = ref.read(sitesProvider).getById(id);
    return site == null ? id : localizedSiteShortName(site);
  }

  String _slotTitle(String? key, LiveRoom? room) {
    if (room != null) return room.content.title;
    if (key == null) return '';
    final at = key.indexOf(':');
    final platform = at < 0 ? key : key.substring(0, at);
    final roomId = at < 0 ? '' : key.substring(at + 1);
    final site = ref.read(sitesProvider).getById(platform);
    return '${site == null ? platform : localizedSiteName(site)} · $roomId';
  }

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

  void _clearSlot(int index) {
    setState(() {
      if (_swapSource == index) _swapSource = null;
    });
    unawaited(ref.read(multiviewProvider.notifier).clearSlot(index));
  }

  void _handleSwapTap(int index) {
    final source = _swapSource;
    setState(() => _swapSource = null);
    if (source == null || source == index) return;
    unawaited(ref.read(multiviewProvider.notifier).swapSlots(source, index));
  }

  Future<void> _dropRoomIntoSlot(int slot, LiveRoom room) async {
    _playbackNotifier.rememberRoom(room);
    await ref.read(multiviewProvider.notifier).assign(slot, room);
  }

  void _openDockForFirstEmptyCell(MultiviewState wall) {
    if (_dockConsidered) return;
    _dockConsidered = true;
    if (_pickerOpen || _pickingSlot != null) return;
    // Only auto-open the side dock on an empty wall; when rooms are already
    // assigned, give the video wall the full viewport width until requested.
    if (wall.slots.any((slot) => slot != null)) return;
    final at = wall.slots.indexOf(null);
    if (at < 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _pickerOpen || _pickingSlot != null) return;
      if (!_docksBesideWall) return;
      setState(() {
        _pickerOpen = true;
        _pickingSlot = at;
      });
    });
  }

  void _pickForSlot(int index) {
    setState(() {
      _pickerOpen = true;
      _pickingSlot = index;
    });
  }

  void _openMultiPicker() {
    setState(() {
      _pickerOpen = true;
      _pickingSlot = null;
    });
  }

  void _toggleToolbarPicker() {
    if (_pickerOpen && _docksBesideWall) {
      setState(() {
        _pickerOpen = false;
        _pickingSlot = null;
      });
      return;
    }
    setState(() {
      _pickerOpen = true;
      _pickingSlot = null;
    });
  }

  Future<void> _openPickerSheet(int? slotIndex) {
    final t = context.t;
    final title = slotIndex == null ? t.multiview.pickerPanelTitle : t.multiview.pickerTitle(index: slotIndex + 1);
    return showAppPanel<void>(
      context: context,
      detents: const [0.75, 1],
      builder: (sheetContext) => AppPanel(
        title: slotIndex == null
            ? Row(
                children: [
                  Expanded(child: Text(title)),
                  DsButton(
                    variant: DsButtonVariant.primary,
                    size: DsSize.xs,
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: Text(t.multiview.donePicking),
                  ),
                ],
              )
            : Text(title),
        scrollable: false,
        child: _MultiviewPickerBody(
          slotIndex: slotIndex,
          onPickRoom: (room) {
            if (slotIndex != null) {
              Navigator.of(sheetContext).pop();
              unawaited(_assignFromSheet(slotIndex, room));
            } else {
              unawaited(_toggleRoomOnWall(room));
            }
          },
          onFillLiveFollows: () {
            unawaited(_fillLiveFollows());
            if (slotIndex != null) Navigator.of(sheetContext).pop();
          },
        ),
      ),
    );
  }

  Future<void> _assignFromSheet(int index, LiveRoom room) async {
    _playbackNotifier.rememberRoom(room);
    await ref.read(multiviewProvider.notifier).assign(index, room);
    if (!mounted) return;
    setState(() {
      _pickerOpen = false;
      _pickingSlot = null;
    });
  }

  Future<void> _handleDockPick(LiveRoom room) async {
    final target = _pickingSlot;
    if (target == null) {
      await _toggleRoomOnWall(room);
      return;
    }
    _playbackNotifier.rememberRoom(room);
    await ref.read(multiviewProvider.notifier).assign(target, room);
    if (!mounted) return;
    final next = _nextFreeSlot(target);
    setState(() {
      _pickingSlot = next;
      // Stay open in free multi-add mode if user wants to expand past current grid,
      // unless we already reached max capacity.
      if (next == null) {
        final total = ref.read(multiviewProvider).slots.where((s) => s != null).length;
        if (total >= _deviceMaxPanes) _pickerOpen = false;
      }
    });
  }

  Future<void> _toggleRoomOnWall(LiveRoom room) async {
    final controller = ref.read(multiviewProvider.notifier);
    final slots = ref.read(multiviewProvider).slots;
    final key = room.ref.identityKey;
    if (slots.contains(key)) {
      await controller.removeRoomByKey(key);
      return;
    }
    _playbackNotifier.rememberRoom(room);
    final result = await controller.addRoom(room, maxPanes: _deviceMaxPanes);
    if (!mounted) return;
    if (result.slot == null) {
      showDsToast(context: context, title: context.t.multiview.wallFull, status: DsStatus.warning);
    } else if (result.upgraded) {
      final panes = ref.read(multiviewProvider).layout.panes;
      showDsToast(context: context, title: context.t.multiview.pickerUpgradedLayout(panes: panes));
    }
  }

  Future<void> _fillLiveFollows() async {
    final follows = ref.read(followsProvider).rooms;
    final live = [
      for (final room in follows)
        if (room.broadcast.isLiveNow) room,
    ]..sort((a, b) => (b.audience.onlineViewers ?? 0).compareTo(a.audience.onlineViewers ?? 0));
    if (live.isEmpty) {
      if (mounted) showDsToast(context: context, title: context.t.multiview.pickerNoLiveFollows);
      return;
    }
    live.forEach(_playbackNotifier.rememberRoom);
    final wall = ref.read(multiviewProvider);
    final hasEmpty = wall.slots.contains(null);
    final added = await ref.read(multiviewProvider.notifier).addRooms(
          live,
          autoExpand: !hasEmpty || wall.layout.isAuto,
          maxPanes: _deviceMaxPanes,
        );
    if (!mounted) return;
    if (added == 0) {
      showDsToast(context: context, title: context.t.multiview.pickerNoLiveFollows);
      return;
    }
    showDsToast(context: context, title: context.t.multiview.pickerFillAdded(count: added));
  }

  Future<void> _confirmClearAll(int count) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.multiview.clearAllTitle,
      description: t.multiview.clearAllBody(count: count),
      confirmLabel: t.multiview.clearAll,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _swapSource = null;
      _immersive = false;
    });
    await ref.read(multiviewProvider.notifier).clearAll();
  }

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
