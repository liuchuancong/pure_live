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

/// The panel's internal lyric identity: platforms may reuse a track id.
String? musicLyricTrackKey(audio.MusicTrack? track) => track == null ? null : '${track.sourceId}:${track.id}';

/// The lyric panel powered by `flutter_lyric` 4.x Canvas rendering:
/// true word-by-word karaoke sweep, Apple Music / Aurora / Cascade / Moss / Cinema
/// presets, interlude countdown dots, distance depth blur, tap-to-seek, and
/// drag-to-seek hairline selection. Unsynchronized plain-text lyrics fall back
/// to a clean free-scrolling reader.
final class MusicLyricsPanel extends ConsumerStatefulWidget {
  const MusicLyricsPanel({super.key, this.transparent = false});

  /// Draws without the panel fill: the player's stage already carries the
  /// blurred cover, and a grey card over it dulled the whole mode.
  final bool transparent;

  @override
  ConsumerState<MusicLyricsPanel> createState() => MusicLyricsPanelState();
}

final class MusicLyricsPanelState extends ConsumerState<MusicLyricsPanel> {
  final fl.LyricController _lyricController = fl.LyricController();

  audio.LyricDocument? _document;
  String? _loadedTrackKey;
  int _loadedOffset = 0;
  int _loadedRevision = 0;
  int _loadGeneration = 0;

  /// Tracks which document + content-shaping settings were last loaded into
  /// [_lyricController] so style-only tweaks never reload the document.
  Object? _controllerDocSignature;

  /// The read's refusal, shown with a retry instead of a spinner that would
  /// never settle — the loader completes with an error when the lyric
  /// endpoint refuses.
  String? _failure;

  @override
  void dispose() {
    _loadGeneration++;
    _lyricController.dispose();
    super.dispose();
  }

  Future<void> _load(String trackKey) async {
    final generation = ++_loadGeneration;
    try {
      final document = await ref.read(musicPlayerProvider.notifier).loadLyric();
      if (!mounted || generation != _loadGeneration || trackKey != _loadedTrackKey) return;
      setState(() {
        _document = document;
        _failure = null;
        _controllerDocSignature = null;
      });
    } on Object catch (failure) {
      if (!mounted || generation != _loadGeneration || trackKey != _loadedTrackKey) return;
      setState(() => _failure = '$failure');
    }
  }

  void _syncControllerDocument(audio.LyricDocument? document, MusicLyricsSettings settings) {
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
    _lyricController
      ..loadDocument(flDoc)
      ..setPosition(ref.read(musicPlayerProvider).position);
  }

  Future<void> _seekToPosition(Duration position) async {
    final clamped = position.isNegative ? Duration.zero : position;
    await ref.read(musicPlayerProvider.notifier).seek(clamped);
    if (!mounted) return;
    _lyricController.setPosition(clamped);
    unawaited(_lyricController.resumeFollow());
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final isTv = ref.watch(adaptiveDeviceProvider.select((device) => device.isTv));

    // Only reload lyrics when track, viewer offset, or manual lyric override changes.
    final (trackKey, offset, revision) = ref.watch(
      musicPlayerProvider.select(
        (state) => (musicLyricTrackKey(state.track), state.lyricOffset.inMilliseconds, state.lyricRevision),
      ),
    );
    final settings = ref.watch(musicLyricsSettingsProvider);

    if (trackKey != _loadedTrackKey || offset != _loadedOffset || revision != _loadedRevision) {
      _loadedTrackKey = trackKey;
      _loadedOffset = offset;
      _loadedRevision = revision;
      _document = null;
      _failure = null;
      _controllerDocSignature = null;
      _lyricController.clear();
      if (trackKey != null) {
        unawaited(_load(trackKey));
      } else {
        _loadGeneration++;
      }
    }

    // Feed position ticks directly into LyricController without rebuilding this widget.
    ref.listen(musicPlayerProvider.select((state) => state.position), (_, next) {
      final loaded = _document;
      if (loaded == null || !loaded.isSynchronized || loaded.isEmpty) return;
      _lyricController.setPosition(next);
    });

    final document = _document;
    _syncControllerDocument(document, settings);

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

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        // No duration gate here: the outer build does not watch the player
        // state, so a bar built before the metadata arrived would stay gone
        // for the whole song. The inner Consumer hides itself while the
        // duration is still zero.
        if (settings.lyricProgress)
          Consumer(
            builder: (context, ref, _) {
              final (position, duration) = ref.watch(
                musicPlayerProvider.select((state) => (state.position, state.duration)),
              );
              if (duration <= Duration.zero) return const SizedBox.shrink();
              return DsProgressBar(
                value: (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0),
                semanticLabel: t.music.lyricProgress,
              );
            },
          ),
        Expanded(
          child: document == null
              ? _failure != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          spacing: DsSpace.s8,
                          children: [
                            Text(
                              // The concrete reason, like the comments tab's
                              // failure: "no lyrics" and "the network broke"
                              // must not wear one sentence. Capped so a long
                              // engine error cannot push the retry out.
                              t.music.lyricLoadFailed(error: _failure!),
                              textAlign: TextAlign.center,
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.caption.copyWith(color: colors.danger.text),
                            ),
                            DsButton(
                              variant: DsButtonVariant.secondary,
                              size: DsSize.sm,
                              onPressed: trackKey == null ? null : () => unawaited(_load(trackKey)),
                              child: Text(t.common.retry),
                            ),
                          ],
                        ),
                      )
                    : const Center(child: DsSpinner())
              : document.isEmpty
              ? Center(child: DsEmptyState(title: Text(t.music.lyricsEmpty)))
              : !document.isSynchronized
              ? _UnsyncedLyricReader(document: document, settings: settings)
              : RepaintBoundary(
                  child: fl.LyricView(
                    controller: _lyricController,
                    preset: preset,
                    onLineTap: (details) => unawaited(_seekToPosition(details.seekPosition)),
                  ),
                ),
        ),
      ],
    );

    if (widget.transparent) return body;
    return DsSurface(
      decoration: DsBoxDecoration(color: colors.control, borderRadius: BorderRadius.circular(theme.radii.card)),
      padding: const EdgeInsets.all(DsSpace.s12),
      child: body,
    );
  }
}

/// Clean free-scrolling reader for plain-text (unsynchronized) lyrics where
/// timestamps do not exist.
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
