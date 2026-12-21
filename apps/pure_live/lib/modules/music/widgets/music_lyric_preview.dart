import 'dart:async' show Timer, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/widgets.dart';
import 'package:flutter_lyric/flutter_lyric.dart' as fl;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/lyric/desktop/desktop_lyric_skins.dart' show DesktopLyricSkinPreviewPainter;
import 'package:pure_live/modules/music/lyric/desktop/music_desktop_lyric_settings.dart'
    show musicDesktopLyricsSettingsProvider;
import 'package:pure_live/modules/music/lyric/settings/music_lyric_settings.dart'
    show MusicLyricsSettings, musicLyricsSettingsProvider;
import 'package:pure_live/modules/music/sources/text/chinese_s2t.dart' show traditionalize;
import 'package:pure_live/shared/lyric/pure_lyric_adapter.dart';

/// Live interactive sample for the lyric settings pane, rendered with the same
/// `flutter_lyric` 4.x Canvas engine used on the player stage so preset style,
/// font scale, alignment, active zoom, depth blur, word-by-word sweep, and
/// translation/romanization toggles preview faithfully in place.
final class MusicLyricPreview extends ConsumerStatefulWidget {
  /// The sample card.
  const MusicLyricPreview({super.key});

  @override
  ConsumerState<MusicLyricPreview> createState() => _MusicLyricPreviewState();
}

final class _MusicLyricPreviewState extends ConsumerState<MusicLyricPreview> with SingleTickerProviderStateMixin {
  static const Duration _loopDuration = Duration(milliseconds: 12000);
  static const Duration _initialPosition = Duration(milliseconds: 5600);

  final fl.LyricController _controller = fl.LyricController(initialPosition: _initialPosition);
  late final Ticker _ticker;
  Duration _position = _initialPosition;
  Duration _lastTick = Duration.zero;
  bool _playing = true;
  Object? _docSignature;

  /// The settings pane's host scrolls without unmounting its children, so a
  /// sample card parked past the viewport would otherwise keep driving the
  /// frame pipeline at refresh rate for a view nobody sees. A cheap interval
  /// check — not a per-tick one — owns that gate; half a second is also the
  /// longest a scrolled-back card waits for its motion to resume.
  Timer? _visibilityTimer;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _visibilityTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted) _syncTicker();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  /// The reduce-motion setting is dependencies-scoped: the ticker only runs
  /// while motion is allowed, the sample is playing, and the card is on
  /// screen. The theme carries the platform's own switch (and the app's), so
  /// it is read there, the way every other loop reads it. A running ticker
  /// keeps the frame pipeline alive at refresh rate, so an accessibility
  /// switch — or a scroll — must actually stop it, not tick through an
  /// unchanged frame.
  void _syncTicker() {
    final reduced = DsTheme.motionOf(context).reduced;
    final shouldRun = !reduced && _playing && _onScreen;
    if (shouldRun && !_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    } else if (!shouldRun && _ticker.isActive) {
      _ticker.stop();
    }
  }

  /// Whether the card actually reaches the screen. The scrolled-out child of
  /// a scroll view stays mounted but its box lands outside the view's
  /// bounds; clipping ancestors this read misses only delay the stop by
  /// leaving the sample animating as it does today, never the reverse.
  bool get _onScreen {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    final view = View.of(context);
    final bounds = Offset.zero & view.physicalSize / view.devicePixelRatio;
    return (box.localToGlobal(Offset.zero) & box.size).overlaps(bounds);
  }

  void _onTick(Duration elapsed) {
    final delta = elapsed - _lastTick;
    _lastTick = elapsed;
    if (delta <= Duration.zero) return;
    var next = _position + delta;
    if (next >= _loopDuration) {
      next = Duration(milliseconds: next.inMilliseconds % _loopDuration.inMilliseconds);
    }
    _position = next;
    _controller.setPosition(next);
  }

  /// Pauses the ticker, not just the advance — routed through the same
  /// sync as the reduce-motion switch, so one rule owns the ticker's life.
  void _togglePlaying() {
    setState(() {
      _playing = !_playing;
      _syncTicker();
    });
  }

  @override
  void dispose() {
    _visibilityTimer?.cancel();
    _ticker.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// The sample document's words ride the resource layer — the danmaku
  /// preview's sample lines set that rule. The lines stay CJK in every
  /// locale on purpose: the features this card demos (简↔繁 conversion,
  /// pinyin romanization) are Chinese-script features an English line
  /// cannot demonstrate.
  static audio.LyricDocument _sampleDocument(Translations t, {required bool traditional}) {
    String text(String value) => traditional ? traditionalize(value) : value;
    List<audio.LyricWord> wordLine(Duration start, String line, int stepMs) {
      final chars = line.characters.toList();
      return [
        for (var i = 0; i < chars.length; i++)
          audio.LyricWord(
            start: start + Duration(milliseconds: i * stepMs),
            duration: Duration(milliseconds: stepMs),
            text: chars[i],
          ),
      ];
    }

    final line0 = text(t.music.lyricSampleLine1);
    final line1 = text(t.music.lyricSampleLine2);
    final line2 = text(t.music.lyricSampleLine3);
    final line3 = text(t.music.lyricSampleLine4);

    return audio.LyricDocument(
      lines: [
        audio.LyricLine(
          start: const Duration(milliseconds: 600),
          end: const Duration(milliseconds: 3600),
          text: line0,
          translation: t.music.lyricSampleTranslation1,
          romanization: t.music.lyricSampleRomanization1,
          words: wordLine(const Duration(milliseconds: 600), line0, 420),
        ),
        audio.LyricLine(
          start: const Duration(milliseconds: 3800),
          end: const Duration(milliseconds: 7000),
          text: line1,
          translation: t.music.lyricSampleTranslation2,
          romanization: t.music.lyricSampleRomanization2,
          words: wordLine(const Duration(milliseconds: 3800), line1, 460),
        ),
        audio.LyricLine(
          start: const Duration(milliseconds: 7200),
          end: const Duration(milliseconds: 9800),
          text: line2,
          translation: t.music.lyricSampleTranslation3,
          romanization: t.music.lyricSampleRomanization3,
          words: wordLine(const Duration(milliseconds: 7200), line2, 240),
        ),
        audio.LyricLine(
          start: const Duration(milliseconds: 10000),
          end: const Duration(milliseconds: 11800),
          text: line3,
          translation: t.music.lyricSampleTranslation4,
          romanization: t.music.lyricSampleRomanization4,
          words: wordLine(const Duration(milliseconds: 10000), line3, 190),
        ),
      ],
    );
  }

  void _syncSample(MusicLyricsSettings settings) {
    final sig = (
      settings.traditionalizeLyric,
      settings.showTranslation,
      settings.showRomanization,
      settings.swapLyricSecondary,
      settings.playWordLyrics,
      Localizations.localeOf(context),
    );
    if (sig == _docSignature) return;
    _docSignature = sig;
    final doc = toFlutterLyricDocument(
      _sampleDocument(context.t, traditional: settings.traditionalizeLyric),
      settings: settings,
    );
    _controller
      ..loadDocument(doc)
      ..setPosition(_position);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    final settings = ref.watch(musicLyricsSettingsProvider);
    _syncSample(settings);

    final preset = buildPureLyricPreset(
      context: context,
      settings: settings,
      onDarkStage: false,
      compact: true,
      selectionForegroundBuilder: (context, details) =>
          buildPureLyricSelectionOverlay(context, details, playLabel: t.music.lyricScrubPlay, onDarkStage: false),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(t.music.lyricPreviewHint, style: theme.typography.caption.copyWith(color: colors.textSubtle)),
            ),
            DsTooltip(
              excludeFromSemantics: true,
              message: _playing ? t.player.pause : t.player.play,
              child: DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: _playing ? t.player.pause : t.player.play,
                onPressed: _togglePlaying,
                icon: DsIcon(_playing ? DsIcons.pause : DsIcons.play, size: 14),
              ),
            ),
          ],
        ),
        DsSurface(
          decoration: DsBoxDecoration(color: colors.control, borderRadius: BorderRadius.circular(theme.radii.card)),
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              if (settings.lyricProgress)
                ValueListenableBuilder<fl.LyricPlaybackState>(
                  valueListenable: _controller,
                  builder: (context, state, _) => DsProgressBar(
                    value: (state.position.inMilliseconds / _loopDuration.inMilliseconds).clamp(0.0, 1.0),
                    semanticLabel: t.music.lyricProgress,
                  ),
                ),
              SizedBox(
                height: 184,
                child: RepaintBoundary(
                  child: fl.LyricView(
                    controller: _controller,
                    preset: preset,
                    onLineTap: (details) {
                      _position = details.seekPosition;
                      _controller.setPosition(_position);
                      unawaited(_controller.resumeFollow());
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The desktop overlay's own sample: mirrors the native floating lyric window —
/// frosted glass hover pill, karaoke two-tone sweep, optional outer stroke,
/// harmonious secondary line, compact progress bar, and a quick light/dark
/// desktop wallpaper toggle so legibility can be checked on both backgrounds.
final class MusicDesktopLyricPreview extends ConsumerStatefulWidget {
  /// The sample card.
  const MusicDesktopLyricPreview({super.key});

  @override
  ConsumerState<MusicDesktopLyricPreview> createState() => _MusicDesktopLyricPreviewState();
}

final class _MusicDesktopLyricPreviewState extends ConsumerState<MusicDesktopLyricPreview> {
  // The mirror's sample words ride the resource layer with the interactive
  // sample's (the danmaku preview's rule); CJK on purpose — the strokes the
  // overlay demos are Chinese-script ones.
  String get _line => context.t.music.lyricSampleLine1;
  String get _beside => context.t.music.lyricSampleLine2;

  bool _lightWallpaper = false;

  static bool _isChromatic(Color color) {
    final r = (color.r * 255).round();
    final g = (color.g * 255).round();
    final b = (color.b * 255).round();
    final max = r > g ? (r > b ? r : b) : (g > b ? g : b);
    final min = r < g ? (r < b ? r : b) : (g < b ? g : b);
    return max - min > 24;
  }

  static Color _harmonizedSecondary(Color primary, double alpha) {
    final blended = Color.lerp(const Color(0xFFFFFFFF), primary, 0.25) ?? const Color(0xFFFFFFFF);
    return blended.withValues(alpha: alpha);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    final settings = ref.watch(musicDesktopLyricsSettingsProvider);
    final size = settings.desktopLyricFontSize;
    final textColor = Color(settings.desktopLyricTextColor);
    final strokeColor = Color(settings.desktopLyricStrokeColor);
    final stroke = settings.desktopLyricStrokeWidth;
    final chromatic = _isChromatic(textColor);
    final alignment = switch (settings.desktopLyricAlignment) {
      audio.DesktopLyricAlignment.left => Alignment.centerLeft,
      audio.DesktopLyricAlignment.center => Alignment.center,
      audio.DesktopLyricAlignment.right => Alignment.centerRight,
    };
    final textAlign = switch (settings.desktopLyricAlignment) {
      audio.DesktopLyricAlignment.left => TextAlign.left,
      audio.DesktopLyricAlignment.center => TextAlign.center,
      audio.DesktopLyricAlignment.right => TextAlign.right,
    };
    final crossAxis = switch (settings.desktopLyricAlignment) {
      audio.DesktopLyricAlignment.left => CrossAxisAlignment.start,
      audio.DesktopLyricAlignment.center => CrossAxisAlignment.center,
      audio.DesktopLyricAlignment.right => CrossAxisAlignment.end,
    };

    const shadows = [
      Shadow(color: Color(0x55000000), offset: Offset(0, 1.5), blurRadius: 4),
      Shadow(color: Color(0x30000000), offset: Offset(0, 3), blurRadius: 8),
    ];

    Widget styledText(
      String text, {
      required double fontSize,
      required Color color,
      FontWeight? weight,
      bool karaoke = false,
    }) {
      final baseStyle = theme.typography.body.copyWith(
        fontSize: fontSize,
        color: color,
        fontWeight: weight,
        height: 1.24,
        shadows: shadows,
      );
      Widget fill = Text(text, textAlign: textAlign, maxLines: 1, overflow: TextOverflow.ellipsis, style: baseStyle);
      if (karaoke) {
        final unsung = chromatic ? const Color(0xB8FFFFFF) : color.withValues(alpha: 0.56);
        fill = ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => LinearGradient(
            colors: [color, color, unsung, unsung],
            stops: const [0.0, 0.56, 0.62, 1.0],
          ).createShader(bounds),
          child: Text(
            text,
            textAlign: textAlign,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: baseStyle.copyWith(color: const Color(0xFFFFFFFF)),
          ),
        );
      }
      if (stroke <= 0.01) {
        if (!karaoke) return fill;
        return Stack(
          alignment: alignment,
          children: [
            Text(
              text,
              textAlign: textAlign,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: baseStyle.copyWith(color: const Color(0x01000000)),
            ),
            fill,
          ],
        );
      }
      final strokeStyle = TextStyle(
        fontFamily: baseStyle.fontFamily,
        fontFamilyFallback: baseStyle.fontFamilyFallback,
        fontSize: fontSize,
        fontWeight: weight,
        height: 1.24,
        shadows: shadows,
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke * 2
          ..strokeJoin = StrokeJoin.round
          ..color = strokeColor,
      );
      return Stack(
        alignment: alignment,
        children: [
          Text(text, textAlign: textAlign, maxLines: 1, overflow: TextOverflow.ellipsis, style: strokeStyle),
          fill,
        ],
      );
    }

    final current = styledText(
      _line,
      fontSize: size,
      color: textColor,
      weight: settings.desktopLyricBoldLine ? FontWeight.w700 : FontWeight.w500,
      karaoke: true,
    );
    final beside = styledText(
      _beside,
      fontSize: size * 0.46,
      color: _harmonizedSecondary(textColor, 0.86),
      weight: settings.desktopLyricBoldExtended ? FontWeight.w600 : FontWeight.w400,
    );

    final lyricStage = settings.desktopLyricVertical
        ? Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: settings.desktopLyricLineGap.toDouble().clamp(6, 25),
            children: [
              if (!settings.desktopLyricSingleLine)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final char in _beside.split(''))
                      styledText(
                        char,
                        fontSize: (size * 0.44).clamp(11, 22),
                        color: _harmonizedSecondary(textColor, 0.86),
                        weight: settings.desktopLyricBoldExtended ? FontWeight.w600 : FontWeight.w400,
                      ),
                  ],
                ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final char in _line.split(''))
                    styledText(
                      char,
                      fontSize: (size * 0.58).clamp(14, 28),
                      color: textColor,
                      weight: settings.desktopLyricBoldLine ? FontWeight.w700 : FontWeight.w500,
                    ),
                ],
              ),
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: crossAxis,
            children: [
              current,
              // Single-line mode hides the upcoming line — the same rule the
              // overlay window applies when 切换单行 is on.
              if (!settings.desktopLyricSingleLine) ...[
                SizedBox(height: settings.desktopLyricLineGap.toDouble()),
                beside,
              ],
            ],
          );

    final backdropGradient = _lightWallpaper
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFDCE6F4), Color(0xFFEDF1F7), Color(0xFFE3DDF0)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF101522), Color(0xFF161D2F), Color(0xFF1D1830)],
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                t.music.desktopLyricPreviewHint,
                style: theme.typography.caption.copyWith(color: colors.textSubtle),
              ),
            ),
            DsTooltip(
              excludeFromSemantics: true,
              message: _lightWallpaper ? t.settings.themeModeDark : t.settings.themeModeLight,
              child: DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: _lightWallpaper ? t.settings.themeModeDark : t.settings.themeModeLight,
                icon: DsIcon(_lightWallpaper ? DsIcons.moon : DsIcons.sun, size: 15),
                onPressed: () => setState(() => _lightWallpaper = !_lightWallpaper),
              ),
            ),
          ],
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(theme.radii.card),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: backdropGradient,
              border: Border.all(color: colors.border),
              borderRadius: BorderRadius.circular(theme.radii.card),
            ),
            child: SizedBox(
              height: 212,
              // The chosen bubble sits behind the whole stage — the same
              // scene the window bakes, at the chosen opacity.
              child: Stack(
                children: [
                  if (settings.desktopLyricBubbleSkin.isNotEmpty)
                    Positioned.fill(
                      child: Padding(
                        padding: const EdgeInsets.all(DsSpace.s8),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(theme.radii.card - 6),
                          child: Opacity(
                            opacity: settings.desktopLyricBubbleOpacity.clamp(0.2, 1.0),
                            child: CustomPaint(
                              painter: DesktopLyricSkinPreviewPainter(settings.desktopLyricBubbleSkin),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(DsSpace.s16, DsSpace.s12, DsSpace.s16, DsSpace.s12),
                    child: Column(
                      children: [
                        // Miniature mirror of the floating control capsule.
                        // The stage below bends, so does the capsule: a very
                        // narrow pane would otherwise clip the fixed-intrinsic
                        // row instead of shrinking it.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _DesktopLyricPreviewPill(
                            accent: chromatic ? textColor : null,
                            locked: settings.desktopLyricLocked,
                          ),
                        ),
                        const SizedBox(height: DsSpace.s12),
                        Expanded(
                          child: Opacity(
                            opacity: settings.desktopLyricOpacity,
                            child: Align(
                              alignment: alignment,
                              child: FittedBox(fit: BoxFit.scaleDown, alignment: alignment, child: lyricStage),
                            ),
                          ),
                        ),
                        const SizedBox(height: DsSpace.s8),
                        // Compact hover progress bar mirror.
                        _DesktopLyricPreviewProgress(color: textColor),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

final class _DesktopLyricPreviewPill extends StatelessWidget {
  const _DesktopLyricPreviewPill({required this.accent, required this.locked});

  final Color? accent;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final playFill = (accent ?? const Color(0xFFFFFFFF)).withValues(alpha: accent != null ? 0.24 : 0.16);
    final playEdge = (accent ?? const Color(0xFFFFFFFF)).withValues(alpha: accent != null ? 0.44 : 0.26);
    const iconColor = Color(0xDEEEF2F9);
    const divider = SizedBox(width: 1, height: 14, child: ColoredBox(color: Color(0x28FFFFFF)));

    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xE01C202A), Color(0xEC10131A)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x2EFFFFFF)),
        boxShadow: const [BoxShadow(color: Color(0x38000000), blurRadius: 10, offset: Offset(0, 3))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: DsSpace.s6,
        children: [
          Text(context.t.music.lyricSampleLine1, style: const TextStyle(fontSize: 11.5, color: Color(0xD4E8ECF6))),
          const SizedBox(width: DsSpace.s4),
          divider,
          const SizedBox(width: DsSpace.s4),
          const DsIcon(DsIcons.skipBack, size: 13, color: iconColor),
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: playFill,
              shape: BoxShape.circle,
              border: Border.all(color: playEdge),
            ),
            child: const Center(child: DsIcon(DsIcons.pause, size: 12, color: Color(0xFFFFFFFF))),
          ),
          const DsIcon(DsIcons.skipForward, size: 13, color: iconColor),
          const SizedBox(width: DsSpace.s4),
          divider,
          const SizedBox(width: DsSpace.s4),
          DsIcon(DsIcons.lock, size: 13, color: locked ? const Color(0xFF93C5FD) : iconColor),
          const DsIcon(DsIcons.x, size: 13, color: Color(0xCCE2E8F4)),
        ],
      ),
    );
  }
}

final class _DesktopLyricPreviewProgress extends StatelessWidget {
  const _DesktopLyricPreviewProgress({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    const labelStyle = TextStyle(fontSize: 11, color: Color(0xB8E2E8F4), fontFeatures: [FontFeature.tabularFigures()]);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: Row(
        spacing: DsSpace.s8,
        children: [
          const Text('01:28', style: labelStyle),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: SizedBox(
                height: 3,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const ColoredBox(color: Color(0x38FFFFFF)),
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: 0.42,
                      child: ColoredBox(color: color.withValues(alpha: 0.9)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Text('03:45', style: labelStyle),
        ],
      ),
    );
  }
}
