import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lyric/flutter_lyric.dart' as fl;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/lyric/settings/music_lyric_settings.dart'
    show MusicLyricAlignment, MusicLyricsSettings, musicLyricsSettingsProvider;
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/shared/lyric/pure_lyric_adapter.dart';
import 'package:pure_live/shared/network/failure_text.dart' show networkFailureText;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';

String? musicLyricTrackKey(audio.MusicTrack? track) => track == null ? null : '${track.sourceId}:${track.id}';

/// Fills zero/unset line end times (`end == null` or `end <= start`, e.g. a
/// plain-text LRC row carrying `end = 0`) with the next line's `start`, so
/// `positionAt` and `flutter_lyric` line progress always have a real end.
audio.LyricDocument normalizeMusicLyricDocument(audio.LyricDocument doc) {
  if (doc.lines.isEmpty) return doc;
  var changed = false;
  final lines = <audio.LyricLine>[];
  for (var i = 0; i < doc.lines.length; i++) {
    final line = doc.lines[i];
    final nextStart = i + 1 < doc.lines.length ? doc.lines[i + 1].start : null;
    final end = line.end;
    if (end == null || end <= line.start) {
      if (nextStart != null && nextStart > line.start) {
        changed = true;
        lines.add(
          audio.LyricLine(
            start: line.start,
            end: nextStart,
            text: line.text,
            translation: line.translation,
            romanization: line.romanization,
            words: line.words,
          ),
        );
        continue;
      }
    }
    lines.add(line);
  }
  if (!changed) return doc;
  return audio.LyricDocument(
    lines: List<audio.LyricLine>.unmodifiable(lines),
    metadata: doc.metadata,
    isSynchronized: doc.isSynchronized,
    offset: doc.offset,
    raw: doc.raw,
    rawTranslation: doc.rawTranslation,
    rawRomanization: doc.rawRomanization,
    format: doc.format,
  );
}

/// The lyric panel powered by `flutter_lyric`. All controller loading and
/// document/position mutations run in post-frame or async callbacks — never
/// synchronously inside `build`. While a new track's words load, the panel
/// shows a spinner rather than flashing "no lyrics".
final class MusicLyricsPanel extends ConsumerStatefulWidget {
  const MusicLyricsPanel({super.key, this.transparent = false});

  final bool transparent;

  @override
  ConsumerState<MusicLyricsPanel> createState() => MusicLyricsPanelState();
}

final class MusicLyricsPanelState extends ConsumerState<MusicLyricsPanel> {
  final fl.LyricController _lyricController = fl.LyricController();

  audio.LyricDocument? _document;
  String? _loadedTrackKey;
  int _loadedOffset = 0;
  int _loadedRevision = -1;
  int _loadGeneration = 0;
  bool _loading = false;
  String? _failure;
  Object? _controllerDocSignature;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scheduleInitialLoad());
  }

  @override
  void dispose() {
    _disposed = true;
    _loadGeneration++;
    _lyricController.dispose();
    super.dispose();
  }

  void _scheduleInitialLoad() {
    if (!mounted || _disposed) return;
    final state = ref.read(musicPlayerProvider);
    final key = (musicLyricTrackKey(state.track), state.lyricOffset.inMilliseconds, state.lyricRevision);
    _loadedTrackKey = key.$1;
    _loadedOffset = key.$2;
    _loadedRevision = key.$3;
    unawaited(_loadFor(key.$1, key.$2, key.$3));
  }

  void _scheduleTrackReload((String?, int, int) key) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _disposed) return;
      _loadedTrackKey = key.$1;
      _loadedOffset = key.$2;
      _loadedRevision = key.$3;
      unawaited(_loadFor(key.$1, key.$2, key.$3));
    });
  }

  Future<void> _loadFor(String? trackKey, int offsetMs, int revision) async {
    final generation = ++_loadGeneration;
    if (!mounted || _disposed) return;
    if (trackKey == null) {
      _lyricController.clear();
      setState(() {
        _document = null;
        _failure = null;
        _loading = false;
        _controllerDocSignature = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _failure = null;
    });
    try {
      final raw = await ref.read(musicPlayerProvider.notifier).loadLyric();
      if (!mounted || _disposed || generation != _loadGeneration) return;
      final document = normalizeMusicLyricDocument(raw);
      final settings = ref.read(musicLyricsSettingsProvider);
      _applyDocumentToController(document, settings);
      if (!mounted || _disposed || generation != _loadGeneration) return;
      setState(() {
        _document = document;
        _loading = false;
        _failure = null;
      });
    } on Object catch (failure) {
      if (!mounted || _disposed || generation != _loadGeneration) return;
      _lyricController.clear();
      setState(() {
        _document = null;
        _failure = '$failure';
        _loading = false;
      });
    }
  }

  void _applyDocumentToController(audio.LyricDocument? document, MusicLyricsSettings settings) {
    if (!mounted || _disposed) return;
    final signature = (
      document,
      settings.showTranslation,
      settings.showRomanization,
      settings.swapLyricSecondary,
      settings.playWordLyrics,
    );
    if (signature == _controllerDocSignature) return;
    _controllerDocSignature = signature;
    if (document == null || document.isEmpty || !document.isSynchronized) {
      _lyricController.clear();
      return;
    }
    final flDoc = toFlutterLyricDocument(document, settings: settings);
    final position = ref.read(musicPlayerProvider).position;
    _lyricController
      ..loadDocument(flDoc)
      ..setPosition(position);
    unawaited(_lyricController.resumeFollow());
  }

  void _scheduleSettingsSync(audio.LyricDocument? document, MusicLyricsSettings settings) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _disposed || _loading) return;
      _applyDocumentToController(_document ?? document, settings);
    });
  }

  Future<void> _seekToPosition(Duration position) async {
    final clamped = position.isNegative ? Duration.zero : position;
    await ref.read(musicPlayerProvider.notifier).seek(clamped);
    if (!mounted || _disposed) return;
    _lyricController.setPosition(clamped);
    unawaited(_lyricController.resumeFollow());
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final isTv = ref.watch(adaptiveDeviceProvider.select((device) => device.isTv));

    final (trackKey, offset, revision) = ref.watch(
      musicPlayerProvider.select(
        (state) => (musicLyricTrackKey(state.track), state.lyricOffset.inMilliseconds, state.lyricRevision),
      ),
    );
    final settings = ref.watch(musicLyricsSettingsProvider);

    if (trackKey != _loadedTrackKey || offset != _loadedOffset || revision != _loadedRevision) {
      _scheduleTrackReload((trackKey, offset, revision));
    }

    ref.listen(musicPlayerProvider.select((state) => state.position), (_, next) {
      final loaded = _document;
      if (loaded == null || !loaded.isSynchronized || loaded.isEmpty) return;
      _lyricController.setPosition(next);
    });

    final docSig = (
      _document,
      settings.showTranslation,
      settings.showRomanization,
      settings.swapLyricSecondary,
      settings.playWordLyrics,
    );
    if (docSig != _controllerDocSignature && !_loading) {
      _scheduleSettingsSync(_document, settings);
    }

    final onDarkStage = widget.transparent && theme.brightness == Brightness.dark;
    final preset = buildPureLyricPreset(
      context: context,
      settings: settings,
      onDarkStage: onDarkStage,
      disableBlur: isTv,
      selectionForegroundBuilder: (context, details) =>
          buildPureLyricSelectionOverlay(context, details, playLabel: t.music.lyricScrubPlay, onDarkStage: onDarkStage),
      emptyBuilder: (context) => Center(child: DsEmptyState(title: Text(t.music.lyricsEmpty))),
    );

    final document = _document;
    final Widget content;
    if (trackKey == null && document == null && !_loading) {
      content = Center(child: DsEmptyState(title: Text(t.music.lyricsEmpty)));
    } else if (_loading || (document == null && _failure == null)) {
      // Loading state never flashes lyricsEmpty.
      content = const Center(child: DsSpinner());
    } else if (_failure != null && document == null) {
      content = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s8,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12),
              child: Text(
                t.music.lyricLoadFailed(error: networkFailureText(_failure!)),
                textAlign: TextAlign.center,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.caption.copyWith(color: colors.danger.text),
              ),
            ),
            DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              onPressed: trackKey == null
                  ? null
                  : () {
                      unawaited(_loadFor(trackKey, _loadedOffset, _loadedRevision));
                    },
              child: Text(t.common.retry),
            ),
          ],
        ),
      );
    } else if (document == null || document.isEmpty) {
      content = Center(child: DsEmptyState(title: Text(t.music.lyricsEmpty)));
    } else if (!document.isSynchronized) {
      content = _UnsyncedLyricReader(document: document, settings: settings);
    } else {
      content = RepaintBoundary(
        child: fl.LyricView(
          controller: _lyricController,
          preset: preset,
          onLineTap: (details) => unawaited(_seekToPosition(details.seekPosition)),
        ),
      );
    }

    // lyricProgress is a non-interactive hairline underline inside the lyric
    // area — never a second draggable seek bar alongside the bottom seek.
    final lyricArea = Expanded(
      child: Stack(
        fit: StackFit.expand,
        children: [
          content,
          if (settings.lyricProgress)
            const PositionedDirectional(
              start: DsSpace.s24,
              end: DsSpace.s24,
              bottom: DsSpace.s4,
              child: IgnorePointer(child: SizedBox(height: 2, child: _LyricProgressUnderline())),
            ),
        ],
      ),
    );

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s4,
      children: [lyricArea],
    );

    if (widget.transparent) return body;
    return DsSurface(
      decoration: DsBoxDecoration(color: colors.control, borderRadius: BorderRadius.circular(theme.radii.card)),
      padding: const EdgeInsets.all(DsSpace.s12),
      child: body,
    );
  }
}

/// Thin non-interactive progress line under the active lyric view.
final class _LyricProgressUnderline extends ConsumerWidget {
  const _LyricProgressUnderline();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (position, duration) = ref.watch(
      musicPlayerProvider.select((s) => (s.position, s.duration)),
    );
    if (duration <= Duration.zero) return const SizedBox.shrink();
    final value = (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
    final onDark = DsTheme.of(context).brightness == Brightness.dark;
    final fill = onDark ? OnVideoColors.foreground.withValues(alpha: 0.85) : DsTheme.colorsOf(context).accent;
    final track = onDark ? OnVideoColors.track : DsTheme.colorsOf(context).border;
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: track),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(widthFactor: value, child: ColoredBox(color: fill)),
        ),
      ],
    );
  }
}

final class _UnsyncedLyricReader extends StatelessWidget {
  const _UnsyncedLyricReader({required this.document, required this.settings});

  final audio.LyricDocument document;
  final MusicLyricsSettings settings;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final scale = settings.lyricFontScale / 100.0;
    final (crossAlignment, textAlign) = switch (settings.lyricAlignment) {
      MusicLyricAlignment.left => (CrossAxisAlignment.start, TextAlign.left),
      MusicLyricAlignment.center => (CrossAxisAlignment.center, TextAlign.center),
      MusicLyricAlignment.right => (CrossAxisAlignment.end, TextAlign.right),
    };
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s16, vertical: DsSpace.s24),
      itemCount: document.lines.length,
      separatorBuilder: (_, _) => const SizedBox(height: DsSpace.s12),
      itemBuilder: (context, index) {
        final line = document.lines[index];
        final text = line.text.trim();
        final secondary = line.secondaryTexts(
          showTranslation: settings.showTranslation,
          showRomanization: settings.showRomanization,
          swap: settings.swapLyricSecondary,
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: crossAlignment,
          spacing: DsSpace.s4,
          children: [
            Text(
              text.isEmpty ? ' ' : text,
              textAlign: textAlign,
              style: theme.typography.body.copyWith(
                fontSize: (theme.typography.body.fontSize ?? 14) * scale,
                height: 1.45,
                color: colors.text.withValues(alpha: 0.85),
              ),
            ),
            for (final sub in secondary)
              Text(
                sub,
                textAlign: textAlign,
                style: theme.typography.caption.copyWith(
                  fontSize: (theme.typography.caption.fontSize ?? 12) * scale,
                  color: colors.textSubtle,
                ),
              ),
          ],
        );
      },
    );
  }
}
