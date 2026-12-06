import 'dart:async' show Timer, unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart' show GoRouterHelper;
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:live_sites/live_sites.dart'
    show LivePlayQuality, LiveRoom, LiveRoomRefIdentity, LiveSearchTarget, LiveSite, LiveSiteRegistry, RoomContent;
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
    show SearchSiteController, kSearchAllPlatforms, searchFailuresProvider, searchProvider, searchSiteIdProvider;
import 'package:pure_live/modules/live/search/search_scope.dart' show localeListJoiner, searchFailureText;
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
  @override
  void initState() {
    super.initState();
    _playbackNotifier = ref.read(multiviewPlaybackProvider.notifier);
    ref.listenManual(multiviewPlaybackProvider.select((state) => state.pendingRestore), (previous, next) {
      if (next && previous != true) unawaited(_askRestore());
    });
    ref.listenManual(multiviewSearchHandoffProvider, (_, _) => _takeHandoff());
    WidgetsBinding.instance.addPostFrameCallback((_) => _takeHandoff());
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
    // The post-frame that delivers the handoff can outlive the page (a
    // same-frame swap unpmounted it): gate before reading, like
    // _syncVisibility and _openDockForFirstEmptyCell do.
    if (!mounted) return;
    final word = ref.read(multiviewSearchHandoffProvider.notifier).take();
    if (word == null || word.isEmpty) return;
    unawaited(
      showRoomSearchPicker(context, query: word, title: context.t.multiview.searchHint, onPick: _assignFromSearch),
    );
  }

  Future<void> _assignFromSearch(LiveRoom room) async {
    _playbackNotifier.rememberRoom(room);
    final target = _pickingSlot;
    if (target != null) {
      await _assignCapped(target, room);
      return;
    }
    final MultiviewAddResult result;
    try {
      result = await ref.read(multiviewProvider.notifier).addRoom(room, maxPanes: _deviceMaxPanes);
    } on Object catch (error) {
      _wallWriteFailed('wall room add failed', error);
      return;
    }
    if (!mounted) return;
    if (result.slot == null) {
      showDsToast(context: context, title: context.t.multiview.wallFull, status: DsStatus.warning);
    } else if (result.upgraded) {
      final panes = ref.read(multiviewProvider).layout.panes;
      showDsToast(
        context: context,
        title: context.t.multiview.pickerUpgradedLayout(panes: panes),
      );
    }
  }

  int get _deviceMaxPanes {
    final device = ref.read(adaptiveDeviceProvider);
    if (device.isTv) return 6;
    return kMultiviewMaxPanes;
  }

  /// The targeted-cell paths' assign, under the same pane cap the free-add
  /// ones keep: a document restored with more slots than this device runs
  /// offers cells past [_deviceMaxPanes], and assigning into one would grow
  /// the engine count the cap exists to prevent. A refused pick says the
  /// wall is full, the same word free-add uses.
  Future<void> _assignCapped(int slot, LiveRoom room) async {
    if (slot >= _deviceMaxPanes) {
      showDsToast(context: context, title: context.t.multiview.wallFull, status: DsStatus.warning);
      return;
    }
    try {
      await ref.read(multiviewProvider.notifier).assign(slot, room);
    } on Object catch (error) {
      _wallWriteFailed('wall room assign failed', error);
    }
  }

  /// A wall write that refused says so once here: the tap having no effect
  /// at all says nothing, and the error would otherwise unhandled() into
  /// the zone (the decline path's same word).
  void _wallWriteFailed(String what, Object error) {
    appLog.forCategory('multiview').warning(what, fields: {'error': '$error'});
    if (mounted) {
      showDsToast(context: context, title: context.t.multiview.wallSaveFailed, status: DsStatus.danger);
    }
  }

  /// The fire-and-forget wall verbs' one door: the same word as
  /// [_wallWriteFailed], for the writes nothing awaits.
  Future<void> _wallWrite(String what, Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (error) {
      _wallWriteFailed(what, error);
    }
  }

  @override
  void dispose() {
    // Deferred, and cancellable by a page arriving in the same turn: a bare
    // Timer.run once fired after the fresh page's post-frame wake and put
    // the wall back to sleep before it drew.
    _playbackNotifier.deferDeactivate();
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

  /// Whether the picker docks beside the wall — the same container measure
  /// the build's `canDock` uses, cached from the last layout pass. One
  /// decision, one number: measuring the adaptive area here instead would
  /// disagree with the build by the page's own insets (an area in the
  /// 760–760+2·inset band said "docked" to the toolbar while the build ran
  /// the narrow sheet), leaving a "hide panel" button that could not close
  /// the open sheet.
  bool _dockedPicker = false;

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
      // The skeleton reads as the wall will: full-bleed video panes (16:9)
      // at the wide wall's own gap, so the slots' arrival only fills the
      // tiles instead of reflowing every gap (the favorites/history
      // skeletons' parity rule; the narrow wall's tighter gap is a
      // one-frame word the skeleton leaves to the handover).
      return _withBackScope(
        const SkeletonGrid(childAspectRatio: 16 / 9, crossAxisSpacing: DsSpace.s8, mainAxisSpacing: DsSpace.s8),
      );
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
      onSwapDrop: (from, to) =>
          unawaited(_wallWrite('wall swap failed', () => ref.read(multiviewProvider.notifier).swapSlots(from, to))),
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
                pickerOpen: _pickerOpen && _dockedPicker,
                immersive: _immersive,
                onSelectLayout: (arrangement) async {
                  // A layout smaller than the wall's occupancy gives rooms up,
                  // and setLayout writes that drop to storage at once — the
                  // same first-asking every destructive put-a-stored-value-away
                  // gets, so a mis-pick cannot silently empty the saved wall.
                  final dropped = wall.slots.skip(arrangement.panes).where((slot) => slot != null).length;
                  if (dropped > 0) {
                    final t = context.t;
                    final confirmed = await showAppConfirm(
                      context: context,
                      title: t.multiview.shrinkLayoutTitle,
                      description: t.multiview.shrinkLayoutBody(count: dropped),
                      confirmLabel: t.multiview.shrinkLayoutConfirm,
                      cancelLabel: t.common.cancel,
                      destructive: true,
                    );
                    if (!confirmed || !mounted) return;
                  }
                  setState(() {
                    _swapSource = null;
                    if (_pickingSlot != null && _pickingSlot! >= arrangement.panes) {
                      _pickingSlot = null;
                    }
                  });
                  unawaited(
                    _wallWrite('wall layout failed', () => ref.read(multiviewProvider.notifier).setLayout(arrangement)),
                  );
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
                _dockedPicker = canDock;

                if (_pickerOpen && !canDock && !_sheetOpen) {
                  _sheetOpen = true;
                  final targetSlot = _pickingSlot;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted || !_pickerOpen) {
                      _sheetOpen = false;
                      return;
                    }
                    // whenComplete, not then: a sheet future that ends in an
                    // error must still clear the open-flags, or the narrow
                    // layout would never offer the sheet again this visit.
                    unawaited(
                      _openPickerSheet(targetSlot).whenComplete(() {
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
                    // Bottom-end, not top: every pane's control island rides
                    // the pane's own top band (unconditionally rendered), so
                    // a bar over the same corner would swallow the top-right
                    // pane's clear/more buttons. The bottom-end corner only
                    // meets a pane's bottom-start stream badge, and the safe
                    // area keeps the gesture bar clear of it.
                    PositionedDirectional(
                      bottom: DsSpace.s12 + MediaQuery.paddingOf(context).bottom,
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
    // A desktop room window (the shell's default) leaves this wall on
    // screen and ticking — the opener returns without covering this page.
    // Releasing the wall first tore every pane down and rebuilt it for
    // nothing (per-pane quality, volume, mute all lost); only the in-app
    // push actually covers the wall, and only that push releases first.
    // The opener's own window decision, mirrored.
    final desktop = ref.read(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.desktop;
    final windowed = desktop && ref.read(roomWindowsProvider) && ref.read(secondaryWindowsProvider) != null;
    final playback = ref.read(multiviewPlaybackProvider.notifier);
    if (!windowed) playback.setActive(active: false);
    await openRoom(context, platform: platform, roomId: roomId, room: room);
    if (!mounted) return;
    playback.setActive(active: TickerMode.valuesOf(context).enabled);
  }

  void _clearSlot(int index) {
    setState(() {
      if (_swapSource == index) _swapSource = null;
    });
    unawaited(_wallWrite('wall slot clear failed', () => ref.read(multiviewProvider.notifier).clearSlot(index)));
  }

  void _handleSwapTap(int index) {
    final source = _swapSource;
    setState(() => _swapSource = null);
    if (source == null || source == index) return;
    unawaited(_wallWrite('wall swap failed', () => ref.read(multiviewProvider.notifier).swapSlots(source, index)));
  }

  Future<void> _dropRoomIntoSlot(int slot, LiveRoom room) async {
    _playbackNotifier.rememberRoom(room);
    await _assignCapped(slot, room);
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
      if (!_dockedPicker) return;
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
    if (_pickerOpen && _dockedPicker) {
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
    await _assignCapped(index, room);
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
    await _assignCapped(target, room);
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
      await _wallWrite('wall room remove failed', () => controller.removeRoomByKey(key));
      return;
    }
    _playbackNotifier.rememberRoom(room);
    // The add's store write rides the same failure gate as the remove above
    // and _assignFromSearch: both callers fire this and forget, so a failed
    // write left bare would land in the zone with the tap having said
    // nothing at all.
    final MultiviewAddResult result;
    try {
      result = await controller.addRoom(room, maxPanes: _deviceMaxPanes);
    } on Object catch (error) {
      _wallWriteFailed('wall room add failed', error);
      return;
    }
    if (!mounted) return;
    if (result.slot == null) {
      showDsToast(context: context, title: context.t.multiview.wallFull, status: DsStatus.warning);
    } else if (result.upgraded) {
      final panes = ref.read(multiviewProvider).layout.panes;
      showDsToast(
        context: context,
        title: context.t.multiview.pickerUpgradedLayout(panes: panes),
      );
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
    // Same gate as every other wall write: this fill is fired from four
    // forget-and-go call sites, so a failed store write must say so, not
    // vanish into the zone.
    final int added;
    try {
      added = await ref
          .read(multiviewProvider.notifier)
          .addRooms(live, autoExpand: !hasEmpty || wall.layout.isAuto, maxPanes: _deviceMaxPanes);
    } on Object catch (error) {
      _wallWriteFailed('wall fill failed', error);
      return;
    }
    if (!mounted) return;
    if (added == 0) {
      // Zero is two different facts from "nothing live": a wall already at
      // its panes' limit still has candidates worth naming, and a wall that
      // holds every live follow already did what the fill meant.
      final onWall = wall.slots.whereType<String>().toSet();
      final fresh = live.any((room) => !onWall.contains(room.ref.identityKey));
      showDsToast(
        context: context,
        title: fresh ? context.t.multiview.wallFull : context.t.multiview.pickerFillAllOnWall,
        status: fresh ? DsStatus.warning : DsStatus.info,
      );
      return;
    }
    showDsToast(
      context: context,
      title: context.t.multiview.pickerFillAdded(count: added),
    );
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
    await _wallWrite('wall clear-all failed', () => ref.read(multiviewProvider.notifier).clearAll());
  }

  int? _nextFreeSlot(int after) {
    final slots = ref.read(multiviewProvider).slots;
    // The scan stops at this device's pane cap: a document with more slots
    // than the device runs must not keep offering cells past it (the dock's
    // capacity close below reads the same cap).
    final limit = math.min(_deviceMaxPanes, slots.length);
    for (var index = after + 1; index < limit; index++) {
      if (slots[index] == null) return index;
    }
    for (var index = 0; index < after; index++) {
      if (slots[index] == null) return index;
    }
    return null;
  }
}
