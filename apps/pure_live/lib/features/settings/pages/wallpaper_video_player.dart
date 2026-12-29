import 'dart:async';
import 'dart:ui' as ui;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core/media_core.dart';
import 'package:media_core_media_kit/media_core_media_kit.dart';
import 'package:pure_live/app/routing/navigation/route_observer.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/shared.dart';

/// The clip's own stage: the app's media_core player with its transport over
/// the picture's bottom edge — the clip's line with skip ±10s at its ends,
/// then play/pause, mute and the host page's own verbs at the line's end. A
/// new address means a new decoder; the transport's own state (paused,
/// muted) belongs to this widget alone.
final class WallpaperVideoPlayer extends ConsumerStatefulWidget {
  const WallpaperVideoPlayer({
    required this.uri,
    this.overlay,
    this.fit = BoxFit.contain,
    this.blurSigma = 0,
    this.loop = true,
    this.disableSubtitles = false,
    this.tapTogglesBar = false,
    this.locked = false,
    this.barKey,
    this.onDoubleTap,
    this.onSecondaryTap,
    this.onHandle,
    this.onBarVisibleChanged,
    this.barActions = const [],
    this.barMiddle = const [],
    this.barTopActions = const [],
    this.barLeading,
    this.barStepBack,
    this.barStepForward,
    this.barSound,
    this.showSkip10 = true,
    this.barHideAfter,
    this.solidChrome = false,
    super.key,
  });

  /// The clip to play; a local `file:` URI or an http(s) URL.
  final Uri uri;

  /// Whether the clip starts over at its end. A wallpaper loops for as long
  /// as the app runs; a preview of one recording stops on its last frame.
  final bool loop;

  /// Disables mpv automatic sidecar subtitle loading (`sub-auto=no`, `sid=no`)
  /// so recorded `.srt`/`.ass` danmaku files are never burned/stacked over the
  /// picture while the app's own scrolling danmaku layer renders them.
  final bool disableSubtitles;

  /// When true, tapping the picture toggles the control chrome (matching the
  /// live room) instead of toggling play/pause; double-tap still fires
  /// [onDoubleTap] cleanly without a pause flash.
  final bool tapTogglesBar;

  /// When true, picture controls and bars stay hidden and picture gestures
  /// stand down until unlocked (matching the live room's controls lock).
  final bool locked;

  /// Key attached to the bottom control bar so host overlay popovers
  /// (`PlayerPanelHost`) can anchor cleanly above it.
  final GlobalKey? barKey;

  /// Invoked on double-tap of the video picture (e.g. fullscreen toggle).
  final VoidCallback? onDoubleTap;

  /// Invoked on right-click of the video picture (e.g. window fullscreen).
  final VoidCallback? onSecondaryTap;

  /// Told the handle the clip opened on, so a host can put another timeline
  /// (the danmaku layer) on the picture's own clock. A retry reports the
  /// handle it builds next.
  final ValueChanged<PlayerHandle>? onHandle;

  /// Told whether the transport row is actually on screen — the bar settles
  /// away while a clip plays, and a host that parks its own verbs over the
  /// picture (the preview's top-right actions, the edge arrows) hides them
  /// with the bar rather than floating over a picture that asked to be alone.
  final ValueChanged<bool>? onBarVisibleChanged;

  /// The host page's own verbs at the control line's end — the picture's
  /// bottom-right corner, where the window verbs stand: the hand already at
  /// the bar.
  final List<Widget> barActions;

  /// Controls placed between the sound cluster and the window buttons on the
  /// bottom bar (danmaku switch/settings, playback rate — mirroring the live
  /// room's bottom bar).
  final List<Widget> barMiddle;

  /// The host page's verbs for the bar's top row — the picture and window
  /// verbs (the stream's speed, its danmaku, the way the picture fills the
  /// screen). Two rows, the way the live room reads: what changes the viewing
  /// above, what moves the playing below, and neither crammed into one row
  /// the width has to apologise for.
  final List<Widget> barTopActions;

  /// The one verb leading the top row (the immersive layout's way back).
  /// Null draws nothing there.
  final Widget? barLeading;

  /// The step to the take before this one, leading the control line before
  /// play — where a host whose pictures run in a series walks them back, the
  /// way a serial's episodes step either side of play. Null draws nothing.
  final Widget? barStepBack;

  /// The step to the take after this one, right after play. Null draws
  /// nothing.
  final Widget? barStepForward;

  /// The sound's level, beside the mute — a host's volume slider. Null draws
  /// nothing; the mute alone then names the sound.
  final Widget? barSound;

  /// Whether the transport carries the skip ±10s pair. A small screen's line
  /// has no room for them — the seek layer's drag and the progress bar scrub
  /// the same moments — so a host on a phone leaves them out; the default
  /// keeps them for the desktop's wide line.
  final bool showSkip10;

  /// Painted over the picture, under the transport: the preview's mask and
  /// frost, so the controls stay as legible as they are without it.
  final Widget? overlay;

  /// How the frame fills the stage — the display mode the preview panel
  /// chose, so the clip sits the way the wallpaper will.
  final BoxFit fit;

  /// Gaussian sigma of the frost over the decoded frame; 0 keeps it sharp.
  /// The app's own wallpaper source frosts the same way, so the preview
  /// shows the sigma the applied background will wear.
  final double blurSigma;

  /// How long the transport bar waits before settling away while the clip
  /// plays; null keeps it up.
  ///
  /// A settings preview the viewer is adjusting wants its controls on screen,
  /// so it passes nothing. A full-page player hands the app's own 画面与浮窗
  /// delay: a bar that never leaves covers the picture the viewer came to look
  /// at, and every other surface in the app already hides on this clock.
  final Duration? barHideAfter;

  /// Whether the chrome wears the docks' solid slab — the face every
  /// station's bar and top strip wear, a hairline against the picture —
  /// instead of the shade melting out of it. A preview that plays as a
  /// page's picture (the media preview) stands with the stations; a
  /// wallpaper's preview keeps the shade, which must not read as chrome
  /// over the wallpaper it previews.
  final bool solidChrome;

  @override
  ConsumerState<WallpaperVideoPlayer> createState() => _WallpaperVideoPlayerState();
}

final class _WallpaperVideoPlayerState extends ConsumerState<WallpaperVideoPlayer> with RouteAware {
  PlayerKernel? _kernel;
  PlayerHandle? _handle;
  StreamSubscription<Object>? _states;
  bool _disposed = false;
  bool _playing = false;
  bool _buffering = false;
  bool _muted = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  /// A seek the viewer is dragging: the bar follows the finger, not the
  /// decoder, until the touch lets go.
  double? _dragValue;

  /// Whether the transport bar is up. A pointer over the picture or the bar
  /// holds it; a playing clip lets it settle away on the host's own clock, and
  /// a paused one keeps it — the rule every other player in the app follows.
  bool _barVisible = true;

  /// The bar's idle clock, the shared shape every playback surface keeps
  /// (`ChromeAutoHide`): the host's own `barHideAfter` is the delay, a
  /// paused clip holds the bar, and a zero (or absent) delay is 常显.
  late final ChromeAutoHide _autoHide = ChromeAutoHide(
    holds: () {
      final after = widget.barHideAfter;
      return !_playing || after == null || after <= Duration.zero;
    },
    delay: () => widget.barHideAfter ?? Duration.zero,
    onHide: () {
      setState(() => _barVisible = false);
      _notifyChrome();
    },
  );

  /// The last value reported through the host's bar-visibility callback, so
  /// the host hears
  /// of changes rather than of every state tick.
  bool _chromeReported = true;

  /// The route observer and the covered flag: a page pushed over this one
  /// (the downloads manager) gets the clip to itself — the same "never heard
  /// over the pane on top" rule the release path enforces, applied while the
  /// coverage lasts rather than only at dispose. Coming back restores the
  /// sound and the playing state the viewer left.
  RouteObserver<ModalRoute<void>>? _routeObserver;
  bool _covered = false;
  bool _coveredWasPlaying = false;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route == null) return;
    // The field is not promoted by flow analysis, so name the type.
    // ignore: omit_local_variable_types
    final RouteObserver<ModalRoute<void>> observer = _routeObserver ?? ref.read(routeObserverProvider);
    _routeObserver = observer;
    observer
      ..unsubscribe(this)
      ..subscribe(this, route);
  }

  @override
  void didPushNext() {
    if (_covered) return;
    _covered = true;
    _coveredWasPlaying = _playing;
    final handle = _handle;
    if (handle == null) return;
    // Mute first (it lands at once), then pause — the release path's order.
    unawaited(handle.setMute(muted: true).catchError((Object _) {}));
    unawaited(handle.pause().catchError((Object _) {}));
  }

  @override
  void didPopNext() {
    if (!_covered) return;
    _covered = false;
    final handle = _handle;
    if (handle == null) return;
    unawaited(handle.setMute(muted: _muted).catchError((Object _) {}));
    if (_coveredWasPlaying) unawaited(handle.play().catchError((Object _) {}));
  }

  @override
  void didUpdateWidget(WallpaperVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    // `uri` is a create-time input — a new address means a new decoder (the
    // class contract above) — and a host that swaps it passes a new key, so
    // this State is rebuilt fresh and never sees the change. Reaching here
    // with a different URI is an in-place swap, which would otherwise keep
    // playing the old clip under the new address forever.
    assert(
      widget.uri == oldWidget.uri,
      'WallpaperVideoPlayer.uri changed without re-keying the widget; a new address means a new decoder.',
    );
    // `loop` reacts live on the open handle.
    if (widget.loop != oldWidget.loop) {
      final handle = _handle;
      if (handle != null) unawaited(handle.setLoop(loop: widget.loop).catchError((Object _) {}));
    }
  }

  /// Puts the bar back up and restarts its countdown.
  void _wakeBar() {
    // The tracker still walks the clip's lost regions: its exit lands here
    // after dispose, and a dead state reads no widget.
    if (!mounted) return;
    if (widget.barHideAfter == null) return;
    if (!_barVisible) setState(() => _barVisible = true);
    _notifyChrome();
    _autoHide.schedule();
  }

  /// Whether the chrome is actually on screen: the bar itself, or any state
  /// that keeps it (a paused clip never hides its bar). The host parks its own
  /// verbs over the picture and follows this, so the two layers of chrome
  /// appear and settle together.
  bool get _chromeUp => _barVisible || !_playing;

  void _notifyChrome() {
    final up = _chromeUp;
    if (up == _chromeReported) return;
    _chromeReported = up;
    widget.onBarVisibleChanged?.call(up);
  }

  @override
  void dispose() {
    _disposed = true;
    _routeObserver?.unsubscribe(this);
    _autoHide.dispose();
    unawaited(_states?.cancel() ?? Future<void>.value());
    final kernel = _kernel;
    final handle = _handle;
    _kernel = null;
    _handle = null;
    if (kernel != null && handle != null) {
      unawaited(_release(kernel, handle));
    }
    // With no handle yet, _start's own completion releases the kernel.
    super.dispose();
  }

  Future<void> _release(PlayerKernel kernel, PlayerHandle handle) async {
    // The release below is queued behind whatever the preview is still doing;
    // mute first — it lands at once — then pause, so the wallpaper cannot be
    // heard over the pane the viewer returned to while that queue drains.
    // Both are fire-and-forget; a handle already being released is silent by
    // definition, so a refusal needs no answer.
    await silencePlayer(handle);
    try {
      await kernel.release(handle.id);
    } on Object {
      // Already gone; the dispose below still tears the kernel down.
    }
    try {
      await kernel.dispose();
    } on Object {
      // A shutdown that is already running wins; nothing is left to do.
    }
  }

  Future<void> _start() async {
    // One open at a time: the failure view — and its retry button — stay up
    // until the first state event arrives, so a double-tap would run two
    // opens and the first handle would leak past dispose. _kernel is set
    // before the await and cleared only by the failure path below, so retry
    // stays possible exactly when the last open failed.
    if (_kernel != null) return;
    // The same kernel shape the app's own players build (player_providers'
    // factory): the same options and the same media_kit backend, so a preview
    // decodes a take exactly the way a live room decodes a stream — a bare
    // kernel here used to open the file with the audio alone and paint
    // nothing (the black screen with sound).
    final kernel = PlayerKernel()..registerBackend(const MediaKitAdapterFactory().registration());
    _kernel = kernel;
    try {
      // A decoder that never opens its file (a dead network share, a codec
      // the box lacks) must not pin the stage on the phase spinner forever —
      // the timeout lands on the failure path below, where retry stays
      // possible (background_thumbnails' open keeps the same bound).
      final handle = await kernel
          .create(
            config: PlayerConfig(
              name: 'wallpaper-preview',
              autoPlay: true,
              loop: widget.loop,
              muted: _muted,
              enableRecovery: false,
            ),
            source: PlayerSource.of(
              id: SourceId('wallpaper-preview:${widget.uri.toString().hashCode}'),
              uri: widget.uri,
              type: widget.uri.scheme == 'file' ? SourceType.file : SourceType.remote,
              protocol: SourceProtocol.fromScheme(widget.uri.scheme),
              format: SourceFormat.fromUri(widget.uri),
              title: 'wallpaper-preview',
            ),
          )
          .timeout(const Duration(seconds: 20));
      if (_disposed) {
        await _release(kernel, handle);
        return;
      }
      if (_covered) {
        // The cover landed during the open window: land silent-paused, the
        // same order as didPushNext (the mute lands at once, then the
        // pause), so the clip never speaks under the covering page.
        // didPopNext restores `_muted` on the way back.
        unawaited(handle.setMute(muted: true).catchError((Object _) {}));
        unawaited(handle.pause().catchError((Object _) {}));
      }
      if (widget.disableSubtitles) {
        // Prevent mpv from auto-loading adjacent .srt/.ass danmaku sidecars as
        // static stacked subtitles on top of the video frame.
        unawaited(handle.applyEngineOptions(const [EngineOption('sub-auto', 'no'), EngineOption('sid', 'no')]));
      }
      _handle = handle;
      widget.onHandle?.call(handle);
      _states = handle.stateChanges.listen(
        (state) {
          if (!mounted) return;
          final wasPlaying = _playing;
          setState(() {
            _playing = state.isPlaying;
            _buffering = state.buffering;
            if (_dragValue == null) {
              _position = state.position;
              _duration = state.duration;
            } else {
              _duration = state.duration;
            }
          });
          // A clip that starts playing earns its hiding; one that stopped keeps
          // the bar, so the play button is where the viewer left it.
          if (_playing && !wasPlaying) _autoHide.schedule();
          if (!_playing) _autoHide.cancel();
          _notifyChrome();
        },
        onError: (Object _) {
          // A dead state stream must not become an unhandled zone error; the
          // chrome keeps its last shape — the same silent answer dispose gives.
        },
      );
    } on Object {
      // The kernel never got a handle, so dispose's own teardown skips it —
      // _start owns the failed kernel either way, or a retry would pile
      // half-built decoders up one per press.
      try {
        await kernel.dispose();
      } on Object {
        // A shutdown that is already running wins; nothing is left to do.
      }
      if (mounted) setState(() => _kernel = null);
    }
  }

  Future<void> _toggle() async {
    // A press always puts the bar back up: on a touch screen there is no hover
    // to do it, and the viewer just asked the picture to change state.
    _wakeBar();
    final handle = _handle;
    if (handle == null) return;
    // A press racing the page's own teardown lands on a released handle; the
    // commands swallow that here, the way the loop swap above does.
    await (_playing ? handle.pause() : handle.play()).catchError((Object _) {});
  }

  Future<void> _seekTo(double fraction) async {
    final handle = _handle;
    final duration = _duration;
    if (handle == null || duration <= Duration.zero) return;
    await handle.seek(duration * fraction.clamp(0.0, 1.0)).catchError((Object _) {});
  }

  /// Jumps [offset] from where the clip stands, held inside its length: the
  /// bar's own ±10s, which a viewer reaches for on a take they want a moment
  /// of. Public because the host page's gestures may want the same step.
  Future<void> seekBy(Duration offset) async {
    final handle = _handle;
    final duration = _duration;
    if (handle == null || duration <= Duration.zero) return;
    _wakeBar();
    final target = _position + offset;
    if (target < Duration.zero) {
      await handle.seek(Duration.zero).catchError((Object _) {});
    } else if (target > duration) {
      await handle.seek(duration).catchError((Object _) {});
    } else {
      await handle.seek(target).catchError((Object _) {});
    }
  }

  Future<void> _toggleMute() async {
    final handle = _handle;
    if (handle == null) return;
    setState(() => _muted = !_muted);
    await handle.setMute(muted: _muted).catchError((Object _) {});
  }

  /// The bar's value: the finger's own while it drags, the decoder's
  /// otherwise.
  double get _barValue {
    final drag = _dragValue;
    if (drag != null) return drag.clamp(0.0, 1.0);
    if (_duration <= Duration.zero) return 0;
    return (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final handle = _handle;
    final colors = DsTheme.colorsOf(context);
    if (handle == null && _kernel == null) {
      // A decoder that could not start: the honest surface over a black
      // box, with the one verb the failure leaves — try again.
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s8,
          children: [
            DsIcon(DsIcons.videoOff, size: 28, color: colors.textSubtle),
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              onPressed: () => unawaited(_start()),
              child: Text(t.common.retry),
            ),
          ],
        ),
      );
    }
    if (handle == null) {
      return Center(
        child: DsSpinner(style: const DsSpinnerStyle(size: 28), semanticLabel: t.settings.backgroundVideo),
      );
    }
    final total = _duration;
    final picture = MediaPlayerView(handle: handle, fit: widget.fit);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.blurSigma <= 0)
          picture
        else
          ImageFiltered(
            // The same decal frost the applied wallpaper's source wears; it
            // sits under the state, so moving the slider never restarts the
            // clip.
            imageFilter: ui.ImageFilter.blur(
              sigmaX: widget.blurSigma,
              sigmaY: widget.blurSigma,
              tileMode: ui.TileMode.decal,
            ),
            child: picture,
          ),
        if (widget.overlay case final overlay?) Positioned.fill(child: IgnorePointer(child: overlay)),
        // Picture interaction: matches the live room when `tapTogglesBar` is
        // enabled (single tap toggles chrome, double tap toggles fullscreen,
        // right click toggles window fullscreen).
        Positioned.fill(
          child: MouseRegion(
            cursor: !widget.locked && !_chromeUp ? SystemMouseCursors.none : MouseCursor.defer,
            onHover: (_) => _wakeBar(),
            onExit: (_) => _autoHide.schedule(),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.locked
                  ? _wakeBar
                  : () {
                      if (widget.tapTogglesBar) {
                        if (_barVisible && _playing && widget.barHideAfter != null) {
                          _autoHide.cancel();
                          setState(() => _barVisible = false);
                          _notifyChrome();
                        } else {
                          _wakeBar();
                        }
                      } else {
                        unawaited(_toggle());
                      }
                    },
              onDoubleTap: widget.locked ? null : widget.onDoubleTap,
              onSecondaryTapUp: widget.locked || widget.onSecondaryTap == null ? null : (_) => widget.onSecondaryTap!(),
              child: const SizedBox.expand(),
            ),
          ),
        ),
        if (!_playing && !_buffering && !widget.locked)
          Center(
            child: DsPressable(
              semanticLabel: t.player.play,
              onPressed: () => unawaited(_toggle()),
              builder: (context, states, _) {
                // Focus lights like hover: a keyboard or remote landing on
                // the big disc must see it before the blind OK starts the
                // clip (the hovered‖focused rule every other player follows).
                final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                return Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: lit ? OnVideoColors.scrimDeep : OnVideoColors.scrim,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const DsIcon(DsIcons.play, size: 28, color: OnVideoColors.foreground),
                );
              },
            ),
          ),
        if (_buffering)
          Center(
            // The clip's own load spinner carries its name, like the stage's
            // other spinners: a bare whirl is silence to a screen reader.
            child: DsSpinner(
              style: const DsSpinnerStyle(size: 32, color: OnVideoColors.foreground),
              semanticLabel: t.settings.backgroundVideo,
            ),
          ),
        if (!widget.locked && (_barVisible || !_playing)) ...[
          if (widget.barLeading != null || widget.barTopActions.isNotEmpty)
            PositionedDirectional(
              start: 0,
              end: 0,
              top: 0,
              child: MouseRegion(
                onEnter: (_) => _autoHide.cancel(),
                onExit: (_) => _autoHide.schedule(),
                child: DecoratedBox(
                  decoration: widget.solidChrome
                      ? const BoxDecoration(
                          color: OnVideoColors.solidBar,
                          border: Border(bottom: BorderSide(color: OnVideoColors.edge)),
                        )
                      : BoxDecoration(gradient: OnVideoColors.shade(edge: VerticalDirection.up)),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s20),
                    child: Row(
                      spacing: DsSpace.s4,
                      children: [?widget.barLeading, const Spacer(), ...widget.barTopActions],
                    ),
                  ),
                ),
              ),
            ),
          PositionedDirectional(
            start: 0,
            end: 0,
            bottom: 0,
            child: MouseRegion(
              onEnter: (_) => _autoHide.cancel(),
              onExit: (_) => _autoHide.schedule(),
              child: DecoratedBox(
                key: widget.barKey,
                decoration: widget.solidChrome
                    ? const BoxDecoration(
                        color: OnVideoColors.solidBar,
                        border: Border(top: BorderSide(color: OnVideoColors.edge)),
                      )
                    : BoxDecoration(
                        gradient: OnVideoColors.shade(edge: VerticalDirection.down, strong: OnVideoColors.scrimDeep),
                      ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s12, DsSpace.s12, DsSpace.s8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: DsSpace.s4,
                    children: [
                      PlayerSeekLayer.replay(
                        position: Duration(milliseconds: (_barValue * total.inMilliseconds).round()),
                        duration: total,
                        onScrub: (seconds) => setState(
                          () => _dragValue = seconds == null || total <= Duration.zero
                              ? null
                              : seconds * 1000 / total.inMilliseconds,
                        ),
                        onSeek: (seconds) => unawaited(_seekTo(seconds * 1000 / total.inMilliseconds)),
                      ),
                      Row(
                        spacing: DsSpace.s4,
                        children: [
                          ?widget.barStepBack,
                          PlayerBarButton(
                            // The station's own play and pause drawings — the one
                            // face every player's biggest button wears.
                            iconAsset: _playing ? 'assets/icons/pause.svg' : 'assets/icons/play.svg',
                            label: _playing ? t.player.pause : t.player.play,
                            onPressed: () => unawaited(_toggle()),
                          ),
                          ?widget.barStepForward,
                          if (widget.showSkip10) ...[
                            PlayerBarButton(
                              icon: DsIcons.goBackward10,
                              label: t.common.previewSkipBack,
                              onPressed: total <= Duration.zero
                                  ? null
                                  : () => unawaited(seekBy(const Duration(seconds: -10))),
                            ),
                            PlayerBarButton(
                              icon: DsIcons.goForward10,
                              label: t.common.previewSkipForward,
                              onPressed: total <= Duration.zero
                                  ? null
                                  : () => unawaited(seekBy(const Duration(seconds: 10))),
                            ),
                          ],
                          PlayerBarButton(
                            icon: _muted ? DsIcons.volumeX : DsIcons.volume2,
                            label: _muted ? t.player.unmute : t.player.mute,
                            onPressed: () => unawaited(_toggleMute()),
                          ),
                          ?widget.barSound,
                          const Spacer(),
                          ...widget.barMiddle,
                          ...widget.barActions,
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
