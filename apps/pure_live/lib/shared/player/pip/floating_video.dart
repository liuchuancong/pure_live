import 'dart:async' show Completer, StreamSubscription, Timer, unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// The playback commands (open/play/pause/seek) are an extension on
// PlayerHandle, so the barrel import stays whole — a `show` list would
// leave the extension behind.
import 'package:media_core/media_core.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/app/windows/tray/tray_playback_binding.dart' show TrayPlaybackBinding;
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/enums/app_module.dart' show AppModule;
import 'package:pure_live/shared/layout/layout.dart';
import 'package:pure_live/shared/player/control_bar/player_bar_tier.dart' show PlayerBarButton, PlayerBarTier;
import 'package:pure_live/shared/player/layout/playback_layout.dart';
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/player/pip/player_pip_chrome.dart' show PlayerPipChrome, PlayerPipVerb;
import 'package:pure_live/shared/player/pip/player_small_window.dart' show PlayerSmallWindowIdentity;
import 'package:pure_live/shared/player/screenshot/player_screenshot.dart' show capturePlayerFrame;
import 'package:pure_live/shared/player/seek/player_seek_layer.dart' show PlayerSeekLayer;
import 'package:pure_live/shared/player/teardown/player_teardown.dart' show silencePlayer;

/// What a playing page hands the floating mini window (小窗播放).
///
/// The window never inherits the page's [PlayerHandle]: handles belong to
/// their module's kernel, and the module wall disposes the kernel — handles
/// and all — the moment the shell moves on, which is exactly when a mini
/// window must keep playing. Instead the handoff carries the source the page
/// was playing, and the window opens its own handle on the app-level
/// [floatingVideoKernelProvider], seeking to [resume] so nothing is lost but
/// the reopening beat.
final class FloatingVideoHandoff {
  /// Creates the handoff.
  const FloatingVideoHandoff({
    required this.title,
    required this.open,
    this.resume = Duration.zero,
    this.duration = Duration.zero,
    this.rate,
    this.muted,
    this.volume,
    this.module = AppModule.vod,
    this.live = false,
    this.cover = '',
    this.onClose,
  });

  /// What the window's drag bar says.
  final String title;

  /// The content's cover — the video's own picture, a small tile before the
  /// name on the window's top strip, the way the live room's floating window
  /// carries the streamer's avatar. Empty leaves the name alone.
  final String cover;

  /// The module the content came from, so the tray's entry names the right
  /// station: the window itself lives above every module, but the sound is
  /// the handing page's, and the tray should tell the viewer whose.
  final AppModule module;

  /// Opens the picture on the window's kernel. The closure captures whatever
  /// the page needed at handoff time (the source, the preferred backend), so
  /// the window stays a bystander to the page's own wiring.
  final Future<PlayerHandle> Function(PlayerKernel kernel) open;

  /// Where the page had got to; the window seeks here once its own handle is
  /// open.
  final Duration resume;

  /// The length the handing page resolved for what it plays — metadata
  /// standing in where the window's own handle may carry a swallowed zero
  /// (a composite DASH open can miss the engine's one-shot duration event).
  /// Zero leaves the window to its handle's own reading alone.
  final Duration duration;

  /// The page's playback rate, kept so a 2× take stays 2× in the window.
  final double? rate;

  /// The page's mute state, kept so a muted take stays muted.
  final bool? muted;

  /// The page's own level, kept so the window is exactly as loud as the
  /// picture it took over — a fresh handle starts at its engine's default,
  /// which read as a different video under the same stream.
  final double? volume;

  /// Whether the picture is a live stream: a live line has no length to
  /// read, so the window draws no seek line and never calls the take
  /// "completed" from a stream that has no end.
  final bool live;

  /// Hears the window's last transport when it closes, whichever way it
  /// closes — the ✕, the expand button, or a newer video superseding it.
  /// `reopen` says the viewer asked for the page back; the page pushes its
  /// own route there, resuming from `position` where it supports one.
  /// `duration` and `completed` come from the window's own handle — the
  /// handoff's [duration] stands in when that reading is zero — not the
  /// page's stale transport mirror.
  final void Function(Duration position, {required bool reopen, Duration duration, bool completed})? onClose;
}

bool isFloatingVideoPlaybackComplete(Duration position, Duration duration) {
  final total = duration.inMilliseconds;
  final positionMs = position.inMilliseconds;
  return positionMs > 0 && total > 0 && positionMs >= total - 5000;
}

/// The app-wide floating mini window for VOD-class playback. The live room
/// keeps its own danmaku-aware window (`floating_room_player.dart`) — the
/// flying danmaku needs the room's controllers, which a generic handoff
/// does not carry, so this window plays the picture alone.
///
/// One window at a time: a handoff while one shows supersedes it, closing
/// the old window (its `onClose` still hears the old position) before the
/// new one opens.
final class FloatingVideoWindow {
  FloatingVideoWindow._();

  static OverlayEntry? _entry;
  static bool _scheduled = false;
  static int _generation = 0;
  static Completer<bool>? _showCompleter;

  /// The showing view's own close path, so a supersede can run the same
  /// checkpoint a viewer's ✕ would. Set by the view, cleared by its dispose.
  static void Function()? _activeClose;

  /// Whether the window is on screen (or about to be inserted).
  static bool get isShowing => _entry != null || _scheduled;

  /// Inserts the window above every route once the current frame is done;
  /// the future answers whether the window is (or will be) on screen. A
  /// caller that goes on to leave its page must treat a false answer as
  /// "nothing was handed over" and keep its own playback.
  static Future<bool> show(FloatingVideoHandoff handoff) {
    if (_entry != null) {
      if (_activeClose == null) {
        _removeEntry();
      } else {
        // One at a time: the old window's close path runs first, checkpointing
        // its position, then this handoff takes the overlay on the next frame.
        final previous = _activeClose;
        _activeClose = null;
        previous?.call();
      }
    }
    if (_scheduled) {
      final replaced = _showCompleter!;
      final previous = _handoff;
      final latest = Completer<bool>();
      _handoff = handoff;
      _showCompleter = latest;
      if (!replaced.isCompleted) replaced.complete(false);
      previous?.onClose?.call(previous.resume, reopen: false, duration: Duration.zero, completed: false);
      return latest.future;
    }
    _scheduled = true;
    final completer = Completer<bool>();
    _showCompleter = completer;
    final generation = ++_generation;
    _handoff = handoff;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pending = _showCompleter;
      void abort() {
        _scheduled = false;
        if (_showCompleter == pending) _showCompleter = null;
        if (pending != null && !pending.isCompleted) pending.complete(false);
      }

      if (generation != _generation) {
        abort();
        return;
      }
      final context = rootNavigatorKey.currentContext;
      if (context == null) {
        abort();
        return;
      }
      // The root navigator owns its overlay; an ancestor lookup from the
      // navigator's own element finds nothing (the overlay is its child),
      // so the state's own handle is the way in.
      final navigator = rootNavigatorKey.currentState;
      final overlay = (navigator != null && navigator.mounted) ? navigator.overlay : null;
      if (overlay == null) {
        abort();
        return;
      }
      final entry = OverlayEntry(builder: (_) => const FloatingVideoView());
      overlay.insert(entry);
      _entry = entry;
      _scheduled = false;
      if (_showCompleter == pending) _showCompleter = null;
      if (pending != null && !pending.isCompleted) pending.complete(true);
    });
    return completer.future;
  }

  /// Removes the window. The showing view's close path runs first — the
  /// checkpoint a ✕ would write — so a page that starts a new video while a
  /// mini window plays loses nothing of the old one.
  static void dismiss() {
    final close = _activeClose;
    _activeClose = null;
    if (close != null) {
      close();
      return;
    }
    _removeEntry();
  }

  static void _removeEntry() {
    _generation++;
    _scheduled = false;
    final completer = _showCompleter;
    _showCompleter = null;
    if (completer != null && !completer.isCompleted) completer.complete(false);
    final entry = _entry;
    _entry = null;
    _handoff = null;
    if (entry != null) entry.remove();
  }

  static FloatingVideoHandoff? _handoff;
}

/// The mini window: the picture under the chrome every small window wears
/// (`PlayerPipChrome`) and a resize corner.
///
/// On a phone the window is a thing a thumb holds: the way back leads the
/// title top-left, the close is the top-right corner, play sits in the middle
/// of the picture under the thumb, and the bottom keeps the episode's line
/// and the sound. On a desktop the same corners hold — the way back leads
/// the title top-left, the close is the top-right corner, and
/// the transport runs along the bottom. The chrome rides the pointer there
/// and a tap on a touch screen; the picture is the whole window the rest of
/// the time. Controls are text-free with semantics labels so the window
/// stays usable on touch and desktop.
final class FloatingVideoView extends ConsumerStatefulWidget {
  /// Creates the overlay content.
  const FloatingVideoView({super.key});

  @override
  ConsumerState<FloatingVideoView> createState() => _FloatingVideoViewState();
}

final class _FloatingVideoViewState extends ConsumerState<FloatingVideoView> {
  PlayerHandle? _handle;
  PlayerKernel? _kernel;
  StreamSubscription<void>? _transportSub;
  StreamSubscription<void>? _geometrySub;
  bool _opening = false;
  bool _failed = false;

  /// The facts the window's own chrome reads: the transport's playing state,
  /// the picture's aspect, where the take stands and how long it runs, and
  /// whether it is muted. The streams beneath them move per tick, so the
  /// window keeps its own copy and rebuilds only when one of them turns — the
  /// video view inside repaints on its own.
  bool _playing = false;
  double _aspect = 0;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _muted = false;

  /// The handle's own level, for the slider the wider window draws.
  double _volume = 1;

  /// The length the line and the completion read: the handle's own answer
  /// while it has one, else the handing page's metadata — a composite DASH
  /// open can swallow the engine's one-shot duration event, and a zero
  /// reading must not strand the window on a bare track with no way to scrub.
  Duration get _effectiveDuration {
    if (_duration > Duration.zero) return _duration;
    return FloatingVideoWindow._handoff?.duration ?? Duration.zero;
  }

  /// Where a drag on the seek line stands, in seconds; null at rest.
  double? _scrub;

  /// The width the viewer pulled, or null to follow the size preset.
  double? _width;
  Offset? _origin;

  /// The rim a drag is pulling, where the window stood when the drag began,
  /// and how far the pointer has travelled since — the rim math is all
  /// relative to the start, so a rebuild mid-drag cannot drift the edge (the
  /// live room's floating window's own rule).
  _FloatingResizeEdge? _resizeEdge;
  Offset? _resizeStartOrigin;
  double? _resizeStartWidth;
  Offset _resizeDelta = Offset.zero;

  /// Whether the pointer is over the window.
  bool _hovered = false;

  /// Whether a tap brought the chrome up and its afterglow has not run out.
  bool _tapShown = false;
  Timer? _tapTimer;

  /// Whether a keyboard or remote is operating the chrome.
  bool _controlsFocused = false;
  late final void Function() _closeCallback;

  @override
  void initState() {
    super.initState();
    _kernel = ref.read(floatingVideoKernelProvider);
    _closeCallback = () {
      if (mounted) _close(reopen: false);
    };
    FloatingVideoWindow._activeClose = _closeCallback;
    unawaited(_open());
  }

  @override
  void dispose() {
    _tapTimer?.cancel();
    if (identical(FloatingVideoWindow._activeClose, _closeCallback)) {
      FloatingVideoWindow._activeClose = null;
    }
    unawaited(_transportSub?.cancel() ?? Future<void>.value());
    unawaited(_geometrySub?.cancel() ?? Future<void>.value());
    final kernel = _kernel;
    final handle = _handle;
    _handle = null;
    if (kernel != null && handle != null) {
      unawaited(silencePlayer(handle));
      unawaited(kernel.release(handle.id));
    }
    super.dispose();
  }

  Future<void> _open() async {
    final handoff = FloatingVideoWindow._handoff;
    final kernel = _kernel;
    if (_opening || _handle != null) return;
    if (!mounted) return;
    setState(() => _opening = true);
    if (handoff == null || kernel == null) {
      setState(() {
        _opening = false;
        _failed = true;
      });
      return;
    }
    unawaited(_transportSub?.cancel() ?? Future<void>.value());
    unawaited(_geometrySub?.cancel() ?? Future<void>.value());
    _transportSub = null;
    _geometrySub = null;
    try {
      // Every retry runs the handoff again: it creates a fresh handle on the
      // floating kernel rather than merely closing the failed overlay.
      final handle = await handoff.open(kernel);
      var published = false;
      try {
        if (!mounted) return;
        final rate = handoff.rate;
        if (rate != null && rate != 1) await handle.setRate(rate);
        if (!mounted) return;
        final muted = handoff.muted;
        if (muted != null) await handle.setMute(muted: muted);
        if (!mounted) return;
        final volume = handoff.volume;
        if (volume != null) await handle.setVolume(volume);
        if (!mounted) return;
        final resume = handoff.resume;
        if (resume > Duration.zero) await handle.seek(resume);
        if (!mounted) return;
        await handle.play();
        if (!mounted) return;
        _playing = handle.isPlaying;
        _position = handle.position;
        _duration = handle.duration;
        _muted = handle.muted;
        _volume = handle.volume;
        _transportSub = handle.playbackStream.listen(
          (_) {
            if (!mounted) return;
            // The stream ticks per frame; the window redraws when a fact the
            // chrome reads has turned — the transport, the mute, the level,
            // the length, or the second the line is drawn at.
            final playing = handle.isPlaying;
            final position = handle.position;
            final turned =
                playing != _playing ||
                handle.muted != _muted ||
                (handle.volume - _volume).abs() >= 0.005 ||
                handle.duration != _duration ||
                position.inSeconds != _position.inSeconds;
            _playing = playing;
            _position = position;
            _duration = handle.duration;
            _muted = handle.muted;
            _volume = handle.volume;
            if (turned) setState(() {});
          },
          onError: (Object _) {
            // A dead transport stream would strand the floating chrome on its
            // last shape — the bar and the clock stop moving with no word of
            // why (the huya player's transport net is the same shape; the
            // engine's errors that matter arrive as adapter events).
          },
        );
        _geometrySub = handle.geometryController.state.listen(
          (_) {
            final detected = handle.combinedSnapshot.geometry.aspectRatio;
            if (!mounted || _handle == null || !identical(_handle, handle)) return;
            if (detected <= 0 || !detected.isFinite || (detected - _aspect).abs() < 0.01) return;
            setState(() => _aspect = detected);
          },
          onError: (Object _) {
            // A geometry stream that dies would freeze the floating window's
            // aspect ratio at the last size it saw (the huya player's
            // geometry net is the same shape).
          },
        );
        setState(() {
          _handle = handle;
          _failed = false;
          _opening = false;
        });
        published = true;
      } finally {
        if (!published) {
          unawaited(silencePlayer(handle));
          unawaited(kernel.release(handle.id));
        }
      }
    } on Object {
      if (mounted) {
        setState(() {
          _opening = false;
          _failed = true;
        });
      }
    }
  }

  /// Whether the chrome is showing: the pointer is over the window, a tap
  /// brought it up moments ago, a keyboard is operating it, the take is not
  /// playing — there is no way back to a paused picture otherwise — or the
  /// viewer asked for the controls to stay.
  bool get _chromeVisible =>
      _hovered ||
      _tapShown ||
      _controlsFocused ||
      !_playing ||
      ref.read(playbackSettingsProvider).controlsAutoHideSeconds <= 0;

  /// A tap on the picture. A finger has no hover to show the chrome with, so
  /// the tap is its toggle: up, then down on the next one.
  void _onPictureTap(TapUpDetails details) {
    if (details.kind == PointerDeviceKind.touch && _tapShown) {
      _tapTimer?.cancel();
      setState(() => _tapShown = false);
      return;
    }
    _pokeChrome();
  }

  /// Brings the chrome up and arms the idle that puts it away again — the
  /// same delay every player's bar takes, and no timer at all where the
  /// viewer asked for the controls to stay.
  void _pokeChrome() {
    _tapTimer?.cancel();
    if (!_tapShown) setState(() => _tapShown = true);
    final seconds = ref.read(playbackSettingsProvider).controlsAutoHideSeconds;
    if (seconds <= 0) return;
    _tapTimer = Timer(Duration(seconds: seconds), () {
      if (mounted) setState(() => _tapShown = false);
    });
  }

  void _onControlsFocus(bool focused) {
    if (!mounted || _controlsFocused == focused) return;
    setState(() => _controlsFocused = focused);
    if (focused) {
      _tapTimer?.cancel();
      if (_tapShown) setState(() => _tapShown = false);
    } else {
      _pokeChrome();
    }
  }

  void _close({required bool reopen}) {
    final handle = _handle;
    final handoff = FloatingVideoWindow._handoff;
    // A window whose picture never opened has no position of its own: the
    // page's handoff position is the truth there. Falling back to zero would
    // let a close that beat the first frame checkpoint a fresh start over
    // the progress the page had.
    final position = handle?.position ?? handoff?.resume ?? Duration.zero;
    // The handle's own length answers first; the handing page's metadata
    // stands in where the engine swallowed its one-shot duration event, so
    // the completion verdict and the page's save keep their footing.
    final duration = handle != null && handle.duration > Duration.zero
        ? handle.duration
        : handoff?.duration ?? Duration.zero;
    final onClose = handoff?.onClose;
    FloatingVideoWindow._removeEntry();
    // The callback runs after the overlay is gone: a page that pushes its
    // route back does so with the window already out of the way, and one
    // that only persists progress does it before this State — and the
    // handle — is released.
    if (onClose != null) {
      onClose(
        position,
        reopen: reopen,
        duration: duration,
        completed: !(handoff?.live ?? false) && isFloatingVideoPlaybackComplete(position, duration),
      );
    }
  }

  void _returnToVideo() => _close(reopen: true);

  /// Starts a rim drag with the window as it stands. The edge follows the
  /// pointer; the parallel side follows the picture's ratio.
  void _beginResize(_FloatingResizeEdge edge, double left, double top, double width) {
    _resizeEdge = edge;
    _resizeStartOrigin = Offset(left, top);
    _resizeStartWidth = width;
    _resizeDelta = Offset.zero;
  }

  /// One update of a rim drag: the pulled edge follows the pointer, the
  /// opposite rim stays put, and the window never leaves [bounds]. Which rim
  /// anchors the drag is what keeps a left or top pull from sliding the whole
  /// window instead of resizing it.
  void _dragResize(Offset delta, {required double ratio, required Rect bounds}) {
    final edge = _resizeEdge;
    final startOrigin = _resizeStartOrigin;
    final startWidth = _resizeStartWidth;
    if (edge == null || startOrigin == null || startWidth == null) return;
    _resizeDelta += delta;
    final startHeight = startWidth / ratio;
    var origin = startOrigin;
    final double ceiling;
    final double width;
    switch (edge) {
      case _FloatingResizeEdge.right || _FloatingResizeEdge.bottom:
        ceiling = math.min(720, math.min(bounds.right - startOrigin.dx, (bounds.bottom - startOrigin.dy) * ratio));
        final pulled = edge == _FloatingResizeEdge.bottom ? _resizeDelta.dy * ratio : _resizeDelta.dx;
        width = (startWidth + pulled).clamp(200.0, math.max(200.0, ceiling)).toDouble();
      case _FloatingResizeEdge.left:
        final rightEdge = startOrigin.dx + startWidth;
        ceiling = math.min(720, math.min(rightEdge - bounds.left, (bounds.bottom - startOrigin.dy) * ratio));
        width = (startWidth - _resizeDelta.dx).clamp(200.0, math.max(200.0, ceiling)).toDouble();
        origin = Offset(rightEdge - width, startOrigin.dy);
      case _FloatingResizeEdge.top:
        final bottomEdge = startOrigin.dy + startHeight;
        ceiling = math.min(720, math.min(bounds.right - startOrigin.dx, (bottomEdge - bounds.top) * ratio));
        width = (startWidth - _resizeDelta.dy * ratio).clamp(200.0, math.max(200.0, ceiling)).toDouble();
        origin = Offset(startOrigin.dx, bottomEdge - width / ratio);
    }
    setState(() {
      _width = width;
      _origin = origin;
    });
  }

  /// Ends a rim drag and remembers the pulled size for the next entry, the
  /// way the corner puller does.
  void _endResize({required bool portrait, required double base}) {
    final pulled = _width;
    final active = _resizeEdge != null;
    _resizeEdge = null;
    _resizeStartOrigin = null;
    _resizeStartWidth = null;
    _resizeDelta = Offset.zero;
    if (!active || pulled == null) return;
    unawaited(ref.read(floatingWindowSettingsProvider.notifier).setScale(portrait: portrait, value: pulled / base));
  }

  /// Copies the frame the window shows — the pages' own verb, under the
  /// window's own file prefix, so a capture from here and one from a page
  /// never share a name.
  Future<void> _screenshot() async {
    final handle = _handle;
    if (handle == null) return;
    final file = await capturePlayerFrame(handle, ref.read(appPathsProvider).screenshots, prefix: 'pure_live_mini');
    if (!mounted) return;
    final t = context.t;
    showDsToast(
      context: context,
      title: file == null ? t.player.screenshotFailed : t.player.screenshotSaved(name: file.uri.pathSegments.last),
      status: file == null ? DsStatus.danger : DsStatus.success,
    );
  }

  // The window rides the same tray registry a page's own session does: with
  // the handing page gone, this was the one surface the tray could not
  // reach — the viewer closed the window to the tray and the sound went on
  // with nowhere to stop it.
  TrayPlaybackSnapshot? _traySnapshot() {
    final handle = _handle;
    final handoff = FloatingVideoWindow._handoff;
    if (handle == null || handoff == null) return null;
    return TrayPlaybackSnapshot(
      title: handoff.title,
      playing: _playing,
      muted: _muted,
      actions: const {
        TrayPlaybackAction.show,
        TrayPlaybackAction.togglePlay,
        TrayPlaybackAction.mute,
        TrayPlaybackAction.screenshot,
        TrayPlaybackAction.close,
      },
      disabled: {if (!handle.canCaptureScreenshot) TrayPlaybackAction.screenshot},
    );
  }

  Future<void> _executeTray(TrayPlaybackAction action) async {
    final handle = _handle;
    switch (action) {
      case TrayPlaybackAction.show:
        await ref.read(appWindowContextProvider).host.show();
      case TrayPlaybackAction.togglePlay:
        if (handle != null) {
          await (_playing ? handle.pause() : handle.play());
        }
      case TrayPlaybackAction.mute:
        if (handle != null) await handle.setMute(muted: !_muted);
      case TrayPlaybackAction.screenshot:
        await _screenshot();
      case TrayPlaybackAction.close:
        _close(reopen: false);
      case TrayPlaybackAction.rewind:
      case TrayPlaybackAction.forward:
      case TrayPlaybackAction.previous:
      case TrayPlaybackAction.next:
      case TrayPlaybackAction.previousPart:
      case TrayPlaybackAction.nextPart:
      case TrayPlaybackAction.previousEpisode:
      case TrayPlaybackAction.nextEpisode:
      case TrayPlaybackAction.openQueue:
      case TrayPlaybackAction.openGuide:
      case TrayPlaybackAction.openChat:
      case TrayPlaybackAction.startRecording:
      case TrayPlaybackAction.stopRecording:
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final handoff = FloatingVideoWindow._handoff;
    if (handoff == null) return const SizedBox.shrink();
    final handle = _handle;
    final floating = ref.watch(floatingWindowSettingsProvider);
    final playback = ref.watch(playbackSettingsProvider);
    final detected = handle == null ? 0.0 : _aspect;
    final layout = PlaybackLayout.fromFacts(
      facts: AdaptiveLayoutScope.of(context),
      device: ref.watch(adaptiveDeviceProvider),
      mediaAspectRatio: detected,
    );
    final screen = layout.windowSize;
    final ratio = detected > 0 && detected.isFinite ? detected.clamp(0.5, 2.4) : 16 / 9;
    final portrait = layout.isPortraitMedia;
    final base = kFloatingWindowBaseWidth * floatingWindowSizeFactor(floating.size);
    final scale = portrait ? floating.portraitScale : floating.landscapeScale;
    final maxWidth = math.min(screen.width - 16, math.max(220, (screen.height - 16) * ratio)).toDouble();
    final width = (_width ?? base * scale).clamp(200, math.max(200, maxWidth)).toDouble();
    final height = width / ratio;
    // The overlay spans the whole screen, system bars included. The home
    // corner and the drag range stay inside the safe area — the live room's
    // floating window's own rule: on a phone the default bottom-right landing
    // would put the drag band under the notch's side and the resize corner
    // under the gesture bar, where neither can be reached. (Both bounds keep
    // min ≤ max so the clamp never throws on a window the inset leaves no
    // room for.)
    final insets = MediaQuery.paddingOf(context);
    final maxX = math.max(insets.left, screen.width - width - 8 - insets.right);
    final maxY = math.max(insets.top, screen.height - height - 8 - insets.bottom);
    final origin = _origin ?? Offset(maxX, maxY);
    final left = math.max(insets.left, math.min(origin.dx, maxX));
    final top = math.max(insets.top, math.min(origin.dy, maxY));
    final playing = handle != null && _playing;
    final muted = _muted;
    final theme = DsTheme.of(context);
    // Play and pause: the bar's first control on a desktop's window, the
    // middle of the picture on a phone's.
    Widget transport({double? size, double? glyph}) => PlayerBarButton(
      iconAsset: playing ? 'assets/icons/pause.svg' : 'assets/icons/play.svg',
      label: playing ? t.player.pause : t.player.play,
      size: size,
      iconSize: glyph,
      // A press is attention: the idle that would put the chrome away in
      // the middle of using it restarts here, like the corner buttons do.
      onPressed: handle == null
          ? null
          : () {
              _pokeChrome();
              unawaited(playing ? handle.pause() : handle.play());
            },
    );
    final resizeLimit = math.max(200, math.min(720, maxWidth)).toDouble();

    return TrayPlaybackBinding(
      sessionId: 'floating-video',
      module: handoff.module,
      snapshot: (_) => _traySnapshot(),
      execute: _executeTray,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            left: left,
            top: top,
            width: width,
            height: height,
            child: MouseRegion(
              // The pointer's presence is the chrome's on a desktop: in, and it
              // comes; out, and it goes.
              onEnter: (_) {
                if (!_hovered) setState(() => _hovered = true);
              },
              onExit: (_) {
                if (mounted && _hovered) setState(() => _hovered = false);
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(theme.radii.card),
                child: ColoredBox(
                  color: OnVideoColors.ground,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final control = PlayerBarTier.controlFootprint(context);
                      final windowWidth = constraints.maxWidth;
                      // The name's room: what the two corner controls and the
                      // window's insets leave of the window.
                      final nameMax = (windowWidth - 2 * control - 56).clamp(0, double.infinity).toDouble();
                      // The line reads where the drag stands, the picture
                      // where it is.
                      final scrub = _scrub;
                      // A rim handle: dragging it resizes the window along
                      // that edge, the opposite rim staying put. The pointer's
                      // cursor names the pull; a finger gets the same strip.
                      Widget rim(_FloatingResizeEdge edge, MouseCursor cursor) {
                        final bounds = Rect.fromLTRB(
                          insets.left,
                          insets.top,
                          screen.width - 8 - insets.right,
                          screen.height - 8 - insets.bottom,
                        );
                        return MouseRegion(
                          cursor: cursor,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onPanStart: (_) => _beginResize(edge, left, top, width),
                            onPanUpdate: (details) => _dragResize(details.delta, ratio: ratio, bounds: bounds),
                            onPanEnd: (_) => _endResize(portrait: portrait, base: base),
                            onPanCancel: () => _endResize(portrait: portrait, base: base),
                          ),
                        );
                      }

                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          if (handle != null)
                            MediaPlayerView(handle: handle, fit: playback.fit.boxFit)
                          else
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.all(DsSpace.s8),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: DsSpace.s8,
                                  children: [
                                    if (_opening) const DsSpinner(style: DsSpinnerStyle(size: 18)),
                                    Text(
                                      _failed ? t.common.refreshFailed : handoff.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: theme.typography.caption.copyWith(color: OnVideoColors.inkMuted),
                                    ),
                                    if (_failed && !_opening)
                                      DsButton(
                                        variant: DsButtonVariant.secondary,
                                        size: DsSize.sm,
                                        onPressed: () => unawaited(_open()),
                                        child: Text(t.common.retry),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          // The picture's tap: where there is no pointer to
                          // hover with, it is what shows the chrome (and what
                          // puts it away).
                          Positioned.fill(
                            child: GestureDetector(behavior: HitTestBehavior.translucent, onTapUp: _onPictureTap),
                          ),
                          Positioned.fill(
                            child: Focus(
                              canRequestFocus: false,
                              includeSemantics: false,
                              onFocusChange: _onControlsFocus,
                              child: PlayerPipChrome(
                                visible: _chromeVisible,
                                width: windowWidth,
                                control: control,
                                // The app's floating window wears the room's
                                // solid chrome as well: flat bars, and the way
                                // back to the page an explicit arrow.
                                solid: true,
                                onRestore: _returnToVideo,
                                // In the app's own window the way back is to the
                                // page, not out of a picture-in-picture.
                                restoreLabel: t.common.backToVideo,
                                onClose: () => _close(reopen: false),
                                onWake: _pokeChrome,
                                identity: PlayerSmallWindowIdentity(
                                  cover: handoff.cover,
                                  name: handoff.title,
                                  maxWidth: nameMax,
                                ),
                                leading: handle == null ? null : transport(),
                                // The thumb's play, the live room's own: a
                                // scrim disc rather than a glass pill.
                                playPause: handle == null
                                    ? null
                                    : Container(
                                        padding: const EdgeInsets.all(DsSpace.s8),
                                        decoration: BoxDecoration(
                                          color: OnVideoColors.dimLight,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: OnVideoColors.edge),
                                        ),
                                        child: transport(size: theme.sizes.lg, glyph: DsSpace.s24),
                                      ),
                                // The frame's copy floats at the picture's
                                // right-middle edge, between the two bars.
                                sideVerb: handle != null && handle.canCaptureScreenshot
                                    ? PlayerBarButton(
                                        icon: DsIcons.camera,
                                        label: t.player.screenshot,
                                        size: 34,
                                        iconSize: 18,
                                        onPressed: () {
                                          _pokeChrome();
                                          unawaited(_screenshot());
                                        },
                                      )
                                    : null,
                                verbs: [
                                  PlayerPipVerb(
                                    child: PlayerBarButton(
                                      icon: muted ? DsIcons.volumeX : DsIcons.volume2,
                                      label: muted ? t.player.unmute : t.player.mute,
                                      onPressed: handle == null
                                          ? null
                                          : () {
                                              _pokeChrome();
                                              unawaited(handle.setMute(muted: !muted));
                                            },
                                    ),
                                  ),
                                  // The level where the window is wide enough
                                  // to trim it; the mute alone names the sound
                                  // where it is not (the live room's window's
                                  // own rule).
                                  if (handle != null && windowWidth >= 480)
                                    PlayerPipVerb(
                                      extent: 88,
                                      child: SizedBox(
                                        width: 88,
                                        child: DsSlider(
                                          value: muted ? 0 : _volume.clamp(0.0, 1.0),
                                          style: const DsSliderStyle(
                                            height: 24,
                                            trackHeight: 4,
                                            trackColor: OnVideoColors.track,
                                            fillColor: OnVideoColors.foreground,
                                            thumbColor: OnVideoColors.foreground,
                                            thumbSize: 12,
                                          ),
                                          onChanged: (value) {
                                            _pokeChrome();
                                            unawaited(handle.setVolume(value));
                                          },
                                          semanticFormatter: (value) => '${(value * 100).round()}%',
                                          semanticLabel: t.player.volume,
                                        ),
                                      ),
                                    ),
                                ],
                                // The take's line along the bottom edge: how far
                                // it has run, the drag seeking. A picture with no
                                // length to read — still opening — draws none.
                                progress: handle == null || handoff.live || _effectiveDuration <= Duration.zero
                                    ? null
                                    : PlayerSeekLayer.replay(
                                        position: scrub == null
                                            ? _position
                                            : Duration(milliseconds: (scrub * 1000).round()),
                                        duration: _effectiveDuration,
                                        buffered: handle.buffer.ranges,
                                        // A drag is attention too: the line and
                                        // the clock stay under the thumb, and the
                                        // idle starts counting from the release.
                                        onScrub: (seconds) {
                                          _pokeChrome();
                                          setState(() => _scrub = seconds);
                                        },
                                        onSeek: (seconds) {
                                          setState(() => _scrub = null);
                                          unawaited(handle.seek(Duration(milliseconds: (seconds * 1000).round())));
                                        },
                                      ),
                              ),
                            ),
                          ),
                          // The band that moves the window: the top 44 px, laid
                          // over the chrome so the black bar itself is the grab
                          // — the title included, since its text would otherwise
                          // swallow the press. Translucent: a drag outruns a
                          // press, while a plain click still lands on the bar.
                          PositionedDirectional(
                            start: 0,
                            end: 0,
                            top: 0,
                            height: 44,
                            child: GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onPanUpdate: (details) {
                                final base = _origin ?? Offset(left, top);
                                setState(() => _origin = base + details.delta);
                              },
                            ),
                          ),
                          PositionedDirectional(
                            end: 0,
                            bottom: 0,
                            child: Focus(
                              canRequestFocus: false,
                              includeSemantics: false,
                              onFocusChange: _onControlsFocus,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onPanUpdate: (details) {
                                  setState(() {
                                    final current = _width ?? width;
                                    _width = (current + details.delta.dx).clamp(200, resizeLimit).toDouble();
                                  });
                                },
                                onPanEnd: (_) {
                                  final pulled = _width;
                                  if (pulled != null) {
                                    unawaited(
                                      ref
                                          .read(floatingWindowSettingsProvider.notifier)
                                          .setScale(portrait: portrait, value: pulled / base),
                                    );
                                  }
                                },
                                child: PlayerBarButton(
                                  icon: DsIcons.expand,
                                  label: t.common.resizeWindow,
                                  size: 44,
                                  iconSize: 12,
                                  onPressed: () {
                                    final smallest = math.min(240, resizeLimit).toDouble();
                                    final next = width + 48 >= resizeLimit ? smallest : width + 48;
                                    if (next == width) return;
                                    setState(() => _width = next);
                                    unawaited(
                                      ref
                                          .read(floatingWindowSettingsProvider.notifier)
                                          .setScale(portrait: portrait, value: next / base),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                          // The window's rim: every edge pulls the size along the
                          // picture's ratio, so a viewer reaches the nearest
                          // edge to the pointer instead of hunting the one
                          // corner. They sit above the chrome, whose controls
                          // stay clear of the rim.
                          PositionedDirectional(
                            top: 0,
                            start: 0,
                            end: 0,
                            height: _kFloatingRim,
                            child: rim(_FloatingResizeEdge.top, SystemMouseCursors.resizeUpDown),
                          ),
                          PositionedDirectional(
                            bottom: 0,
                            start: 0,
                            end: 0,
                            height: _kFloatingRim,
                            child: rim(_FloatingResizeEdge.bottom, SystemMouseCursors.resizeUpDown),
                          ),
                          PositionedDirectional(
                            top: 0,
                            bottom: 0,
                            start: 0,
                            width: _kFloatingRim,
                            child: rim(_FloatingResizeEdge.left, SystemMouseCursors.resizeLeftRight),
                          ),
                          PositionedDirectional(
                            top: 0,
                            bottom: 0,
                            end: 0,
                            width: _kFloatingRim,
                            child: rim(_FloatingResizeEdge.right, SystemMouseCursors.resizeLeftRight),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The rim of the floating window a drag is pulling: each edge sets the
/// window's size along the picture's own ratio, the opposite rim staying put
/// (the live room's floating window's own rim).
enum _FloatingResizeEdge { top, bottom, left, right }

/// How thick the window's draggable rim is, in logical pixels.
const double _kFloatingRim = 6;
