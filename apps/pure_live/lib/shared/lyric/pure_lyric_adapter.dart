import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lyric/flutter_lyric.dart' as fl;
import 'package:live_vod/live_vod.dart' show VodSubtitleLine;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/modules/music/lyric/settings/music_lyric_settings.dart'
    show MusicLyricAlignment, MusicLyricStyle, MusicLyricsSettings;
import 'package:pure_live/modules/music/widgets/music_widgets.dart' show musicDurationText;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';

/// Converts a parsed [audio.LyricDocument] from `media_core_audio` into a
/// `flutter_lyric` 4.x [fl.LyricDocument], preserving native word-level timing,
/// secondary translation/romanization lines, and offset polarity.
///
/// Offset polarity note:
/// - `media_core_audio` delays highlight on positive `offset` (`effective = pos - offset`).
/// - `flutter_lyric` advances highlight on positive `offset` (`effective = pos + offset`).
/// Negating `document.offset` keeps both timelines identical and ensures tap-to-seek
/// returns the exact player timestamp.
fl.LyricDocument toFlutterLyricDocument(audio.LyricDocument document, {required MusicLyricsSettings settings}) {
  final sourceLines = document.lines;
  final mapped = <fl.LyricLine>[];

  for (var i = 0; i < sourceLines.length; i++) {
    final line = sourceLines[i];
    final nextStart = i + 1 < sourceLines.length ? sourceLines[i + 1].start : null;

    List<fl.LyricWord>? words;
    Duration? wordsEnd;
    if (settings.playWordLyrics && line.words.isNotEmpty) {
      words = <fl.LyricWord>[];
      for (var w = 0; w < line.words.length; w++) {
        final word = line.words[w];
        final Duration? end;
        if (word.duration != null) {
          end = word.start + word.duration!;
        } else if (w + 1 < line.words.length) {
          end = line.words[w + 1].start;
        } else {
          end = line.end ?? nextStart;
        }
        words.add(fl.LyricWord(text: word.text, start: word.start, end: end));
        if (end != null && (wordsEnd == null || end > wordsEnd)) {
          wordsEnd = end;
        }
      }
    }

    final secondary = line.secondaryTexts(
      showTranslation: settings.showTranslation,
      showRomanization: settings.showRomanization,
      swap: settings.swapLyricSecondary,
    );

    final effectiveEnd = line.end ?? wordsEnd ?? nextStart;
    final trimmed = line.text.trim();

    mapped.add(
      fl.LyricLine(
        start: line.start,
        end: effectiveEnd != null && effectiveEnd > line.start ? effectiveEnd : null,
        text: trimmed,
        translation: secondary.isEmpty ? null : secondary.join('\n'),
        words: words,
      ),
    );
  }

  return fl.LyricDocument(lines: mapped, tags: document.metadata, offset: -document.offset);
}

/// Converts synced BiliMusic subtitle lines ([VodSubtitleLine]) into a
/// `flutter_lyric` 4.x [fl.LyricDocument].
fl.LyricDocument biliLyricsToFlutterDocument(List<VodSubtitleLine> lines) {
  final mapped = <fl.LyricLine>[];
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final text = line.text.trim();
    if (text.isEmpty) continue;
    final nextStart = i + 1 < lines.length ? lines[i + 1].start : null;
    final end = line.end > line.start ? line.end : nextStart;
    mapped.add(fl.LyricLine(start: line.start, end: end != null && end > line.start ? end : null, text: text));
  }
  return fl.LyricDocument(lines: mapped);
}

/// Maps [MusicLyricAlignment] to `flutter_lyric` text and content alignments.
(TextAlign, fl.LyricContentAlignment) flutterLyricAlignmentOf(MusicLyricAlignment alignment) => switch (alignment) {
  MusicLyricAlignment.left => (TextAlign.start, fl.LyricContentAlignment.start),
  MusicLyricAlignment.center => (TextAlign.center, fl.LyricContentAlignment.center),
  MusicLyricAlignment.right => (TextAlign.end, fl.LyricContentAlignment.end),
};

/// Builds a theme-, surface-, and accessibility-aware `flutter_lyric` [fl.LyricPreset]
/// driven by [MusicLyricsSettings] and the ambient `desen_ui` theme.
fl.LyricPreset buildPureLyricPreset({
  required BuildContext context,
  required MusicLyricsSettings settings,
  required bool onDarkStage,
  bool compact = false,
  bool disableBlur = false,
  bool interactive = true,
  fl.LyricSelectionBuilder? selectionForegroundBuilder,
  WidgetBuilder? emptyBuilder,
}) {
  final theme = DsTheme.of(context);
  final colors = theme.colors;
  // One source of truth: the app root folds the system's "remove
  // animations" into the theme's motion, and every reduced decision in the
  // adapter reads it from there.
  final disableAnimations = theme.motion.reduced;
  final basePreset = switch (settings.lyricStyle) {
    MusicLyricStyle.appleMusic => fl.LyricPresets.appleMusic,
    MusicLyricStyle.aurora => fl.LyricPresets.aurora,
    MusicLyricStyle.cascade => fl.LyricPresets.cascade,
    MusicLyricStyle.moss => fl.LyricPresets.moss,
    MusicLyricStyle.cinema => fl.LyricPresets.cinema,
  };

  final (textAlign, contentAlign) = flutterLyricAlignmentOf(settings.lyricAlignment);
  final scale = settings.lyricFontScale / 100.0;
  final baseFontSize = (compact ? 14.0 : 16.0) * scale;
  final zoomFactor = settings.lyricZoomActive ? 1.18 : (settings.lyricStyle == MusicLyricStyle.appleMusic ? 1.0 : 1.12);
  final activeFontSize = (baseFontSize * zoomFactor).clamp(15.0, compact ? 28.0 : 42.0);
  final translationSize = ((compact ? 11.5 : 13.0) * scale).clamp(11.0, 22.0);
  final lineSpacing = (compact ? 14.0 : 22.0) * (scale < 1.2 ? 1.0 : 1.0 + (scale - 1.2) * 0.35);

  final Color baseInk;
  final Color activeUnsungInk;
  final Color activeHighlightColor;
  final Color translationInk;
  final Color activeTranslationInk;
  final Color selectedInk;

  if (onDarkStage) {
    baseInk = OnVideoColors.foreground.withValues(alpha: 0.48);
    activeUnsungInk = OnVideoColors.foreground.withValues(alpha: 0.54);
    activeHighlightColor = OnVideoColors.foreground;
    translationInk = OnVideoColors.foreground.withValues(alpha: 0.44);
    activeTranslationInk = OnVideoColors.foreground.withValues(alpha: 0.84);
    selectedInk = OnVideoColors.foreground;
  } else {
    baseInk = colors.textMuted.withValues(alpha: 0.62);
    activeUnsungInk = colors.text.withValues(alpha: 0.46);
    activeHighlightColor = settings.lyricStyle == MusicLyricStyle.appleMusic ? colors.text : colors.accent;
    translationInk = colors.textSubtle.withValues(alpha: 0.72);
    activeTranslationInk = colors.textMuted;
    selectedInk = colors.text;
  }

  final fl.LyricHighlight highlight;
  if (!settings.playWordLyrics) {
    highlight = const fl.LyricHighlight.none();
  } else if (settings.lyricStyle == MusicLyricStyle.aurora) {
    final startColor = onDarkStage
        ? (Color.lerp(colors.accent, const Color(0xFF80F4D4), 0.45) ?? const Color(0xFF80F4D4))
        : colors.accent;
    final endColor = onDarkStage
        ? (Color.lerp(colors.accent, const Color(0xFFB3A1FF), 0.55) ?? const Color(0xFFB3A1FF))
        : (Color.lerp(colors.accent, colors.text, 0.35) ?? colors.accent);
    highlight = fl.LyricHighlight.gradient(
      LinearGradient(colors: [startColor, endColor]),
      tailFadeWidth: compact ? 18 : 30,
    );
  } else {
    highlight = fl.LyricHighlight.solid(activeHighlightColor, tailFadeWidth: compact ? 12 : 18);
  }

  final activeColor = settings.playWordLyrics ? activeUnsungInk : activeHighlightColor;
  final fontFamily = theme.typography.body.fontFamily;
  // Missing glyphs otherwise land on the engine's implicit pick, which reads
  // uneven beside the primary face in mixed-script lyrics.
  const fontFamilyFallback = ['Microsoft YaHei UI', 'PingFang SC', 'Noto Sans SC', 'Segoe UI'];
  final mainStyle = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: baseFontSize,
    fontWeight: settings.lyricStyle == MusicLyricStyle.appleMusic ? FontWeight.w700 : FontWeight.w500,
    height: 1.32,
    color: baseInk,
  );
  final activeStyle = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: settings.lyricStyle == MusicLyricStyle.appleMusic && !settings.lyricZoomActive
        ? baseFontSize
        : activeFontSize,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: activeColor,
  );
  final transStyle = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: translationSize,
    fontWeight: FontWeight.w500,
    height: 1.42,
    color: translationInk,
  );
  final activeTransStyle = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: translationSize,
    fontWeight: FontWeight.w500,
    height: 1.42,
    color: activeTranslationInk,
  );

  final allowBlur =
      settings.lyricBlur && !disableBlur && !disableAnimations && settings.lyricStyle != MusicLyricStyle.cinema;
  // Halved sigmas: full strength smeared every non-active line under the
  // blurred backdrop; the gentle end keeps the depth cue readable.
  final fl.LyricDistanceBlur distanceBlur;
  if (!allowBlur) {
    distanceBlur = const fl.LyricDistanceBlur();
  } else if (settings.lyricStyle == MusicLyricStyle.appleMusic) {
    distanceBlur = fl.LyricDistanceBlur(maxSigma: compact ? 1.1 : 1.8, sigmaPerLine: 0.45, whenBrowsing: false);
  } else {
    distanceBlur = fl.LyricDistanceBlur(maxSigma: compact ? 0.8 : 1.2, sigmaPerLine: 0.35, whenBrowsing: false);
  }

  final fl.LyricWordEffects wordEffects;
  if (disableAnimations || !settings.playWordLyrics) {
    wordEffects = const fl.LyricWordEffects();
  } else if (settings.lyricStyle == MusicLyricStyle.appleMusic) {
    // Sub-pixel bilinear shifts read as blur on the active line, so the
    // float stays small — a cue, not an animation showcase.
    wordEffects = fl.LyricWordEffects(
      lift: compact ? 0.8 : 1.2,
      floatAmplitude: compact ? 0.3 : 0.5,
      simulateTiming: true,
    );
  } else {
    wordEffects = const fl.LyricWordEffects(simulateTiming: true);
  }

  final countdown = disableAnimations
      ? const fl.LyricCountdown.none()
      : fl.LyricCountdown(
          dotSize: compact ? 6 : 8,
          dotSpacing: compact ? 8 : 10,
          height: compact ? 22 : 28,
          spacing: compact ? 14 : 20,
          color: onDarkStage ? OnVideoColors.foreground.withValues(alpha: 0.88) : colors.accent,
          breathDuration: const Duration(milliseconds: 1600),
        );

  final isCinema = settings.lyricStyle == MusicLyricStyle.cinema;
  final effectiveInteractive = interactive && !isCinema;
  final horizontalPadding = compact ? DsSpace.s12 : DsSpace.s20;

  return basePreset.copyWith(
    textStyle: mainStyle,
    activeTextStyle: activeStyle,
    translationInheritsTextStyle: false,
    translationTextStyle: transStyle,
    activeTranslationTextStyle: activeTransStyle,
    selectedTextColor: selectedInk,
    selectedTranslationTextColor: activeTranslationInk,
    textAlign: textAlign,
    contentAlignment: contentAlign,
    padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
    lineSpacing: isCinema ? 0 : lineSpacing,
    translationSpacing: compact ? 4 : 7,
    activeAnchor: fl.LyricAnchor.fraction(
      isCinema ? 0.5 : (settings.lyricStyle == MusicLyricStyle.appleMusic ? 0.38 : 0.44),
      target: fl.LyricAnchorTarget.mainText,
    ),
    selectionAnchor: const fl.LyricAnchor.fraction(0.42, target: fl.LyricAnchorTarget.mainText),
    highlight: highlight,
    edgeFade: isCinema ? const fl.LyricEdgeFade.none() : const fl.LyricEdgeFade.fraction(top: 0.12, bottom: 0.16),
    countdown: countdown,
    wordEffects: wordEffects,
    distanceBlur: distanceBlur,
    interactive: effectiveInteractive,
    selectionSnapMode: effectiveInteractive && settings.lyricDragSeek
        ? fl.LyricSelectionSnapMode.afterScroll
        : fl.LyricSelectionSnapMode.none,
    resumeDelay: effectiveInteractive ? const Duration(seconds: 3) : null,
    clearResumeDelay: !effectiveInteractive,
    selectionForegroundBuilder: effectiveInteractive && settings.lyricDragSeek ? selectionForegroundBuilder : null,
    clearSelectionForegroundBuilder: !(effectiveInteractive && settings.lyricDragSeek),
    emptyBuilder: emptyBuilder,
    clearEmptyBuilder: emptyBuilder == null,
  );
}

/// Renders a refined `desen_ui` drag-to-seek hairline indicator at `details.anchorY`
/// when the viewer scrolls the lyric panel with `lyricDragSeek` enabled.
Widget buildPureLyricSelectionOverlay(
  BuildContext context,
  fl.LyricSelectionDetails details, {
  required String playLabel,
  required bool onDarkStage,
}) {
  final colors = DsTheme.colorsOf(context);
  final theme = DsTheme.of(context);
  final accent = onDarkStage ? OnVideoColors.foreground : colors.accent;
  final chipBg = onDarkStage ? OnVideoColors.ground.withValues(alpha: 0.72) : colors.surface.withValues(alpha: 0.92);
  final chipBorder = onDarkStage
      ? OnVideoColors.foreground.withValues(alpha: 0.24)
      : colors.accent.withValues(alpha: 0.45);
  final timeText = musicDurationText(details.line.seekPosition);
  final top = (details.anchorY - 16).clamp(4.0, (details.viewportSize.height - 36).clamp(4.0, double.infinity));

  return Stack(
    children: [
      Positioned(
        left: DsSpace.s8,
        right: DsSpace.s8,
        top: top,
        height: 32,
        child: Row(
          spacing: DsSpace.s8,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s3),
              decoration: BoxDecoration(
                color: chipBg,
                borderRadius: BorderRadius.circular(DsRadii.pill),
                border: Border.all(color: chipBorder),
              ),
              child: Text(
                timeText,
                style: theme.typography.numeric(
                  theme.typography.overline.copyWith(color: accent, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            Expanded(
              child: IgnorePointer(
                child: Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        accent.withValues(alpha: 0.48),
                        accent.withValues(alpha: 0.14),
                        accent.withValues(alpha: 0.48),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            DsButton.icon(
              variant: onDarkStage ? DsButtonVariant.ghost : DsButtonVariant.secondary,
              size: DsSize.sm,
              semanticLabel: playLabel,
              onPressed: details.onTap,
              icon: DsIcon(DsIcons.play, size: 14, color: accent),
            ),
          ],
        ),
      ),
    ],
  );
}
