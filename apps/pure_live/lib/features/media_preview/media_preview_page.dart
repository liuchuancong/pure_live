import 'dart:async' show StreamSubscription, Timer, unawaited;
import 'dart:convert' show utf8;
import 'dart:io' show Directory, File;
import 'dart:isolate' show Isolate;

import 'package:desen_ui/desen_ui.dart';
import 'package:flame_barrage/flame_barrage.dart'
    show BarrageConfig, BarrageController, BarrageItem, EmojiAtlas, FlameBarrageWidget;
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_device/live_device.dart' show PlatformScreenOrientationService, ScreenOrientationService;
import 'package:media_core/media_core.dart'
    show
        GeometryState,
        PlayerAdapterCompleted,
        PlayerAdapterEvent,
        PlayerConfig,
        PlayerHandle,
        PlayerHandleLifecycle,
        PlayerHandlePlayback,
        PlayerHandleRecovery,
        PlayerId,
        PlayerTransportState,
        PresentationMode;
import 'package:media_core_danmaku/media_core_danmaku.dart' show BarrageItemMapper, DanmakuPlayerBinding;
import 'package:open_file/open_file.dart' show OpenFile, ResultType;
import 'package:path/path.dart' as p;

import 'package:pure_live/app/app.dart'
    show
        AudioArbiterController,
        AudioOwner,
        AudioOwnerKind,
        RoomPresentationController,
        RouteCaptionTail,
        adaptiveDeviceProvider,
        appPathsProvider,
        audioArbiterProvider,
        desktopWindowHostProvider,
        fullscreenDriverProvider,
        isPrimaryWindowProvider,
        pipDriverProvider,
        resolvedFontFamily,
        roomLeaveProvider,
        roomPresentationProvider,
        rootNavigatorKey,
        routeCaptionTitle,
        windowsPipWindowProvider;
import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/app/providers/player/player_backend_providers.dart' show playerKernelBackendProvider;
import 'package:pure_live/features/media_preview/media_preview_item.dart';
import 'package:pure_live/features/settings/pages/wallpaper_download_manager.dart' show openDownloadedPath;
import 'package:pure_live/features/settings/pages/wallpaper_video_player.dart' show WallpaperVideoPlayer;
import 'package:pure_live/features/settings/settings.dart'
    show
        PlaybackFit,
        PlayerModule,
        danmakuEffectiveFpsProvider,
        danmakuStyleProvider,
        fitLabels,
        modulePlaybackSettingsProvider,
        playbackSettingsProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/player/on_video_colors.dart';
import 'package:pure_live/shared/shared.dart'
    show
        AdaptiveLayoutScope,
        DanmakuFormat,
        FloatingVideoHandoff,
        FloatingVideoWindow,
        PlaybackLayout,
        PlaybackWindowClass,
        PlayerBarButton,
        PlayerBarChoice,
        PlayerBarTier,
        PlayerChoiceOption,
        PlayerDanmakuQuickControls,
        PlayerGlassPill,
        PlayerMoreHues,
        PlayerMoreRow,
        PlayerMoreTile,
        PlayerMoreTiles,
        PlayerOverlayPanel,
        PlayerPanelHost,
        PlayerPanelOption,
        PlayerPipChrome,
        PlayerStatsOverlay,
        PlayerVolumeHud,
        applyFullscreenOrientation,
        cachedImage,
        capturePlayerFrame,
        danmakuFileFor,
        formatDownloadBytes,
        playerBarrageConfig,
        playerRateLabel,
        playerStatsVisibleProvider,
        showCastUriDialog,
        showDanmakuAdvancedPanel,
        showPlayerChoicePanel,
        showPlayerMoreContainer,
        silencePlayer;
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// Opens the media preview over [items], on the entry at [initialIndex].
///
/// The page is the app's own player over a list: the stage on the left, the
/// entries on the right on a wide window and as a second view on a phone.
/// Modules hand it their finished files and nothing else — a recording centre,
/// a download manager and the local media page all get the same page. The stage
/// is a video stage: audio belongs to the music module's own player page, which
/// already carries the artwork, the lyric run and the transport.
///
/// [onDeleted] hears of a file the viewer deleted from the page, after it is
/// gone from disk: the list that owns the item (a recording task, a download
/// row) updates its own record, since the page only knows the file.
Future<void> openMediaPreview(
  BuildContext context, {
  required String title,
  required List<MediaPreviewItem> items,
  int initialIndex = 0,
  Future<void> Function(MediaPreviewItem item)? onDeleted,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    DsPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => MediaPreviewPage(title: title, items: items, initialIndex: initialIndex, onDeleted: onDeleted),
    ),
  );
}

/// The speeds a preview offers: the steps a viewer actually reaches for on a
/// long take, not a continuous dial. The same six the vod player's own
/// catalogue carries, written out here because this page is what the modules
/// open and must not reach back into one of them for a list.
const List<double> kPreviewRates = [0.5, 0.75, 1, 1.25, 1.5, 2];

/// Reads a UTF-8 sidecar file in a background isolate.
///
/// Kept top-level so the closure captures only [path] — never a widget state's
/// `this` or an enclosing `async` method's `_Future`, which `Isolate.run`
/// rejects as unsendable.
Future<String> readDanmakuSidecarInIsolate(String path) =>
    Isolate.run(() => utf8.decode(File(path).readAsBytesSync(), allowMalformed: true));

/// The preview page: one file playing, the rest of the list beside it, and
/// the entry's danmaku over the picture when it has a sidecar.
final class MediaPreviewPage extends ConsumerStatefulWidget {
  /// Shows [items] under [title].
  const MediaPreviewPage({required this.title, required this.items, this.initialIndex = 0, this.onDeleted, super.key});

  /// The page's own name ("录制预览", "下载预览").
  final String title;

  /// What the list offers; only finished, on-disk files belong here.
  final List<MediaPreviewItem> items;

  /// The entry to open on.
  final int initialIndex;

  /// Told of a file deleted from the page, once it is gone from disk.
  final Future<void> Function(MediaPreviewItem item)? onDeleted;

  @override
  ConsumerState<MediaPreviewPage> createState() => _MediaPreviewPageState();
}

final class _MediaPreviewPageState extends ConsumerState<MediaPreviewPage> {
  /// The stage is dark whatever the app's theme: a preview is a picture.
  static const Color _stage = Color(0xFF000000);

  static const double _listMin = 240;
  static const double _listMax = 420;
  static const double _listDefault = 320;

  /// The immersive drawer's two widths: the summoned column, and the tab
  /// that waits at the picture's end edge between visits.
  static const double _drawerWidth = 280;

  late int _index = widget.items.isEmpty ? 0 : widget.initialIndex.clamp(0, widget.items.length - 1);
  double _listWidth = _listDefault;

  /// On a narrow window: whether the list is the view in front.
  bool _listOpen = false;

  /// On a wide window: whether the right-side files/danmaku/info panel is expanded.
  bool _panelOpen = true;

  /// Whether the immersive layout's file drawer is slid out over the picture.
  bool _drawerOpen = false;

  /// Whether the player's own bar is on screen, as the player reports it. The
  /// page's top-right actions and the edge arrows follow it, so the whole
  /// chrome appears and settles together and a playing take is never under a
  /// cluster the viewer asked to hide.
  bool _chromeVisible = true;

  /// Whether the stage was dropped on purpose: the entry it played is being
  /// taken off the disk, and the engine has to let go of the file first.
  bool _stageCleared = false;

  /// The flying layer's engine, the bridge that keeps its clock on the
  /// picture's, and the position the last transport event reported.
  final BarrageController _barrage = BarrageController();
  DanmakuPlayerBinding? _binding;
  StreamSubscription<PlayerTransportState>? _transport;
  Duration _position = Duration.zero;
  bool _playing = false;

  /// The flying layer's read head: the next entry [BarrageController.send]
  /// has not been given, and the position that head was computed for. The
  /// room feeds its layer one push per chat line; a recording's lines all
  /// exist up front, so each transport tick sends the ones the position just
  /// crossed — the same pushes, paced by the media's own clock, and a jump
  /// along the bar just moves the head.
  int _sentCursor = 0;
  Duration _sentUpTo = Duration.zero;
  int _lastDanmakuUiSecond = -1;

  /// The flying feed's own instruments: how many comments have gone out and
  /// when the feed last spoke, so one log line every few seconds says whether
  /// the pushes flow and whether the engine keeps them.
  int _danmakuSentTotal = 0;
  DateTime? _lastDanmakuLogAt;

  /// The stage's player and the volume the engine last reported: the page
  /// drives the number, the bar's mute button stays the player's own.
  PlayerHandle? _handle;
  StreamSubscription<PlayerAdapterEvent>? _events;
  double _volume = 1;

  /// The speed and the sound-only mode the page promises the next entry: a
  /// viewer who chose 1.5× or 音频模式 does not choose it again for every file
  /// in the list. Both are this visit's, like the volume, not preferences.
  double _rate = 1;
  bool _audioOnly = false;

  /// Whether the current take starts over when it ends. Off, so a preview
  /// stops on its last frame and the list's own auto-next walk can go on; a
  /// viewer who wants one take over and over keeps the choice into the next
  /// entry like the rate.
  bool _loop = false;

  /// The theatre: the picture owns the body and the list floats over its end
  /// edge — the room's own arrangement, for the same reason a preview wants it
  /// (a take is wider than a column beside it leaves room for).
  bool _theater = false;
  bool _locked = false;
  bool _ratePanelOpen = false;
  bool _danmakuPanelOpen = false;
  final GlobalKey _barKey = GlobalKey();
  final GlobalKey _rateAnchor = GlobalKey();
  final GlobalKey _danmakuAnchor = GlobalKey();

  /// The volume a drag on the frame or a mouse wheel is setting right now; null
  /// while no gesture is showing it. The chip fades on its own, as the room's
  /// does — a number that stayed would read as the picture's own.
  double? _volumeHud;
  Timer? _volumeHudTimer;
  double _dragVolume = 1;

  /// Whether the list moves on when a take ends. The page's own switch — it
  /// speaks about this visit, not about the app, so it stays out of the
  /// preferences.
  bool _autoNext = true;

  /// The current entry's hold on the app's sound: claimed when its player
  /// starts, released when it stops or the page leaves. Opening a take here
  /// is what hushes a live window the viewer left running.
  AudioOwner? _soundOwner;

  /// The current entry's decoded timeline; null while it has no sidecar or
  /// the file is still being read.
  List<BarrageItem>? _timeline;
  bool _danmakuLoading = false;

  /// Whether the open entry has a readable sidecar at all. A take without
  /// one — an IPTV recording, a download — gets no danmaku door: no record
  /// tab and no toggle on the bar, which would switch something that is not
  /// there.
  bool _hasDanmakuSidecar = false;
  _PreviewListTab _listTab = _PreviewListTab.files;

  /// A read may finish after the list moved on; only the latest one lands.
  int _danmakuToken = 0;
  bool _disposed = false;

  /// The window's presentation, kept outside `build` because the leaving page
  /// must still hand back the screen it took — `ref` is gone by the time
  /// `dispose` runs.
  late final RoomPresentationController _presentation;
  PresentationMode _presentationMode = PresentationMode.normal;
  PlayerId? _playerId;
  StreamSubscription<GeometryState>? _geometry;
  double _aspectRatio = 0;

  /// The phone's orientation lock, inert on a desktop.
  final ScreenOrientationService _screenOrientation = const PlatformScreenOrientationService();

  MediaPreviewItem? get _current => _stageCleared || widget.items.isEmpty ? null : widget.items[_index];

  bool get _hasDanmaku => _timeline?.isNotEmpty ?? false;

  /// The sound table's controller, captured outside `dispose`: the leaving
  /// page must still release its claim, and `ref` is gone by then.
  AudioArbiterController? _arbiter;

  @override
  void initState() {
    super.initState();
    _presentation = ref.read(roomPresentationProvider.notifier);
    _arbiter = ref.read(audioArbiterProvider.notifier);
    unawaited(_loadDanmaku());
  }

  @override
  void dispose() {
    _disposed = true;
    _danmakuToken++;
    final soundOwner = _soundOwner;
    if (soundOwner != null) _arbiter?.release(soundOwner);
    _volumeHudTimer?.cancel();
    // Cancelled here as well as in _detachPlayer so the subscription's owner
    // is the method the analyzer, and a reader, looks for it in.
    unawaited(_transport?.cancel() ?? Future<void>.value());
    unawaited(_events?.cancel() ?? Future<void>.value());
    unawaited(_geometry?.cancel() ?? Future<void>.value());
    final playerId = _playerId;
    if (playerId != null && _presentationMode != PresentationMode.normal) {
      unawaited(_presentation.exit(playerId));
    }
    _detachPlayer();
    _barrage.dispose();
    super.dispose();
  }

  /// Stops the timeline's clock before its player goes away: the binding
  /// listens to the handle that is being released, and the page is the only
  /// one that knows the two may now belong to different entries.
  void _detachPlayer() {
    _handle = null;
    final geometry = _geometry;
    _geometry = null;
    if (geometry != null) unawaited(geometry.cancel());
    final events = _events;
    _events = null;
    if (events != null) unawaited(events.cancel());
    final binding = _binding;
    _binding = null;
    if (binding != null) unawaited(binding.dispose());
    final transport = _transport;
    _transport = null;
    if (transport != null) unawaited(transport.cancel());
    _position = Duration.zero;
    _playing = false;
    _sentCursor = 0;
    _sentUpTo = Duration.zero;
  }

  /// The stage's player built a handle: the binding carries the transport's
  /// pause, seek and speed into the engine (the room's own wiring), and the
  /// page keeps the latest position for the pushes a later timeline will send.
  void _onHandle(PlayerHandle handle) {
    if (_disposed) return;
    _detachPlayer();
    _aspectRatio = 0;
    _syncSoundHold();
    // A playing mini window belongs to the take the viewer just left; a new
    // one here supersedes it (its close path checkpoints the old).
    FloatingVideoWindow.dismiss();
    _handle = handle;
    _playing = handle.combinedSnapshot.playback.isPlaying;
    // Do not attach `sourceChanges`: this page owns source switching explicitly
    // via `_select`, and an initial replay on `sourceChanges` would clear the
    // comments the next tick is about to send.
    _binding = DanmakuPlayerBinding(controller: _barrage, playback: handle.playbackStream)..attach();
    _transport = handle.playbackStream.listen((state) {
      _position = state.position;
      final volume = state.volume;
      final playingChanged = state.isPlaying != _playing;
      if (playingChanged) _playing = state.isPlaying;
      // The flying layer eats what the media clock reaches: every tick sends
      // the comments whose moment the position just crossed — the room's own
      // send path, where each push re-kicks the engine and no one-shot load
      // can be missed.
      _sendDueDanmaku();
      final second = state.position.inSeconds;
      final refreshDanmakuList = _listTab == _PreviewListTab.danmaku && second != _lastDanmakuUiSecond;
      if (refreshDanmakuList) _lastDanmakuUiSecond = second;
      // An event already in flight when dispose cancels the subscription
      // still lands here while the element is defunct: `mounted` alone
      // reads true through the teardown, so the disposal flag answers.
      if (!_disposed && (volume != _volume || playingChanged || refreshDanmakuList) && mounted) {
        setState(() => _volume = volume);
      }
    });
    _events = handle.adapterEvents.listen(_onAdapterEvent);
    _playerId = handle.id;
    // The fullscreen and compact-window surfaces are shaped from the picture's
    // own ratio, and the phone's turn follows it; a page that feeds the
    // drivers nothing gets the config's 16:9 instead.
    _geometry = handle.geometryController.state.listen((state) {
      if (!mounted || !identical(_handle, handle)) return;
      final size = state.geometry.videoSize;
      if (size.width <= 0 || size.height <= 0) return;
      final ratio = size.width / size.height;
      if (ratio.isFinite && (_aspectRatio - ratio).abs() >= 0.01) {
        setState(() => _aspectRatio = ratio);
      }
      ref.read(fullscreenDriverProvider).onVideoSize(size.width, size.height);
      ref.read(pipDriverProvider).onVideoSize(size.width, size.height);
    });
    // The number the slider shows is the page's promise: a new entry opens at
    // the volume it was set to, not back at full. The speed and the sound-only
    // mode are promised the same way.
    if (_volume != 1) unawaited(_applyVolume(handle, _volume));
    if (_rate != 1) unawaited(_applyRate(handle, _rate));
    if (_audioOnly) unawaited(_applyAudioOnly(handle, true));
    if (_loop) unawaited(_applyLoop(handle, true));
    _scheduleTimeline();
  }

  /// The stage's entry in the app's sound table, under the entry it plays.
  /// The pause verb reads the field, so a hush lands on whatever engine the
  /// stage holds when another kind of player asks.
  void _syncSoundHold() {
    final arbiter = ref.read(audioArbiterProvider.notifier);
    final previous = _soundOwner;
    final item = _current;
    final owner = item == null ? null : AudioOwner(AudioOwnerKind.preview, item.path);
    if (previous != null && previous != owner) arbiter.release(previous);
    _soundOwner = owner;
    if (owner != null) unawaited(arbiter.claim(owner, () => Future<void>.value(_handle?.pause())));
  }

  /// A take that ended walks the list while the page is told to; the last
  /// entry simply stops on its final frame. A looping take's completion is
  /// the engine's own rewind cue — the handle starts the same file over — so
  /// the list stands down rather than walking on top of the replay.
  void _onAdapterEvent(PlayerAdapterEvent event) {
    if (event is! PlayerAdapterCompleted) return;
    if (_loop) return;
    if (!_autoNext || _index + 1 >= widget.items.length) return;
    _select(_index + 1);
  }

  /// Moves the engine's volume. A handle already being released refuses; the
  /// slider then reads back whatever the engine reports next rather than
  /// pretending the number stuck.
  /// Takes the picture over the whole screen, or hands the window back; the
  /// same driver the room, the station's archive and hongguo use, so a
  /// preview's fullscreen is the app's fullscreen rather than a bigger box.
  Future<void> _toggleFullscreen() async {
    final handle = _handle;
    if (handle == null) return;
    await _presentation.toggleFullscreen(handle.id);
  }

  /// The desktop variant: the picture fills the app window while the window
  /// stays a window — the same toggle the room's bar carries, and a file
  /// watched beside other windows wants it as much as a stream does.
  Future<void> _toggleWindowFullscreen() async {
    final handle = _handle;
    if (handle == null) return;
    await _presentation.toggleWindowFullscreen(handle.id);
  }

  /// The desktop's compact window (the phone's system window on iOS). A host
  /// that refuses has to be told, or the button reads as broken.
  Future<void> _togglePip() async {
    final handle = _handle;
    if (handle == null) return;
    final accepted = await _presentation.togglePip(handle.id);
    if (accepted || !mounted) return;
    showDsToast(context: context, title: context.t.common.pipUnavailable);
  }

  /// Whether the 小窗 verb may show: the stage carries a source to hand
  /// over, no window-owning mode stands, and no mini window is up yet.
  bool get _miniWindowReady {
    // The 小窗 overlay belongs to the primary window: its root navigator
    // is the only one registered as the app's, so a secondary's handoff
    // would land its picture on the primary's overlay. Secondary windows
    // keep their own picture instead.
    if (!ref.read(isPrimaryWindowProvider)) return false;
    final handle = _handle;
    return handle != null &&
        handle.source != null &&
        _presentationMode == PresentationMode.normal &&
        !FloatingVideoWindow.isShowing;
  }

  /// Hands the take to the floating mini window and leaves: the window
  /// opens its own handle from the file this stage plays, resuming where it
  /// stopped, while the page pops back; the expand button re-opens the
  /// preview on the same entry.
  Future<void> _enterMiniWindow() async {
    final handle = _handle;
    final source = handle?.source;
    final entry = _current;
    if (handle == null || source == null || entry == null) return;
    final backend = ref.read(playerKernelBackendProvider).id;
    final index = _index;
    final ok = await FloatingVideoWindow.show(
      FloatingVideoHandoff(
        title: entry.title,
        resume: handle.position,
        rate: handle.rate,
        muted: handle.muted,
        open: (kernel) => kernel.create(
          source: source,
          config: PlayerConfig(name: 'floating-video', playbackRate: handle.rate, muted: handle.muted),
          preferredBackend: backend,
        ),
        onClose: (position, {required reopen, duration = Duration.zero, completed = false}) {
          if (reopen) {
            final root = rootNavigatorKey.currentContext;
            if (root != null && root.mounted) {
              unawaited(openMediaPreview(root, title: widget.title, items: widget.items, initialIndex: index));
            }
          }
        },
      ),
    );
    if (!ok || !mounted) return;
    // The window now carries the sound: this stage goes quiet before the
    // page pops (the stage's own player releases its handle with it).
    unawaited(silencePlayer(handle));
    if (mounted && context.mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  /// Opens or closes the immersive layout's file drawer.
  void _setDrawerOpen(bool value) {
    // The drawer may be told to close after the preview leaves (a pop walking
    // its exit): a dead state draws nothing.
    if (!mounted) return;
    if (_drawerOpen == value) return;
    setState(() => _drawerOpen = value);
  }

  /// The bar's way out of a mode that owns the window: the first press hands
  /// the screen back, the next one leaves the preview — the room's and the
  /// station's own rule, so a viewer is never trapped by a fullscreen.
  void _leave(BuildContext context, {required bool immersive, required bool narrow}) {
    if (immersive) {
      // The drawer gives way before the fullscreen does, as every panel in the
      // page does before the page itself does.
      if (_drawerOpen) {
        _setDrawerOpen(false);
        return;
      }
      unawaited(_toggleFullscreen());
      return;
    }
    // The arrangement gives way before the page does: a viewer pressing back in
    // the theatre wants the list column back, not the preview closed.
    if (_theater) {
      setState(() => _theater = false);
      return;
    }
    if (narrow && _listOpen) {
      setState(() => _listOpen = false);
      return;
    }
    Navigator.of(context).maybePop();
  }

  Future<void> _setVolume(double value) async {
    final handle = _handle;
    setState(() => _volume = value);
    // The module remembers it: the next file opens here.
    unawaited(ref.read(modulePlaybackSettingsProvider(PlayerModule.preview).notifier).setVolume(value));
    if (handle == null) return;
    await _applyVolume(handle, value);
  }

  /// Writes [value] to [handle]; a handle already being released refuses, and
  /// the engine's own state wins rather than the slider's guess.
  Future<void> _applyVolume(PlayerHandle handle, double value) async {
    try {
      await handle.setVolume(value);
    } on Object {
      // The slider reads back what the next transport event reports.
    }
  }

  /// Shows [value] on the picture's own volume chip, and lets it settle away
  /// again a moment after the last move.
  void _showVolumeHud(double value) {
    _volumeHudTimer?.cancel();
    setState(() => _volumeHud = value.clamp(0.0, 1.0));
    _volumeHudTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _volumeHud = null);
    });
  }

  /// A vertical drag takes the volume from where it stands: up is louder, the
  /// whole picture is the track. The room's gesture, offered here so a viewer
  /// learns it once and finds it on every surface.
  void _beginVolumeDrag() {
    _dragVolume = _volume;
    _showVolumeHud(_dragVolume);
  }

  void _dragVolumeBy(double delta) {
    final next = (_dragVolume - delta / 220).clamp(0.0, 1.0);
    _dragVolume = next;
    _showVolumeHud(next);
    unawaited(_setVolume(next));
  }

  /// A wheel step takes the viewer's own share of the range (the 画质与音频
  /// setting), so a desktop mouse has a usable granularity without a slider.
  void _wheelVolume(double delta) {
    final handle = _handle;
    if (handle == null) return;
    final step = ref.read(playbackSettingsProvider).volumeWheelStepPercent / 100;
    final next = (_volume + (delta > 0 ? -step : step)).clamp(0.0, 1.0);
    _showVolumeHud(next);
    unawaited(_setVolume(next));
  }

  /// Plays at [value]'s multiple. The page keeps the number, so the next entry
  /// opens at the speed the viewer chose rather than back at 1×.
  Future<void> _setRate(double value) async {
    final handle = _handle;
    setState(() => _rate = value);
    if (handle == null) return;
    await _applyRate(handle, value);
  }

  Future<void> _applyRate(PlayerHandle handle, double value) async {
    try {
      await handle.setRate(value);
    } on Object {
      // A kernel that refuses the rate keeps playing at its own; the menu still
      // shows what was asked, because that is what the next entry will try.
    }
  }

  /// Starts the current take over when it ends. The handle carries the answer
  /// to the completion event — set it on the engine, and the next completion
  /// rewinds instead of stopping — so the switch is the engine's own; the page
  /// keeps the choice, and the next entry opens with it like the rate.
  Future<void> _setLoop(bool value) async {
    final handle = _handle;
    setState(() => _loop = value);
    if (handle == null) return;
    await _applyLoop(handle, value);
  }

  Future<void> _applyLoop(PlayerHandle handle, bool value) async {
    try {
      await handle.setLoop(loop: value);
    } on Object {
      // A handle already being released refuses; the next one gets the same
      // try, and the bar still says what was asked.
    }
  }

  /// Drops the picture and keeps the sound: the room's own 音频模式, for a take
  /// the viewer is only listening to (an overnight recording, a music video at
  /// a desk).
  Future<void> _setAudioOnly(bool value) async {
    final handle = _handle;
    setState(() => _audioOnly = value);
    if (handle == null) return;
    await _applyAudioOnly(handle, value);
  }

  Future<void> _applyAudioOnly(PlayerHandle handle, bool value) async {
    try {
      await handle.setAudioOnly(audioOnly: value);
    } on Object {
      // A kernel without the mode leaves the picture up; the button says what
      // was asked and the next handle gets the same try.
    }
  }

  /// Writes the frame the stage is showing into the viewer's screenshot folder
  /// and says how it went — a capture that fails silently reads as a dead
  /// button.
  Future<void> _screenshot() async {
    final handle = _handle;
    if (handle == null) return;
    final file = await capturePlayerFrame(handle, ref.read(appPathsProvider).screenshots, prefix: 'preview');
    if (!mounted) return;
    final t = context.t;
    showDsToast(
      context: context,
      title: file == null ? t.player.screenshotFailed : t.player.screenshotSaved(name: file.uri.pathSegments.last),
      status: file == null ? DsStatus.danger : DsStatus.success,
    );
  }

  /// Reads the current entry's sidecar — the module's own path, or the danmaku
  /// file beside the one that recordings and downloads write — and decodes it.
  Future<void> _loadDanmaku() async {
    final item = _current;
    final token = ++_danmakuToken;
    final sidecar = item == null || !item.danmakuEnabled ? null : _sidecarOf(item);
    final format = sidecar == null ? null : _formatOf(sidecar);
    appLog
        .forCategory('preview.danmaku')
        .info(
          'read sidecar',
          fields: {
            'video': item == null ? null : p.basename(item.path),
            'sidecar': sidecar == null ? null : p.basename(sidecar),
            'format': format?.id,
          },
        );
    _barrage.clear();
    _sentCursor = 0;
    _sentUpTo = Duration.zero;
    _danmakuSentTotal = 0;
    final readable = sidecar != null && format != null;
    if (!mounted) return;
    setState(() {
      _timeline = null;
      _hasDanmakuSidecar = readable;
      _danmakuLoading = readable;
      // A take without danmaku keeps no door to an empty record, and any
      // style popover the last entry opened stands down with the gear.
      if (!readable) {
        _listTab = _PreviewListTab.files;
        _danmakuPanelOpen = false;
      }
    });
    if (!readable) return;
    // The decode runs off the UI isolate: a long take's sidecar reaches
    // megabytes, and a synchronous decode here would stall the page for
    // the whole of it on every set change.
    String source;
    try {
      source = await readDanmakuSidecarInIsolate(sidecar);
    } on Object catch (error) {
      appLog.forCategory('preview.danmaku').warning('sidecar read failed', fields: {'error': '$error'});
      if (!mounted || token != _danmakuToken) return;
      setState(() => _danmakuLoading = false);
      return;
    }
    if (!mounted || token != _danmakuToken) return;
    final timeline = [
      for (final entry in format.decode(source)) BarrageItemMapper.toItem(entry.toMessage(), at: entry.time),
    ]..sort((a, b) => (a.at ?? Duration.zero).compareTo(b.at ?? Duration.zero));
    appLog
        .forCategory('preview.danmaku')
        .info(
          'timeline decoded',
          fields: {'entries': timeline.length, 'firstAt': timeline.isEmpty ? null : timeline.first.at?.inMilliseconds},
        );
    setState(() {
      _timeline = timeline;
      _danmakuLoading = false;
    });
    _scheduleTimeline();
    if (_playing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _disposed || !_playing) return;
        _barrage.resume();
        _sendDueDanmaku();
      });
    }
  }

  /// Arms the read head at the media's now: entries the position is already
  /// past never replay (a take opened mid-file does not flood the screen with
  /// its own history), and the ones ahead go out on the ticks that reach them.
  void _scheduleTimeline() {
    _sentUpTo = _position;
    _sentCursor = _position <= const Duration(seconds: 1) ? 0 : _timelineIndexAt(_position);
  }

  /// Sends the comments the media clock has just reached — the room's own
  /// live push rather than a one-shot timeline load: every push re-kicks the
  /// engine exactly as a chat message does, so a layer that mounts or
  /// remounts mid-play simply continues with the next tick, a paused engine
  /// holds nothing to go stale, and the binding's seek keeps the picture and
  /// the comments on one moment.
  void _sendDueDanmaku() {
    final timeline = _timeline;
    if (!_playing || timeline == null || timeline.isEmpty) return;
    if (!ref.read(playbackSettingsProvider).danmakuVisible) return;
    // A jump along the bar (a drag, a list click) moves the head instead of
    // replaying the gap; the seek itself retracts what the old moment left
    // on screen.
    if ((_position - _sentUpTo).abs() > const Duration(seconds: 2)) {
      _sentCursor = _timelineIndexAt(_position);
    }
    while (_sentCursor < timeline.length) {
      final at = timeline[_sentCursor].at;
      if (at != null && at > _position) break;
      _barrage.send(timeline[_sentCursor]);
      _sentCursor++;
      _danmakuSentTotal++;
    }
    _sentUpTo = _position;
    // The feed speaks every few seconds while the take plays: one line that
    // says whether the pushes flow and whether the engine holds anything —
    // a silent layer and a fed layer log differently.
    final now = DateTime.now();
    final last = _lastDanmakuLogAt;
    if (last == null || now.difference(last).inMilliseconds >= 3000) {
      _lastDanmakuLogAt = now;
      appLog
          .forCategory('preview.danmaku')
          .info(
            'feed',
            fields: {
              'position': _position.inMilliseconds,
              'cursor': _sentCursor,
              'sent': _danmakuSentTotal,
              'total': timeline.length,
              'engine': _barrage.engine == null ? 'none' : 'attached',
              'alive': _barrage.activeItemCount,
            },
          );
    }
  }

  /// The first timeline index at or after [position] — the read head for a
  /// jump, so nothing behind it replays.
  int _timelineIndexAt(Duration position) {
    final timeline = _timeline;
    var low = 0;
    var high = timeline?.length ?? 0;
    while (low < high) {
      final mid = (low + high) >> 1;
      final at = timeline![mid].at ?? Duration.zero;
      if (at < position) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  /// The sidecar beside [item]'s file, or the module's own path when it named
  /// one. Falls back to scanning the take's folder when the video and sidecar
  /// basenames drifted (e.g. partial rename or segment playback).
  String? _sidecarOf(MediaPreviewItem item) {
    if (!item.exists) return null;
    final named = item.danmakuPath?.trim() ?? '';
    if (named.isNotEmpty) return File(named).existsSync() ? named : null;
    final video = File(item.path);
    for (final format in _danmakuFormats) {
      final sidecar = danmakuFileFor(video, format);
      if (sidecar.existsSync()) return sidecar.path;
    }
    try {
      final parent = Directory(video.parent.path);
      if (parent.existsSync()) {
        final files = parent.listSync().whereType<File>().toList();
        for (final format in _danmakuFormats) {
          final suffix = '.${format.extension}';
          final found = files.where((file) => file.path.toLowerCase().endsWith(suffix)).firstOrNull;
          if (found != null) return found.path;
        }
      }
    } on Object {
      // Directory unreadable: treat as no sidecar.
    }
    return null;
  }

  /// The readable sidecar formats, best first (now including ASS and SRT so
  /// recordings saved in any format play as scrolling right-to-left danmaku).
  static const List<DanmakuFormat> _danmakuFormats = [
    DanmakuFormat.xml,
    DanmakuFormat.json,
    DanmakuFormat.ass,
    DanmakuFormat.srt,
    DanmakuFormat.txt,
  ];

  /// The format a sidecar's name promises, or null when this page cannot read
  /// it back (an ASS or SRT save is for other players, not for the layer).
  DanmakuFormat? _formatOf(String path) {
    final dot = path.lastIndexOf('.');
    if (dot < 0) return null;
    final format = DanmakuFormat.byId(path.substring(dot + 1).toLowerCase());
    return format != null && format.readable ? format : null;
  }

  void _select(int index) {
    if (index < 0 || index >= widget.items.length) return;
    if (index == _index) {
      if (_listOpen) setState(() => _listOpen = false);
      return;
    }
    setState(() {
      _index = index;
      _listOpen = false;
      _stageCleared = false;
      _timeline = null;
      _danmakuLoading = false;
    });
    _detachPlayer();
    _syncSoundHold();
    unawaited(_loadDanmaku());
  }

  /// Opens the advanced danmaku style settings in-place over the preview page
  /// so playback continues underneath and nothing hides behind the root modal.
  void _openDanmakuSettings() {
    unawaited(showDanmakuAdvancedPanel(context));
  }

  Future<void> _revealFolderOf(String path) => _revealFolder(File(path).parent.path);

  /// Shows [folder] in the system's file manager — the row's own folder, or the
  /// group header's room.
  Future<void> _revealFolder(String folder) async {
    try {
      final result = await OpenFile.open(folder);
      if (result.type == ResultType.done || !mounted) return;
    } on Object {
      // Fall through to the toast.
    }
    if (!mounted) return;
    showDsToast(context: context, title: context.t.common.previewOpenFolderFailed, status: DsStatus.danger);
  }

  /// The folder a listed entry lives in, reached from its own row.
  void _revealFolderAt(int index) {
    if (index < 0 || index >= widget.items.length) return;
    unawaited(_revealFolderOf(widget.items[index].path));
  }

  /// Takes one entry's file off the disk. The row stays in the list and greys
  /// itself — the module that queued it still speaks of the task until it is
  /// cleared there, and the preview page is not the place that decides what
  /// another module's list holds.
  Future<void> _deleteAt(int index) async {
    if (index < 0 || index >= widget.items.length) return;
    final t = context.t;
    final item = widget.items[index];
    final confirmed = await showAppConfirm(
      context: context,
      title: t.common.previewDeleteTitle,
      description: t.common.previewDeleteBody(name: item.title),
      confirmLabel: t.common.delete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    // The engine holds its own file open, so the take being played is stepped
    // past — or, when there is nothing to step to, the stage is dropped —
    // before the delete, rather than fighting the decoder for the handle.
    if (index == _index) {
      final next = index + 1 < widget.items.length ? index + 1 : index - 1;
      if (next >= 0 && next < widget.items.length) {
        _select(next);
      } else {
        _detachPlayer();
        _barrage.clear();
        setState(() {
          _stageCleared = true;
          _timeline = null;
          _danmakuLoading = false;
        });
      }
    }
    try {
      await File(item.path).delete();
    } on Object {
      if (mounted) showDsToast(context: context, title: t.common.previewDeleteFailed, status: DsStatus.danger);
      return;
    }
    // The row re-reads the disk and greys itself; the stage, if it was the one
    // dropped for the delete, comes back to say 文件不在了 rather than that the
    // preview has nothing to show.
    if (mounted) setState(() => _stageCleared = false);
    // The owner's record follows the file.
    await widget.onDeleted?.call(item);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final device = ref.watch(adaptiveDeviceProvider);
    final playbackLayout = PlaybackLayout.fromFacts(
      facts: AdaptiveLayoutScope.of(context),
      device: device,
      mediaAspectRatio: _aspectRatio,
    );
    // 页头在宽 <840 的窗收窄（第二视图的档）；宽 <600 或高 <480 的窗是
    // 舞台自己——页头与列表列退场，列表走右缘抽屉（与全屏同款）。判定是
    // 窗口的形状，与平台无关：小桌面窗与手机同款。
    final narrow = playbackLayout.windowClass != PlaybackWindowClass.wide;
    final sizeImmersive =
        playbackLayout.windowClass == PlaybackWindowClass.compact || playbackLayout.landscapeImmersive;
    final presentation = ref.watch(roomPresentationProvider);
    // A mode that owns the window takes the whole screen: the header and the
    // list column step out and the bar carries what they held.
    final immersive = _presentation.modeOwnsWindow(presentation);
    final stageOnly = immersive || sizeImmersive;
    // The desktop compact window is a picture too small to carry the page's
    // chrome: its own bar plays, and the overlays stay out of it.
    final pipOwned = presentation == PresentationMode.pip && _presentation.pipOwnsWindow();
    // Cached for `dispose`, where the provider scope may already be gone: the
    // leaving page hands back the screen it took from its own field, not from
    // `ref`.
    _presentationMode = presentation;
    ref.listen<PresentationMode>(roomPresentationProvider, (previous, next) {
      // A phone turns the way the picture is shaped, and only for the system
      // fullscreen; the driver's own exit path puts the lock back.
      if (next == PresentationMode.fullscreen && previous != PresentationMode.fullscreen) {
        applyFullscreenOrientation(_screenOrientation, aspectRatio: _aspectRatio);
      }
      // The chrome folds as a mode takes the window and unfolds as it hands
      // it back; a drawer left open across the switch would hang in a layout
      // that no longer has it.
      if (next == PresentationMode.normal) _setDrawerOpen(false);
    });
    // The layer comes back as a new engine; the timeline it had is gone with
    // the old one, so the page puts the decoded track back on it.
    ref.listen<bool>(playbackSettingsProvider.select((settings) => settings.danmakuVisible), (previous, next) {
      if (next) _scheduleTimeline();
    });
    return PopScope(
      canPop: !immersive && !_theater && !(narrow && _listOpen) && !_drawerOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        // The drawer gives way before anything else, in every arrangement.
        if (_drawerOpen) {
          _setDrawerOpen(false);
          return;
        }
        if (immersive) {
          unawaited(_toggleFullscreen());
          return;
        }
        setState(() {
          _theater = false;
          _listOpen = false;
        });
      },
      child: ColoredBox(
        // The page wears the theme; the picture's own box paints its dark
        // behind it (and the whole page while a mode owns the window, or the
        // window's own shape leaves only the stage).
        color: stageOnly ? _stage : DsTheme.colorsOf(context).canvas,
        child: stageOnly
            ? SafeArea(
                child: _immersiveStage(
                  t,
                  compact: playbackLayout.windowClass == PlaybackWindowClass.compact,
                  pipOwned: pipOwned,
                  ownsWindow: immersive,
                ),
              )
            : SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(t, narrow: narrow),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final localLayout = PlaybackLayout.fromFacts(
                            facts: AdaptiveLayoutScope.of(context),
                            device: device,
                            containerSize: constraints.biggest,
                            mediaAspectRatio: _aspectRatio,
                          );
                          final inline = localLayout.containerClass == PlaybackWindowClass.wide;
                          if (!inline) {
                            // The list is a page in front of the stage, not a
                            // replacement for it: Offstage keeps the player's
                            // slot while the files are up, so coming back does
                            // not restart the take.
                            return Stack(
                              fit: StackFit.expand,
                              children: [
                                Offstage(
                                  offstage: _listOpen,
                                  child: _stageOf(
                                    t,
                                    compact: localLayout.containerClass == PlaybackWindowClass.compact,
                                  ),
                                ),
                                if (_listOpen) _previewList(),
                              ],
                            );
                          }
                          final showPanel = _panelOpen;
                          // The bar's own room is what the stage got, not what the
                          // window has: the list column takes part of the width when expanded.
                          final stageWidth = showPanel && !_theater
                              ? constraints.maxWidth - _listWidth - 10
                              : constraints.maxWidth;
                          final stageLayout = PlaybackLayout.fromFacts(
                            facts: AdaptiveLayoutScope.of(context),
                            device: device,
                            containerSize: Size(stageWidth, constraints.maxHeight),
                            mediaAspectRatio: _aspectRatio,
                          );
                          final stage = _stageOf(t, compact: stageLayout.containerClass == PlaybackWindowClass.compact);
                          // The stage keeps its slot whether the list stands or
                          // not — and the theatre only moves where the list
                          // hangs — so a panel toggle, a collapse or a theatre
                          // flip never re-inflates the player and restarts the
                          // take. Only the list's own slots come and go.
                          final list = showPanel
                              ? _previewList(onCollapse: () => setState(() => _panelOpen = false))
                              : null;
                          final colors = DsTheme.colorsOf(context);
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    stage,
                                    // The theatre: the picture owns the body
                                    // and the list floats over its end edge,
                                    // on the theme's surface so it still reads
                                    // against whatever is playing behind it.
                                    if (_theater && list != null)
                                      PositionedDirectional(
                                        top: DsSpace.s12,
                                        bottom: DsSpace.s12,
                                        end: DsSpace.s12,
                                        width: _listWidth,
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(DsTheme.of(context).radii.card),
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: colors.surface.withValues(alpha: 0.94),
                                              border: Border.all(color: colors.border),
                                            ),
                                            child: list,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (!_theater && list != null) ...[
                                _Splitter(
                                  onDrag: (delta) =>
                                      setState(() => _listWidth = (_listWidth - delta).clamp(_listMin, _listMax)),
                                  onReset: () => setState(() => _listWidth = _listDefault),
                                ),
                                SizedBox(
                                  width: _listWidth,
                                  child: DecoratedBox(
                                    // The column is chrome, not part of the
                                    // picture: it wears the theme's surface and
                                    // its own hairline rather than a white wash
                                    // that only reads on black.
                                    decoration: BoxDecoration(
                                      color: colors.surface,
                                      border: BorderDirectional(start: BorderSide(color: colors.border)),
                                    ),
                                    child: list,
                                  ),
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  /// The list, built once for every arrangement that shows it: the inline
  /// column, the theatre's float and the immersive drawer are three rooms for
  /// the same widget.
  Widget _previewList({VoidCallback? onCollapse}) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final files = _PreviewList(
      items: widget.items,
      current: _index,
      onSelect: _select,
      onOpenFolder: _revealFolderAt,
      onDelete: _deleteAt,
      // The folder a group header names; no groups means no button on the list.
      onOpenGroup: widget.items.any((item) => item.groupPath.trim().isNotEmpty)
          ? (folder) => unawaited(_revealFolder(folder))
          : null,
      autoNext: _autoNext,
      onAutoNext: widget.items.length > 1 ? (value) => setState(() => _autoNext = value) : null,
    );
    // The column carries the entries and the file's info; the danmaku record
    // joins them only when the entry has danmaku to read — an IPTV take has
    // none, and a tab onto an empty record reads as a fault. One column, the
    // room side's own pattern.
    final tab = _listTab == _PreviewListTab.danmaku && !_hasDanmakuSidecar ? _PreviewListTab.files : _listTab;
    final tabs = DsTabs<_PreviewListTab>(
      value: tab,
      onChanged: (tab) => setState(() => _listTab = tab),
      semanticLabel: t.common.previewDanmakuSettings,
      tabs: [
        DsTab(value: _PreviewListTab.files, label: Text(t.common.previewFilesPane)),
        if (_hasDanmakuSidecar) DsTab(value: _PreviewListTab.danmaku, label: Text(t.room.danmakuList)),
        DsTab(value: _PreviewListTab.info, label: Text(t.common.previewInfoPane)),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.border)),
          ),
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              DsSpace.s12,
              DsSpace.s8,
              onCollapse == null ? DsSpace.s12 : DsSpace.s6,
              DsSpace.s8,
            ),
            child: onCollapse == null
                ? tabs
                : Row(
                    spacing: DsSpace.s4,
                    children: [
                      Expanded(child: tabs),
                      DsTooltip(
                        message: t.common.previewCollapseList,
                        child: DsButton.icon(
                          variant: DsButtonVariant.ghost,
                          size: DsSize.sm,
                          semanticLabel: t.common.previewCollapseList,
                          onPressed: onCollapse,
                          icon: const DsIcon(DsIcons.panelRightClose),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        Expanded(
          child: switch (tab) {
            _PreviewListTab.files => files,
            _PreviewListTab.danmaku => _danmakuRecordList(t),
            _PreviewListTab.info => _fileInfoPanel(t),
          },
        ),
      ],
    );
  }

  /// Jumps both the video transport and the barrage timeline to [at].
  void _seekTo(Duration at) {
    final handle = _handle;
    if (handle == null) return;
    setState(() => _position = at);
    _barrage.seekTo(at);
    unawaited(handle.seek(at));
  }

  /// The danmaku record: the decoded timeline as rows — the moment it was
  /// said, then what was said — under its own switch. Tapping any row seeks the
  /// player directly to that moment.
  Widget _danmakuRecordList(Translations t) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final listVisible = ref.watch(playbackSettingsProvider.select((settings) => settings.danmakuListVisible));
    final timeline = _timeline;
    final entries = <(Duration, String, String)>[
      if (timeline != null)
        for (final item in timeline)
          if (item.at case final at?) (at, item.content, (item.userName ?? '').trim()),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    final hasUsers = entries.any((entry) => entry.$3.isNotEmpty);
    String stampOf(Duration at) {
      final hours = at.inHours;
      final minutes = at.inMinutes % 60;
      final seconds = at.inSeconds % 60;
      final mm = minutes.toString().padLeft(2, '0');
      final ss = seconds.toString().padLeft(2, '0');
      return hours > 0 ? '$hours:$mm:$ss' : '$mm:$ss';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.border)),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s8),
            child: Row(
              spacing: DsSpace.s8,
              children: [
                Expanded(
                  child: DsSwitch(
                    value: listVisible,
                    onChanged: (value) =>
                        unawaited(ref.read(playbackSettingsProvider.notifier).setDanmakuListVisible(value: value)),
                    label: Text(t.common.previewDanmakuListVisible),
                  ),
                ),
                if (entries.isNotEmpty)
                  DsBadge(label: Text('${entries.length}', style: theme.typography.numeric(theme.typography.caption))),
              ],
            ),
          ),
        ),
        if (listVisible && entries.isNotEmpty)
          Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12),
            decoration: BoxDecoration(
              color: colors.control,
              border: Border(bottom: BorderSide(color: colors.border)),
            ),
            child: Row(
              spacing: DsSpace.s8,
              children: [
                SizedBox(
                  width: 48,
                  child: Text(
                    t.recorder.sortDuration,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: colors.textSubtle, fontSize: 11),
                  ),
                ),
                Expanded(
                  child: Text(
                    t.room.danmakuList,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: colors.textSubtle, fontSize: 11),
                  ),
                ),
                if (hasUsers)
                  SizedBox(
                    width: 68,
                    child: Text(
                      t.shield.usersTitle,
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(color: colors.textSubtle, fontSize: 11),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: !listVisible
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(DsSpace.s16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: DsSpace.s8,
                      children: [
                        DsIcon(DsIcons.messageSquare, size: 24, color: colors.textSubtle),
                        Text(
                          t.common.previewDanmakuListVisible,
                          textAlign: TextAlign.center,
                          style: theme.typography.caption.copyWith(color: colors.textSubtle),
                        ),
                      ],
                    ),
                  ),
                )
              : entries.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(DsSpace.s16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: DsSpace.s8,
                      children: [
                        DsIcon(DsIcons.messageSquare, size: 24, color: colors.textSubtle),
                        Text(
                          _danmakuLoading ? t.common.previewDanmakuLoading : t.common.previewDanmakuOff,
                          textAlign: TextAlign.center,
                          style: theme.typography.caption.copyWith(color: colors.textSubtle),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: DsSpace.s4),
                  itemCount: entries.length,
                  itemBuilder: (context, index) {
                    final (at, content, user) = entries[index];
                    final nearNow = (_position - at).abs() <= const Duration(seconds: 2);
                    return DsPressable(
                      semanticLabel: '${stampOf(at)} $content',
                      onPressed: _handle == null ? null : () => _seekTo(at),
                      builder: (context, states, _) {
                        final hovered = states.contains(WidgetState.hovered);
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s6),
                          color: nearNow
                              ? colors.accent.withValues(alpha: 0.10)
                              : hovered
                              ? colors.hover
                              : null,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: DsSpace.s8,
                            children: [
                              SizedBox(
                                width: 48,
                                child: Text(
                                  stampOf(at),
                                  style: theme.typography.numeric(
                                    theme.typography.caption.copyWith(
                                      fontSize: 11.5,
                                      color: nearNow || hovered ? colors.accent : colors.textSubtle,
                                      fontWeight: nearNow ? FontWeight.w600 : FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  content,
                                  style: theme.typography.small.copyWith(
                                    color: nearNow ? colors.accent : colors.text,
                                    fontWeight: nearNow ? FontWeight.w500 : null,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                              if (hasUsers)
                                SizedBox(
                                  width: 68,
                                  child: Text(
                                    user,
                                    textAlign: TextAlign.end,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.typography.caption.copyWith(color: colors.textSubtle, fontSize: 11),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  /// The file's own page of facts: what the take is, when it landed, where it
  /// lives and what rides beside it — the column's third reading, so the
  /// caption above carries a name and nothing more.
  Widget _fileInfoPanel(Translations t) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final item = _current;
    if (item == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s8,
          children: [
            DsIcon(DsIcons.fileX, size: 24, color: colors.textSubtle),
            Text(t.common.previewEmpty, style: theme.typography.caption.copyWith(color: colors.textSubtle)),
          ],
        ),
      );
    }
    final file = File(item.path);
    final stat = file.existsSync() ? file.statSync() : null;
    final extension = p.extension(item.path).replaceFirst('.', '').toUpperCase();
    final audioLike = {
      '.mp3',
      '.m4a',
      '.aac',
      '.flac',
      '.wav',
      '.ogg',
      '.opus',
    }.contains('.${extension.toLowerCase()}');
    final kind = audioLike ? t.common.previewKindAudio : t.common.previewKindVideo;
    final sidecar = _sidecarOf(item);
    final coverProvider = _previewCoverImage(item.cover);
    final folder = p.dirname(item.path);
    String two(int value) => value.toString().padLeft(2, '0');
    final modified = stat == null
        ? null
        : '${stat.modified.year}-${two(stat.modified.month)}-${two(stat.modified.day)} '
              '${two(stat.modified.hour)}:${two(stat.modified.minute)}';
    final rows = <(String, String)>[
      (t.common.previewInfoKind, extension.isEmpty ? kind : '$extension · $kind'),
      if (stat != null) (t.common.previewInfoSize, formatDownloadBytes(stat.size)),
      if (modified != null) (t.common.previewInfoModified, modified),
      if (item.subtitle.trim().isNotEmpty) (t.common.previewInfoSource, item.subtitle.trim()),
      (
        t.common.previewInfoDanmakuFile,
        sidecar == null
            ? t.common.previewInfoNone
            : '${p.basename(sidecar)} (${p.extension(sidecar).replaceFirst('.', '').toUpperCase()})',
      ),
    ];
    Widget row(String label, String value, {Widget? tail}) => Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s6, DsSpace.s12, DsSpace.s6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DsSpace.s8,
        children: [
          SizedBox(
            width: 72,
            child: Text(label, style: theme.typography.caption.copyWith(color: colors.textSubtle)),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(color: colors.text),
            ),
          ),
          ?tail,
        ],
      ),
    );
    return ListView(
      padding: const EdgeInsetsDirectional.symmetric(vertical: DsSpace.s8),
      children: [
        if (coverProvider != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, 0, DsSpace.s12, DsSpace.s8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(theme.radii.control(8)),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: DsImage(
                  image: coverProvider,
                  aspectRatio: 16 / 9,
                  semanticLabel: item.title,
                  fallback: ColoredBox(color: colors.control),
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, 0, DsSpace.s12, DsSpace.s4),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                child: Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.labelStrong.copyWith(color: colors.text),
                ),
              ),
              if (widget.items.length > 1)
                Text(
                  '${_index + 1}/${widget.items.length}',
                  style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted)),
                ),
            ],
          ),
        ),
        for (final (label, value) in rows) row(label, value),
        row(
          t.common.previewInfoLocation,
          folder,
          tail: DsButton.icon(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            icon: const DsIcon(DsIcons.folderOpen, size: 14),
            semanticLabel: t.common.previewOpenFolder,
            onPressed: () => unawaited(_revealFolder(folder)),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s12, 0),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.folderOpen, size: 14),
                onPressed: () => unawaited(_revealFolderOf(item.path)),
                child: Text(t.common.previewOpenFolder),
              ),
              DsButton(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.trash2, size: 14),
                onPressed: () => unawaited(_deleteAt(_index)),
                child: Text(t.common.previewDeleteFile),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// The compact window's chrome: the shared small window's corners — the
  /// way back to the preview leading the take's name top-left, the close
  /// top-right — over the player's own transport, which keeps the clip's
  /// line and the sound along the bottom edge; the window's pin stands at
  /// that bar's end (see [_barActions]).
  Widget _pipChrome(Translations t) {
    final theme = DsTheme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final control = PlayerBarTier.controlFootprint(context);
        // The name's room: what the two corner pills and the window's insets
        // leave of the window.
        final nameMax = (constraints.maxWidth - 2 * control - 56).clamp(0, double.infinity).toDouble();
        return PlayerPipChrome(
          visible: _chromeVisible,
          width: constraints.maxWidth,
          control: control,
          onRestore: () {
            final handle = _handle;
            if (handle != null) unawaited(_presentation.exit(handle.id));
          },
          onClose: () {
            unawaited(_handle?.pause());
            final close = ref.read(roomLeaveProvider);
            if (close != null) {
              // A window that hosts this page whole closes itself.
              unawaited(close());
              return;
            }
            // The main window's small window cannot close itself: the take
            // stops and the mode hands the page back (the archive's own
            // rule — the restore verb without the page left playing mute).
            final handle = _handle;
            if (handle != null) unawaited(_presentation.exit(handle.id));
          },
          // The player's own bar wakes under the pointer and settles on its
          // clock; the corners follow it and keep no timer of their own.
          onWake: () {},
          // The top bar is opaque: hand its drags to the window move the
          // picture already starts, so grabbing the title moves the window.
          onDragStart: () {
            final window = ref.read(windowsPipWindowProvider);
            if (window != null) unawaited(window.startDragging());
          },
          restoreLabel: t.common.backToVideo,
          identity: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: nameMax),
            child: Text(
              _current?.title ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.labelStrong.copyWith(color: OnVideoColors.foreground),
            ),
          ),
          foot: false,
        );
      },
    );
  }

  /// The immersive layout, the room's own arrangement: the picture fills the
  /// window and the file list — which the inline layout keeps beside it —
  /// lives on a drawer over the picture's end edge. The drawer opens from the
  /// picture pill's own list button (the top-right verb) rather than a tab
  /// pinned to the edge, so it never crowds the capture and lock pills, and
  /// it closes on a tap of the picture or its own close. [ownsWindow] says
  /// whether a presentation mode holds the window (its Escape hands the
  /// screen back); a stage the window's own shape drove has a back pill
  /// instead, and Escape leaves the page.
  Widget _immersiveStage(Translations t, {required bool compact, required bool pipOwned, required bool ownsWindow}) {
    final stage = _stageOf(t, compact: compact, immersive: true, pipOwned: pipOwned, ownsWindow: ownsWindow);
    if (pipOwned) {
      // The compact window keeps its page's keys: Escape is the way back to
      // it, I raises the stream's figures over the picture. Its chrome is the
      // shared small window's: the corners over the player's own transport,
      // the band at the top moving the window.
      return CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () {
            final handle = _handle;
            if (handle != null) unawaited(_presentation.exit(handle.id));
          },
          const SingleActivator(LogicalKeyboardKey.keyI): () => ref.read(playerStatsVisibleProvider.notifier).toggle(),
        },
        child: Focus(
          autofocus: true,
          child: Stack(
            fit: StackFit.expand,
            children: [
              stage,
              // The band that moves the window: the top 44 px, under the
              // chrome. A double press on it hands the preview back.
              PositionedDirectional(
                start: 0,
                end: 0,
                top: 0,
                height: 44,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onPanStart: (_) =>
                      unawaited(ref.read(windowsPipWindowProvider)?.startDragging() ?? Future<void>.value()),
                  onDoubleTap: () {
                    final handle = _handle;
                    if (handle != null) unawaited(_presentation.exit(handle.id));
                  },
                ),
              ),
              Positioned.fill(child: _pipChrome(t)),
            ],
          ),
        ),
      );
    }
    final colors = DsTheme.colorsOf(context);
    // A phone keeps some picture beside the drawer: the column never takes
    // more than four fifths of the stage's width.
    final drawerWidth = _drawerWidth.clamp(0.0, MediaQuery.sizeOf(context).width * 0.82);
    // The fullscreen picture keeps its page's keys: Escape hands the screen
    // back (the drawer gives way first, as it does to back), I raises the
    // stream's figures.
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () => _leave(context, immersive: ownsWindow, narrow: false),
        const SingleActivator(LogicalKeyboardKey.keyI): () => ref.read(playerStatsVisibleProvider.notifier).toggle(),
      },
      child: Focus(
        autofocus: true,
        child: Stack(
          children: [
            Positioned.fill(child: stage),
            // The window's own shape put the page on the stage (no mode owns
            // the window), so the back pill leads: the header that carried it
            // stepped out with the rest of the chrome.
            if (!ownsWindow)
              PositionedDirectional(
                top: DsSpace.s8,
                start: DsSpace.s12,
                child: PlayerGlassPill(
                  child: PlayerBarButton(
                    icon: DsIcons.arrowLeft,
                    label: t.common.back,
                    onPressed: () => _leave(context, immersive: false, narrow: false),
                  ),
                ),
              ),
            // The list comes from the picture pill's own button now, not a
            // tab pinned to the stage's edge: on a phone that tab shared its
            // strip with the capture and lock pills and none of the three
            // read well. Opened, the drawer slides over the picture; the
            // scrim — a tap on the picture — and its own close hand it back.
            if (_drawerOpen) ...[
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _setDrawerOpen(false),
                  child: const ColoredBox(color: OnVideoColors.dimLight),
                ),
              ),
              PositionedDirectional(
                top: 0,
                bottom: 0,
                end: 0,
                width: drawerWidth,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  builder: (context, entry, child) =>
                      FractionalTranslation(translation: Offset(1 - entry, 0), child: child),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.surface.withValues(alpha: 0.96),
                      border: BorderDirectional(start: BorderSide(color: colors.border)),
                      boxShadow: const [
                        BoxShadow(color: OnVideoColors.dimLight, blurRadius: 16, offset: Offset(-2, 0)),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s4, 0),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  t.common.previewDrawerLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: DsTheme.of(context).typography.labelStrong.copyWith(color: colors.text),
                                ),
                              ),
                              DsButton.icon(
                                variant: DsButtonVariant.ghost,
                                size: DsSize.sm,
                                onPressed: () => _setDrawerOpen(false),
                                icon: const DsIcon(DsIcons.panelRightClose),
                                semanticLabel: t.common.previewCollapseList,
                              ),
                            ],
                          ),
                        ),
                        Expanded(child: _previewList()),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _header(Translations t, {required bool narrow}) {
    final item = _current;
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    final size = narrow ? 30.0 : 32.0;
    Widget button(
      DsIconData icon,
      String semanticLabel, {
      VoidCallback? onPressed,
      bool destructive = false,
      bool active = false,
    }) => DsTooltip(
      message: semanticLabel,
      child: _HeaderButton(
        icon: icon,
        semanticLabel: semanticLabel,
        onPressed: onPressed,
        size: size,
        destructive: destructive,
        active: active,
      ),
    );
    final actions = <Widget>[
      if (narrow)
        button(
          _listOpen ? DsIcons.playCircle : DsIcons.listVideo,
          _listOpen ? t.common.previewBackToStage : t.common.previewListTitle,
          active: _listOpen,
          onPressed: () => setState(() => _listOpen = !_listOpen),
        ),
      if (item case final entry? when entry.exists) ...[
        button(
          DsIcons.externalLink,
          t.common.previewOpenFile,
          onPressed: () => unawaited(openDownloadedPath(context, entry.path)),
        ),
        button(DsIcons.folderOpen, t.common.previewOpenFolder, onPressed: () => unawaited(_revealFolderOf(entry.path))),
        button(
          DsIcons.trash2,
          t.common.previewDeleteFile,
          destructive: true,
          onPressed: () => unawaited(_deleteAt(_index)),
        ),
      ] else if (item != null)
        button(DsIcons.folderOpen, t.common.previewOpenFolder, onPressed: () => unawaited(_revealFolderOf(item.path))),
      if (!narrow)
        button(
          _panelOpen ? DsIcons.panelRightClose : DsIcons.panelRightOpen,
          _panelOpen ? t.common.previewCollapseList : t.common.previewDrawerLabel,
          active: _panelOpen,
          onPressed: () => setState(() => _panelOpen = !_panelOpen),
        ),
    ];
    final primaryTitle = item?.title.trim().isNotEmpty == true ? item!.title : widget.title;
    // The caption carries a name and a place in the list, nothing more: the
    // platform, the size and the moment live on the column's 文件信息 tab,
    // where they have room to read as facts instead of a crowded ribbon.
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, DsSpace.s6, DsSpace.s12, DsSpace.s6),
        child: Row(
          spacing: DsSpace.s8,
          children: [
            DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticLabel: t.common.back,
              onPressed: () => _leave(context, immersive: false, narrow: narrow),
              icon: DsIcon(DsIcons.chevronLeft, color: colors.text),
            ),
            Expanded(
              child: routeCaptionTitle(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 1,
                  children: [
                    Row(
                      spacing: DsSpace.s8,
                      children: [
                        Flexible(
                          child: Text(
                            primaryTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.body.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (widget.items.length > 1)
                          DecoratedBox(
                            decoration: BoxDecoration(color: colors.control, borderRadius: BorderRadius.circular(5)),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              child: Text(
                                '${_index + 1}/${widget.items.length}',
                                style: theme.typography.numeric(
                                  theme.typography.caption.copyWith(fontSize: 11, color: colors.textMuted),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Row(mainAxisSize: MainAxisSize.min, spacing: DsSpace.s4, children: actions),
            RouteCaptionTail(ink: colors.text),
          ],
        ),
      ),
    );
  }

  /// The picture's own ground: dark whatever the theme, because a frame is
  /// read against black and the overlay's ink is cut for it.
  Widget _stageBox(Widget child) => ColoredBox(color: _stage, child: child);

  /// The face of 音频模式: what is playing, said on the stage's own dark. It
  /// covers the frame, so the words are the overlay's ink rather than the
  /// theme's — the same rule the stage's other states follow.
  Widget _audioCover(MediaPreviewItem item) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s12,
      children: [
        const DsIcon(DsIcons.headphones, size: 40, color: OnVideoColors.inkSubtle),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Text(
            item.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: DsTheme.of(context).typography.title.copyWith(color: OnVideoColors.foreground),
          ),
        ),
        if (item.subtitle.isNotEmpty)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Text(
              item.subtitle,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: DsTheme.of(context).typography.caption.copyWith(color: OnVideoColors.inkMuted),
            ),
          ),
      ],
    ),
  );

  Widget _stageOf(
    Translations t, {
    required bool compact,
    bool immersive = false,
    bool pipOwned = false,
    bool ownsWindow = false,
  }) {
    final item = _current;
    if (item == null) {
      // The stage is a picture's black whatever the app's theme, so its words
      // are the overlay's ink rather than the theme's (a light theme's text
      // would be dark on dark).
      return _stageBox(
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s8,
            children: [
              const DsIcon(DsIcons.playCircle, size: 32, color: OnVideoColors.inkSubtle),
              Text(
                t.common.previewEmpty,
                style: DsTheme.of(context).typography.title.copyWith(color: OnVideoColors.foreground),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Text(
                  t.common.previewEmptyDescription,
                  textAlign: TextAlign.center,
                  style: DsTheme.of(context).typography.caption.copyWith(color: OnVideoColors.inkMuted),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (!item.exists) {
      return _stageBox(
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s8,
            children: [
              const DsIcon(DsIcons.fileX, size: 32, color: OnVideoColors.inkSubtle),
              Text(
                t.common.previewFileMissing,
                style: DsTheme.of(context).typography.title.copyWith(color: OnVideoColors.foreground),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Text(
                  t.common.previewFileMissingDescription,
                  textAlign: TextAlign.center,
                  style: DsTheme.of(context).typography.caption.copyWith(color: OnVideoColors.inkMuted),
                ),
              ),
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                leading: const DsIcon(DsIcons.folderOpen, size: 16),
                onPressed: () => unawaited(_revealFolderOf(item.path)),
                child: Text(t.common.previewOpenFolder),
              ),
            ],
          ),
        ),
      );
    }
    final style = ref.watch(danmakuStyleProvider);
    final fps = ref.watch(danmakuEffectiveFpsProvider);
    final visible = ref.watch(playbackSettingsProvider.select((settings) => settings.danmakuVisible));
    final showLayer = visible && _hasDanmaku;
    // The player owns its transport (play, mute, seek, clock); the page owns
    // which file it plays, adds its own verbs to the bar's end, and remounts
    // the picture when the list chooses another.
    // The picture is placed the way the room's is: the viewer's 画面适配 is one
    // rule for every surface in the app, not a choice a preview re-decides.
    final fit = ref.watch(playbackSettingsProvider.select((settings) => settings.fit));
    // The same numbers panel the room puts over a stream, on the same session
    // switch — a viewer who turned it on to read a live bitrate gets it here too.
    final stats = ref.watch(playerStatsVisibleProvider);
    final stage = _stageBox(
      WallpaperVideoPlayer(
        key: ValueKey(item.path),
        uri: File(item.path).uri,
        fit: fit.boxFit,
        // A preview of one take stops on its last frame; looping is the bar's
        // own switch, and the engine only honours it for the next completion.
        loop: false,
        disableSubtitles: true,
        tapTogglesBar: true,
        locked: _locked,
        barKey: _barKey,
        onDoubleTap: () => unawaited(_toggleFullscreen()),
        onSecondaryTap: _desktop ? () => unawaited(_toggleWindowFullscreen()) : null,
        barHideAfter: Duration(
          seconds: ref.watch(adaptiveDeviceProvider).isTv
              ? 0
              : ref.watch(
                  modulePlaybackSettingsProvider(PlayerModule.preview)
                      .select((settings) => settings.controlsAutoHideSeconds),
                ),
        ),
        onHandle: _onHandle,
        onBarVisibleChanged: (value) {
          if (!mounted || _chromeVisible == value) return;
          setState(() {
            _chromeVisible = value;
            if (!value) {
              _ratePanelOpen = false;
              _danmakuPanelOpen = false;
            }
          });
        },
        overlay: _audioOnly ? _audioCover(item) : null,
        barMiddle: _barMiddle(t, compact: compact),
        barActions: _barActions(t),
        barStepBack: _barStep(t, forward: false),
        barStepForward: _barStep(t, forward: true),
        barSound: compact ? null : _barSound(t),
        // The phone's line has no room for the skip pair: the seek layer's
        // drag scrubs the same moments, so the compact bar keeps the
        // transport, the sound and its own verbs.
        showSkip10: !compact,
        barLeading: immersive && !pipOwned && !ownsWindow
            ? PlayerGlassPill(
                child: PlayerBarButton(
                  icon: DsIcons.arrowLeft,
                  label: t.common.back,
                  onPressed: () => _leave(context, immersive: false, narrow: false),
                ),
              )
            : null,
      ),
    );
    final player = _handle;
    final chrome = _chromeVisible;
    final timeline = _timeline;
    final layers = <Widget>[
      stage,
      // Mounted directly over the stage (not inside WallpaperVideoPlayer's
      // post-boot overlay) so the layer is always over a live attached
      // BarrageEngine across cold open, item switches, and fullscreen changes.
      // The comments themselves ride the transport ticks as pushes — the
      // room's own path — so a remount here loses nothing.
      if (!_audioOnly && showLayer && timeline != null)
        Positioned.fill(
          child: IgnorePointer(
            child: _TimelineBarrageLayer(
              key: ValueKey('media-preview-danmaku:${item.path}'),
              config: playerBarrageConfig(style, fps, family: resolvedFontFamily(style.fontFamily)),
              controller: _barrage,
            ),
          ),
        ),
      if (player != null && stats)
        Positioned.fill(
          child: IgnorePointer(child: PlayerStatsOverlay(handle: player)),
        ),
      if (_volumeHud case final value?)
        PositionedDirectional(
          end: DsSpace.s20,
          top: 0,
          bottom: 0,
          child: PlayerVolumeHud(value: value),
        ),
      if (chrome && !_locked && !pipOwned)
        PositionedDirectional(
          top: DsSpace.s12,
          end: DsSpace.s12,
          child: _topActions(t, immersive: immersive),
        ),
      // Right-middle floating cluster: screenshot stacked directly above lock,
      // matching the live room's exact side-edge placement.
      if (chrome && !pipOwned)
        PositionedDirectional(
          end: DsSpace.s12,
          top: 0,
          bottom: 0,
          child: Center(child: _captureLockCluster(t)),
        ),
      // In-video speed picker popover anchored above the bottom bar button
      // (identical to the live room's quality picker — never pops the page).
      if (_ratePanelOpen && !_locked && !pipOwned)
        Positioned.fill(
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _ratePanelOpen = false),
                ),
              ),
              PlayerPanelHost(
                anchorKey: _rateAnchor,
                barKey: _barKey,
                width: 148,
                // The bar draws the seek row above the transport row: hung on
                // the bar's top the card floats a whole row above its own
                // button; on the button it reads as the button's own menu.
                hugTrigger: true,
                child: PlayerOverlayPanel(
                  title: t.player.speed,
                  width: 148,
                  children: [
                    for (final value in kPreviewRates)
                      PlayerPanelOption(
                        label: playerRateLabel(value),
                        selected: value == _rate,
                        onPressed: () {
                          setState(() => _ratePanelOpen = false);
                          unawaited(_setRate(value));
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      // In-video danmaku quick settings popover anchored above the gear button
      // (identical to the live room's danmaku settings popover).
      if (_danmakuPanelOpen && !_locked && !pipOwned)
        Positioned.fill(
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _danmakuPanelOpen = false),
                ),
              ),
              PlayerPanelHost(
                anchorKey: _danmakuAnchor,
                barKey: _barKey,
                width: 280,
                hugTrigger: true,
                child: PlayerOverlayPanel(
                  title: t.settings.navDanmaku,
                  width: 280,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(DsSpace.s12, 0, DsSpace.s12, DsSpace.s6),
                      child: PlayerDanmakuQuickControls(
                        onWake: () {},
                        onAdvanced: () {
                          setState(() => _danmakuPanelOpen = false);
                          _openDanmakuSettings();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
    ];
    final stack = Listener(
      onPointerSignal: (signal) {
        if (_locked || _ratePanelOpen || _danmakuPanelOpen) return;
        if (signal is PointerScrollEvent) _wheelVolume(signal.scrollDelta.dy);
      },
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onVerticalDragStart: _locked ? null : (_) => _beginVolumeDrag(),
        onVerticalDragUpdate: _locked ? null : (move) => _dragVolumeBy(move.delta.dy),
        child: Stack(fit: StackFit.expand, children: layers),
      ),
    );
    return stack;
  }

  /// Right-middle floating cluster matching the live room's `_captureLockCluster`:
  /// screenshot button stacked directly over the controls lock toggle.
  Widget _captureLockCluster(Translations t) {
    final handle = _handle;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s4,
      children: [
        if (!_locked && (handle?.canCaptureScreenshot ?? false) && _current?.exists == true)
          PlayerGlassPill(
            child: PlayerBarButton(
              icon: DsIcons.camera,
              label: t.player.screenshot,
              onPressed: () => unawaited(_screenshot()),
            ),
          ),
        PlayerGlassPill(
          child: PlayerBarButton(
            icon: _locked ? DsIcons.unlock : DsIcons.lock,
            label: _locked ? t.room.unlockControls : t.room.lockControls,
            selected: _locked,
            onPressed: () => setState(() {
              _locked = !_locked;
              if (_locked) {
                _ratePanelOpen = false;
                _danmakuPanelOpen = false;
              }
            }),
          ),
        ),
      ],
    );
  }

  /// The verbs that act on the picture itself, parked at its top-right corner
  /// in one glass pill — the room cluster's single form: where the picture
  /// goes (投屏, the small window) and the ⋮ that holds the quieter ones,
  /// never separate pills drifting apart. The page header keeps only the
  /// file's own errands, so a verb never moves between two bars depending on
  /// how the window is dressed.
  Widget _topActions(Translations t, {required bool immersive}) {
    final handle = _handle;
    final pip = ref.watch(roomPresentationProvider) == PresentationMode.pip;
    // The frame's copy lives on the picture's right edge now — the
    // picture's own action column — so the cluster keeps the where-to verbs
    // only.
    return PlayerGlassPill(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: DsSpace.s4,
        children: [
          // The file list leads on a stage that has no page header to carry
          // it — the phone's and fullscreen's way in, and the verb that
          // answers "what else is there" before "where does the picture go".
          // It opens the end-edge drawer, never a full-body swap.
          if (immersive)
            PlayerBarButton(
              icon: DsIcons.listVideo,
              label: t.common.previewDrawerLabel,
              selected: _drawerOpen,
              onPressed: () => _setDrawerOpen(!_drawerOpen),
            ),
          // The small window leads the cluster, the room's own order: where
          // the picture goes comes before what is done to it.
          if (handle != null && _presentation.pipAvailable())
            PlayerBarButton(
              icon: pip ? DsIcons.pictureInPicture2 : DsIcons.pictureInPicture,
              label: pip ? t.player.pipOff : t.player.pipOn,
              onPressed: () => unawaited(_togglePip()),
            ),
          // 投屏 of the file itself. A renderer cannot read this disk, but the
          // DLNA backend serves the path over the LAN through its own media
          // server, so a finished take casts the way a stream does.
          if (_current case final entry? when entry.exists)
            PlayerBarButton(
              icon: DsIcons.cast,
              label: t.player.cast,
              onPressed: () =>
                  unawaited(showCastUriDialog(context, url: File(entry.path).uri.toString(), title: entry.title)),
            ),
          // The mini window is the destinations' last stop: keep the frame,
          // send it to a TV, shrink it to a corner of the app.
          if (_miniWindowReady && ref.watch(playbackSettingsProvider.select((settings) => settings.floatWindow)))
            PlayerBarButton(
              icon: DsIcons.appWindow,
              label: t.common.miniWindow,
              onPressed: () => unawaited(_enterMiniWindow()),
            ),
          PlayerBarButton(
            icon: DsIcons.ellipsisVertical,
            label: t.common.more,
            onPressed: () => unawaited(
              // The room's container: a side panel on a wide window, a bottom
              // sheet on a narrow one. The StatefulBuilder is the panel's own
              // redraw — the page's fields and the providers flip synchronously
              // under a pick, and the panel reads them again, so a switch never
              // waits for the page's rebuild to look flipped.
              showPlayerMoreContainer(
                context,
                content: (context, {required labeled}) => StatefulBuilder(
                  builder: (context, setPanel) {
                    final settings = ref.read(playbackSettingsProvider);
                    final visible = settings.danmakuVisible;
                    final stats = ref.read(playerStatsVisibleProvider);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: DsSpace.s12,
                      children: [
                        // What the panel does, over what it sets: the sound without
                        // the picture, the take from the top again, and — in the
                        // page's own layout — the list column floating over the
                        // picture, which a narrow window has no room for and a
                        // mode that owns the window does not need. The cast, the
                        // small window and the mini window ride the corner cluster.
                        PlayerMoreTiles(
                          tiles: [
                            PlayerMoreTile(
                              color: PlayerMoreHues.audio,
                              icon: DsIcons.headphones,
                              label: _audioOnly ? t.player.restoreVideo : t.player.audioOnlyMode,
                              lit: _audioOnly,
                              onTap: handle == null
                                  ? null
                                  : () {
                                      unawaited(_setAudioOnly(!_audioOnly));
                                      setPanel(() {});
                                    },
                            ),
                            PlayerMoreTile(
                              color: PlayerMoreHues.loop,
                              icon: DsIcons.repeat,
                              label: t.common.previewLoop,
                              lit: _loop,
                              onTap: handle == null
                                  ? null
                                  : () {
                                      unawaited(_setLoop(!_loop));
                                      setPanel(() {});
                                    },
                            ),
                            if (!immersive)
                              PlayerMoreTile(
                                color: PlayerMoreHues.switchOver,
                                icon: DsIcons.layoutHeaderSidebarRight,
                                label: _theater ? t.room.theaterOff : t.room.theaterOn,
                                lit: _theater,
                                onTap: () {
                                  setState(() => _theater = !_theater);
                                  setPanel(() {});
                                },
                              ),
                          ],
                        ),
                        DsListSection(
                          children: [
                            // The pace and the picture's shape: a choice each, the
                            // current word on the row and the pick on a panel of its
                            // own — where six shapes never have to share this one.
                            PlayerMoreRow(
                              label: t.player.speed,
                              leading: DsIcons.timer,
                              value: playerRateLabel(_rate),
                              onTap: () => unawaited(
                                showPlayerChoicePanel(
                                  context,
                                  title: t.player.speed,
                                  options: [
                                    for (final value in kPreviewRates)
                                      PlayerChoiceOption(
                                        label: playerRateLabel(value),
                                        selected: value == _rate,
                                        onPick: () => unawaited(_setRate(value)),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            PlayerMoreRow(
                              label: t.settings.fit,
                              leading: DsIcons.scaling,
                              value: fitLabels(t)[settings.fit.index],
                              onTap: () => unawaited(
                                showPlayerChoicePanel(
                                  context,
                                  title: t.settings.fit,
                                  options: [
                                    for (final option in PlaybackFit.values)
                                      PlayerChoiceOption(
                                        label: fitLabels(t)[option.index],
                                        selected: option == settings.fit,
                                        // The pick holds the notifier: it runs once the
                                        // choice panel is gone.
                                        onPick: () =>
                                            unawaited(ref.read(playbackSettingsProvider.notifier).setFit(option)),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            // A take with a sidecar keeps the pair, a take without one
                            // says why the switch stands down.
                            PlayerMoreRow(
                              label: _danmakuLoading
                                  ? t.common.previewDanmakuLoading
                                  : _hasDanmaku
                                  ? (visible ? t.common.danmakuOff : t.common.danmakuOn)
                                  : t.common.previewDanmakuOff,
                              leading: DsIcons.captions,
                              value: null,
                              onTap: _hasDanmaku
                                  ? () {
                                      unawaited(
                                        ref.read(playbackSettingsProvider.notifier).setDanmakuVisible(value: !visible),
                                      );
                                      setPanel(() {});
                                    }
                                  : null,
                              trailing: DsSwitch(
                                value: _hasDanmaku && visible,
                                onChanged: _hasDanmaku
                                    ? (_) {
                                        unawaited(
                                          ref
                                              .read(playbackSettingsProvider.notifier)
                                              .setDanmakuVisible(value: !visible),
                                        );
                                        setPanel(() {});
                                      }
                                    : null,
                              ),
                            ),
                            // The settings door: the container gives way, the page
                            // takes the walk to the danmaku section itself.
                            PlayerMoreRow(
                              label: t.common.previewDanmakuSettings,
                              leading: DsIcons.slidersHorizontal,
                              value: null,
                              onTap: () {
                                Navigator.of(context).pop();
                                _openDanmakuSettings();
                              },
                            ),
                            // Read fresh on the panel's own redraw: the pick flips the
                            // provider under the row, and this switch is the first
                            // thing the redraw reads.
                            PlayerMoreRow(
                              label: t.player.statsToggle,
                              leading: DsIcons.activity,
                              value: null,
                              onTap: handle == null
                                  ? null
                                  : () {
                                      ref.read(playerStatsVisibleProvider.notifier).toggle();
                                      setPanel(() {});
                                    },
                              trailing: DsSwitch(
                                value: stats,
                                onChanged: (_) {
                                  ref.read(playerStatsVisibleProvider.notifier).toggle();
                                  setPanel(() {});
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: DsSpace.s12),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Mirrors the live room's bottom-bar middle cluster: always-available
  /// danmaku toggle & settings popover gear, plus the live-room `PlayerBarChoice`
  /// playback speed selector anchored to its in-video popover.
  List<Widget> _barMiddle(Translations t, {required bool compact}) {
    final presentation = ref.watch(roomPresentationProvider);
    if (presentation == PresentationMode.pip) return const [];
    final visible = ref.watch(playbackSettingsProvider.select((settings) => settings.danmakuVisible));
    final handle = _handle;
    return [
      // The toggle and the style gear exist only where danmaku can: a take
      // without a sidecar would offer buttons over nothing.
      if (_hasDanmakuSidecar) ...[
        PlayerBarButton(
          iconAsset: visible ? 'assets/icons/danmaku-on.svg' : 'assets/icons/danmaku-off.svg',
          label: visible ? t.common.danmakuOff : t.common.danmakuOn,
          onPressed: () => unawaited(ref.read(playbackSettingsProvider.notifier).setDanmakuVisible(value: !visible)),
        ),
        if (!compact)
          PlayerBarButton(
            key: _danmakuAnchor,
            iconAsset: 'assets/icons/danmaku-settings.svg',
            label: t.settings.navDanmaku,
            selected: _danmakuPanelOpen,
            onPressed: () => setState(() {
              _ratePanelOpen = false;
              _danmakuPanelOpen = !_danmakuPanelOpen;
            }),
          ),
      ],
      if (handle != null)
        PlayerBarChoice(
          anchorKey: _rateAnchor,
          label: t.player.speed,
          value: playerRateLabel(_rate),
          icon: DsIcons.timer,
          selected: _ratePanelOpen,
          compact: compact,
          onPressed: () => setState(() {
            _danmakuPanelOpen = false;
            _ratePanelOpen = !_ratePanelOpen;
          }),
        ),
    ];
  }

  /// The bar's right end, the picture's bottom-right corner: the window pair
  /// — the desktop's window-fullscreen, then the system fullscreen. The frame
  /// copy and the floating mini window live at the picture's top-right pill —
  /// the session verbs' own corner — so the bar keeps no second copy of them.
  ///
  /// The small window has no fullscreen to toggle: there the corner is the
  /// window's pin, the one window verb a small window has.
  List<Widget> _barActions(Translations t) {
    final handle = _handle;
    final presentation = ref.watch(roomPresentationProvider);
    if (presentation == PresentationMode.pip) {
      final pinned = ref.watch(playbackSettingsProvider.select((settings) => settings.windowsPipAlwaysOnTop));
      return [
        PlayerBarButton(
          icon: pinned ? DsIcons.pin : DsIcons.pinOff,
          label: pinned ? t.player.unpin : t.player.pinOnTop,
          selected: pinned,
          onPressed: () {
            final next = !ref.read(playbackSettingsProvider).windowsPipAlwaysOnTop;
            unawaited(ref.read(playbackSettingsProvider.notifier).setWindowsPipAlwaysOnTop(value: next));
            // The window may be on its way down when the toggle lands: a
            // rejected platform verb must not fall into the zone unheard (the
            // huya player's own net).
            unawaited(ref.read(desktopWindowHostProvider).setAlwaysOnTop(value: next).catchError((Object _) {}));
          },
        ),
      ];
    }
    final windowFullscreen = presentation == PresentationMode.windowFullscreen;
    return [
      // The window's own shape with the arrows that say which way it
      // goes — the pair every player's bar wears.
      if (_desktop)
        PlayerBarButton(
          icon: windowFullscreen ? DsIcons.squareShrinkUpLeftDownRight : DsIcons.squareExpandUpRightDownLeft,
          label: windowFullscreen ? t.player.windowFullscreenOff : t.player.windowFullscreenOn,
          selected: windowFullscreen,
          onPressed: handle == null ? null : () => unawaited(_toggleWindowFullscreen()),
        ),
      PlayerBarButton(
        icon: presentation == PresentationMode.fullscreen ? DsIcons.minimize : DsIcons.maximize,
        label: presentation == PresentationMode.fullscreen ? t.room.fullscreenOff : t.room.fullscreenOn,
        selected: presentation == PresentationMode.fullscreen,
        onPressed: handle == null ? null : () => unawaited(_toggleFullscreen()),
      ),
    ];
  }

  /// The step to the take before or after this one, where there is one: the
  /// steps a series walks from the bar, either side of play. The small window
  /// is too small to walk in, and keeps the transport alone.
  Widget? _barStep(Translations t, {required bool forward}) {
    final first = _index <= 0;
    final last = _index >= widget.items.length - 1;
    if (first && !forward || last && forward) return null;
    if (ref.watch(roomPresentationProvider) == PresentationMode.pip) return null;
    return PlayerBarButton(
      icon: forward ? DsIcons.skipForward : DsIcons.skipBack,
      label: forward ? t.common.previewNext : t.common.previewPrevious,
      onPressed: () => _select(_index + (forward ? 1 : -1)),
    );
  }

  /// The sound's level beside the mute: a drag or a wheel on the picture sets
  /// it too.
  Widget _barSound(Translations t) {
    final handle = _handle;
    return SizedBox(
      width: 96,
      child: DsSlider(
        value: _volume,
        semanticLabel: t.player.volume,
        style: const DsSliderStyle(
          height: 24,
          trackHeight: 4,
          trackColor: OnVideoColors.track,
          fillColor: OnVideoColors.foreground,
          thumbColor: OnVideoColors.foreground,
          thumbSize: 12,
        ),
        onChanged: handle == null ? null : (value) => unawaited(_setVolume(value)),
      ),
    );
  }

  /// Whether this host offers the in-app window-fullscreen button: a desktop
  /// can fill its own window, a phone has nothing to fill.
  bool get _desktop =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.linux);
}

/// The list itself: what the page can play, current entry first-class.
/// The list column's two readings: the entries, and the danmaku record.
enum _PreviewListTab { files, danmaku, info }

final class _PreviewList extends StatelessWidget {
  const _PreviewList({
    required this.items,
    required this.current,
    required this.onSelect,
    required this.onOpenFolder,
    required this.onDelete,
    this.onOpenGroup,
    this.autoNext = false,
    this.onAutoNext,
  });

  final List<MediaPreviewItem> items;
  final int current;
  final ValueChanged<int> onSelect;

  /// The row's own file verbs: where the entry sits, and taking it away.
  final ValueChanged<int> onOpenFolder;
  final ValueChanged<int> onDelete;

  /// A group header's folder: the room whose takes are listed under it. Null
  /// when the caller has no groups, which is the flat list every other module
  /// hands the page.
  final ValueChanged<String>? onOpenGroup;

  /// Whether a finished entry leads to the next one, and the switch that sets
  /// it — the switch only exists once the list has a next to lead to.
  final bool autoNext;
  final ValueChanged<bool>? onAutoNext;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    if (items.isEmpty) {
      return Center(
        child: Text(t.common.previewEmpty, style: theme.typography.caption.copyWith(color: colors.textSubtle)),
      );
    }
    // The run reads as the tree that filed it: a header names the room whose
    // takes follow it. Items that carry no group — a download queue, a loose
    // clip — stay the plain numbered list they always were.
    final lines = <_PreviewLine>[];
    String? seen;
    for (var index = 0; index < items.length; index++) {
      final group = items[index].groupLabel.trim();
      if (group.isNotEmpty && group != seen) {
        final under = items.where((item) => item.groupLabel.trim() == group).toList();
        lines.add(
          _PreviewLine.header(
            group,
            under.length,
            items[index].groupPath,
            // The group's own picture, said once over the rows that repeat the
            // same series title thirty times. A task queued before the queue
            // kept covers has none, so the first one the group holds wins.
            under.map((item) => item.cover.trim()).firstWhere((cover) => cover.isNotEmpty, orElse: () => ''),
          ),
        );
        seen = group;
      }
      lines.add(_PreviewLine.item(index));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.border)),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s8),
            child: Row(
              spacing: DsSpace.s8,
              children: [
                Text(
                  t.common.previewCount(count: items.length),
                  style: theme.typography.caption.copyWith(color: colors.textMuted, fontWeight: FontWeight.w500),
                ),
                const Spacer(),
                if (onAutoNext case final setAutoNext?)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: DsSpace.s6,
                    children: [
                      Text(t.common.previewAutoNext, style: theme.typography.caption.copyWith(color: colors.textMuted)),
                      DsSwitch(value: autoNext, onChanged: setAutoNext),
                    ],
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: DsSpace.s6),
            itemCount: lines.length,
            itemBuilder: (context, position) {
              final header = lines[position].group;
              if (header != null) {
                return _PreviewHeader(
                  label: header,
                  count: lines[position].count,
                  folder: lines[position].folder,
                  cover: lines[position].cover,
                  onOpen: onOpenGroup,
                );
              }
              final index = lines[position].index;
              final item = items[index];
              final selected = index == current;
              final exists = item.exists;
              final coverProvider = _previewCoverImage(item.cover);
              return DsPressable(
                semanticLabel: item.title,
                onPressed: () => onSelect(index),
                builder: (context, states, _) {
                  final hovered = states.contains(WidgetState.hovered);
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: 2),
                    padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, DsSpace.s6, DsSpace.s6, DsSpace.s6),
                    decoration: DsBoxDecoration(
                      color: selected
                          ? colors.accent.withValues(alpha: 0.14)
                          : hovered
                          ? colors.hover
                          : null,
                      borderRadius: BorderRadius.circular(10),
                      shadows: selected ? [DsShadow.innerRing(colors.accent.withValues(alpha: 0.32))] : const [],
                    ),
                    child: Row(
                      spacing: DsSpace.s8,
                      children: [
                        // Mini 16:9 thumbnail with active play badge or index pill
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: SizedBox(
                            width: 76,
                            height: 44,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                DsImage(
                                  image: coverProvider,
                                  width: 76,
                                  height: 44,
                                  semanticLabel: item.title,
                                  fallback: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [colors.control, colors.controlHover],
                                      ),
                                    ),
                                    child: Center(child: DsIcon(DsIcons.video, size: 16, color: colors.textSubtle)),
                                  ),
                                ),
                                if (selected)
                                  ColoredBox(
                                    color: OnVideoColors.scrim,
                                    child: Center(
                                      child: Container(
                                        width: 24,
                                        height: 24,
                                        decoration: BoxDecoration(color: colors.accent, shape: BoxShape.circle),
                                        alignment: Alignment.center,
                                        child: DsIcon(DsIcons.play, size: 12, color: colors.onAccent),
                                      ),
                                    ),
                                  )
                                else
                                  PositionedDirectional(
                                    start: 4,
                                    top: 4,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: OnVideoColors.scrimDeep,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                        child: Text(
                                          '${index + 1}',
                                          style: theme.typography.numeric(
                                            theme.typography.caption.copyWith(
                                              fontSize: 10,
                                              height: 1.1,
                                              color: OnVideoColors.foreground,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            spacing: 2,
                            children: [
                              Text(
                                item.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.typography.small.copyWith(
                                  color: !exists
                                      ? colors.textSubtle
                                      : selected
                                      ? colors.accent
                                      : colors.text,
                                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                                  height: 1.25,
                                ),
                              ),
                              if (item.subtitle.isNotEmpty)
                                Text(
                                  item.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.typography.numeric(
                                    theme.typography.caption.copyWith(color: colors.textMuted, fontSize: 11),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (!exists) DsIcon(DsIcons.fileX, size: 14, color: colors.danger.fill),
                        if (exists)
                          DsMenuAnchor(
                            semanticLabel: t.common.more,
                            align: DsAlign.end,
                            builder: (context, controller, child) => DsPressable(
                              semanticLabel: t.common.more,
                              onPressed: controller.toggle,
                              builder: (context, states, _) {
                                final menuHovered = states.contains(WidgetState.hovered);
                                return Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: menuHovered ? colors.hover : null,
                                  ),
                                  child: Center(
                                    child: DsIcon(
                                      DsIcons.ellipsisVertical,
                                      size: 14,
                                      color: menuHovered || hovered ? colors.text : colors.textSubtle,
                                    ),
                                  ),
                                );
                              },
                            ),
                            items: [
                              DsMenuItem(
                                leading: const DsIcon(DsIcons.folderOpen),
                                label: Text(t.common.previewOpenFolder),
                                onPressed: () => onOpenFolder(index),
                              ),
                              DsMenuItem(
                                leading: const DsIcon(DsIcons.trash2),
                                label: Text(t.common.previewDeleteFile),
                                destructive: true,
                                onPressed: () => onDelete(index),
                              ),
                            ],
                          ),
                      ],
                    ),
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

/// The draggable line between the picture and the list.
final class _Splitter extends StatelessWidget {
  const _Splitter({required this.onDrag, required this.onReset});

  /// How far the pointer moved; the page turns it into a width.
  final ValueChanged<double> onDrag;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    // A drag-only seam says nothing to a reader; it carries its name. Its
    // line wears the theme's own border: the seam sits on the page, not on
    // the picture, and a white wash on it only reads in the dark theme.
    return Semantics(
      label: context.t.common.previewSplitter,
      child: MouseRegion(
        cursor: SystemMouseCursors.resizeLeftRight,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (details) => onDrag(details.delta.dx),
          // A double press is the way back to the width the page starts with.
          onDoubleTap: onReset,
          child: SizedBox(
            width: 10,
            child: Center(
              child: SizedBox(width: 1, height: 48, child: ColoredBox(color: DsTheme.colorsOf(context).border)),
            ),
          ),
        ),
      ),
    );
  }
}

/// One icon in the preview's header.
final class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.icon,
    required this.semanticLabel,
    this.onPressed,
    this.size = 32,
    this.destructive = false,
    this.active = false,
  });

  final DsIconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final double size;
  final bool destructive;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    return DsPressable(
      semanticLabel: semanticLabel,
      onPressed: onPressed,
      builder: (context, states, _) {
        final hovered = states.contains(WidgetState.hovered);
        final background = active
            ? colors.accent.withValues(alpha: 0.14)
            : hovered
            ? (destructive ? colors.danger.fill.withValues(alpha: 0.12) : colors.hover)
            : null;
        final ink = onPressed == null
            ? colors.textSubtle
            : active
            ? colors.accent
            : hovered && destructive
            ? colors.danger.fill
            : hovered
            ? colors.text
            : colors.textMuted;
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), color: background),
          child: Center(child: DsIcon(icon, size: 16, color: ink)),
        );
      },
    );
  }
}

/// The glass tab that waits at the immersive picture's end edge: a chevron
/// and the drawer's name written down the strip — the room's chat drawer's
/// own tab, saying 列表 instead of 弹幕列. A hover summons the column; a tap
/// does the same where there is no pointer.
/// The folder a preview's file lives in, for a caller that wants it.
String previewFolderOf(MediaPreviewItem item) => p.dirname(item.path);

/// One line of the preview list: an entry, or the header naming the folder the
/// entries under it came from.
final class _PreviewLine {
  const _PreviewLine.item(this.index) : group = null, count = 0, folder = '', cover = '';
  const _PreviewLine.header(this.group, this.count, this.folder, this.cover) : index = -1;

  final int index;
  final String? group;
  final int count;

  /// The folder the header names, which is what its button opens — the label is
  /// the room's title, not a path anyone can show in a file manager.
  final String folder;

  /// The group's picture, empty when none of its entries carries one.
  final String cover;
}

/// The group's own line: what it is, how many it holds, and the one verb a
/// folder answers to on its own — showing it in the file manager. Its picture
/// sits here rather than on every row under it, because thirty episodes of one
/// series share it.
/// Resolves a preview item's cover string — either a network URL or a local
/// frame file on disk — into an [ImageProvider].
ImageProvider? _previewCoverImage(String cover) {
  final trimmed = cover.trim();
  if (trimmed.isEmpty) return null;
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return cachedImage(trimmed, policy: ImageCachePolicies.videoCover);
  }
  final file = File(trimmed);
  if (!file.existsSync()) return null;
  return FileImage(file);
}

final class _PreviewHeader extends StatelessWidget {
  const _PreviewHeader({required this.label, required this.count, required this.folder, this.cover = '', this.onOpen});

  final String label;
  final int count;
  final String folder;

  /// The series' or room's picture; empty leaves the line as the text it was.
  final String cover;

  /// Null leaves the header as plain text, which is all a list without folders
  /// can offer.
  final ValueChanged<String>? onOpen;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final coverProvider = _previewCoverImage(cover);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s12, DsSpace.s8, DsSpace.s4),
      child: Row(
        spacing: DsSpace.s8,
        children: [
          if (coverProvider != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(theme.radii.control(26)),
              child: SizedBox(
                width: 26,
                height: 26,
                child: DsImage(
                  image: coverProvider,
                  aspectRatio: 1,
                  semanticLabel: label,
                  fallback: ColoredBox(color: colors.control),
                ),
              ),
            ),
          Expanded(
            child: Row(
              spacing: DsSpace.s6,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  t.common.previewCount(count: count),
                  style: theme.typography.caption.copyWith(color: colors.textSubtle, fontSize: 11),
                ),
              ],
            ),
          ),
          if (onOpen case final open?)
            DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.xs,
              onPressed: folder.trim().isEmpty ? null : () => open(folder),
              icon: const DsIcon(DsIcons.folderOpen, size: 14),
              semanticLabel: t.common.previewOpenFolder,
            ),
        ],
      ),
    );
  }
}

/// Mounts the flying layer's engine host over the stage. The comments ride
/// the transport ticks as pushes, so the layer itself holds no timeline — a
/// remount (cold open, item switch, fullscreen transition) loses nothing.
final class _TimelineBarrageLayer extends StatelessWidget {
  const _TimelineBarrageLayer({required this.config, required this.controller, super.key});

  final BarrageConfig config;
  final BarrageController controller;

  @override
  Widget build(BuildContext context) {
    return FlameBarrageWidget(config: config, emojiAtlas: EmojiAtlas.instance, controller: controller);
  }
}
