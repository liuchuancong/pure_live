import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/lyric/desktop/music_desktop_lyric_settings.dart';
import 'package:pure_live/modules/music/lyric/settings/music_lyric_settings.dart';
import 'package:pure_live/modules/music/playback/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/modules/music/widgets/music_widgets.dart' show musicLyricOffsetLabel;
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/shared.dart' show LiveWindow;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'music_lyric_quick_settings.g.dart';

/// Cached host support for desktop lyrics via the platform transport's
/// `isSupported()` — one query per session, never throws on missing plugin.
@Riverpod(keepAlive: true)
Future<bool> musicDesktopLyricSupported(Ref ref) async {
  final transport = audio.MethodChannelDesktopLyricTransport();
  try {
    return await transport.isSupported();
  } on Object {
    return false;
  } finally {
    try {
      await transport.dispose();
    } on Object {
      // Disposal best-effort after the support answer is cached.
    }
  }
}

/// The ONE in-player lyric quick settings panel — every row reads/writes the
/// existing `music.lyric.*` and desktop-lyric providers (no parallel settings
/// popovers). Desktop lyric rows render only when `isSupported()` is true.
final class MusicLyricQuickSettings extends ConsumerWidget {
  const MusicLyricQuickSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final lyrics = ref.watch(musicLyricsSettingsProvider);
    final controller = ref.read(musicLyricsSettingsProvider.notifier);
    final desktop = ref.watch(musicDesktopLyricsSettingsProvider);
    final desktopSupported = ref.watch(musicDesktopLyricSupportedProvider).value ?? false;
    final scale = lyrics.lyricFontScale;
    final caption = theme.typography.caption.copyWith(color: colors.textMuted);

    Widget row(Widget leading, String title, Widget trailing, {bool stackControl = false}) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final stacked =
              stackControl &&
              (constraints.maxWidth < LiveWindow.table || AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21);
          if (!stacked) return DsListRow(leading: leading, title: Text(title), trailing: trailing);
          return DsListRow(
            leading: leading,
            title: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s8,
              children: [
                Text(title),
                Align(alignment: AlignmentDirectional.centerStart, child: trailing),
              ],
            ),
          );
        },
      );
    }

    return DsListSection(
      children: [
        row(
          const DsIcon(DsIcons.languages),
          t.music.lyricTranslation,
          DsSwitch(
            semanticLabel: t.music.lyricTranslation,
            value: lyrics.showTranslation,
            onChanged: (value) => unawaited(controller.setShowTranslation(value: value)),
          ),
        ),
        row(
          const DsIcon(DsIcons.audioLines),
          t.music.lyricRomanization,
          DsSwitch(
            semanticLabel: t.music.lyricRomanization,
            value: lyrics.showRomanization,
            onChanged: (value) => unawaited(controller.setShowRomanization(value: value)),
          ),
        ),
        row(
          const DsIcon(DsIcons.arrowUpDown),
          t.music.lyricSwapSecondary,
          DsSwitch(
            semanticLabel: t.music.lyricSwapSecondary,
            value: lyrics.swapLyricSecondary,
            onChanged: (value) => unawaited(controller.setSwapLyricSecondary(value: value)),
          ),
        ),
        row(
          const DsIcon(DsIcons.fontSize),
          t.music.lyricFontScale,
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s4,
            children: [
              DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: t.music.lyricFontSmaller,
                onPressed: scale <= 100 ? null : () => unawaited(controller.setLyricFontScale(scale - 10)),
                icon: const DsIcon(DsIcons.minus),
              ),
              Text('$scale%', style: theme.typography.numeric(caption)),
              DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: t.music.lyricFontLarger,
                onPressed: scale >= 200 ? null : () => unawaited(controller.setLyricFontScale(scale + 10)),
                icon: const DsIcon(DsIcons.plus),
              ),
              DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: t.music.lyricFontReset,
                onPressed: scale == 100 ? null : () => unawaited(controller.setLyricFontScale(100)),
                icon: const DsIcon(DsIcons.rotateCcw),
              ),
            ],
          ),
        ),
        row(
          const DsIcon(DsIcons.alignLeft),
          t.music.lyricAlignment,
          DsSegmentedControl<MusicLyricAlignment>(
            value: lyrics.lyricAlignment,
            semanticLabel: t.music.lyricAlignment,
            segments: [
              for (final alignment in MusicLyricAlignment.values)
                DsSegment(value: alignment, label: Text(alignment.label(t))),
            ],
            onChanged: (value) => unawaited(controller.setLyricAlignment(value)),
          ),
          stackControl: true,
        ),
        row(
          const DsIcon(DsIcons.sparkles),
          t.music.lyricStyle,
          DsSelect<MusicLyricStyle>(
            value: lyrics.lyricStyle,
            semanticLabel: t.music.lyricStyle,
            options: [for (final style in MusicLyricStyle.values) DsSelectOption(value: style, label: style.label(t))],
            onChanged: (value) {
              if (value != null) unawaited(controller.setLyricStyle(value));
            },
          ),
          stackControl: true,
        ),
        row(
          const DsIcon(DsIcons.eye),
          t.music.lyricBlur,
          DsSwitch(
            semanticLabel: t.music.lyricBlur,
            value: lyrics.lyricBlur,
            onChanged: (value) => unawaited(controller.setLyricBlur(value: value)),
          ),
        ),
        row(
          const DsIcon(DsIcons.clock),
          t.music.lyricOffset,
          Wrap(
            spacing: DsSpace.s4,
            runSpacing: DsSpace.s4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(musicLyricOffsetLabel(t, lyrics.lyricOffsetMs), style: caption),
              DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: '${t.music.lyricOffset} -100ms',
                onPressed: () => unawaited(controller.setLyricOffsetMs(lyrics.lyricOffsetMs - 100)),
                icon: const DsIcon(DsIcons.minus),
              ),
              DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: t.music.lyricOffsetReset,
                onPressed: lyrics.lyricOffsetMs == 0 ? null : () => unawaited(controller.setLyricOffsetMs(0)),
                icon: const DsIcon(DsIcons.rotateCcw),
              ),
              DsButton.icon(
                variant: DsButtonVariant.ghost,
                size: DsSize.sm,
                semanticLabel: '${t.music.lyricOffset} +100ms',
                onPressed: () => unawaited(controller.setLyricOffsetMs(lyrics.lyricOffsetMs + 100)),
                icon: const DsIcon(DsIcons.plus),
              ),
            ],
          ),
          stackControl: true,
        ),
        if (desktopSupported) ...[
          row(
            const DsIcon(DsIcons.monitor),
            t.music.desktopLyrics,
            DsSwitch(
              semanticLabel: t.music.desktopLyrics,
              value: desktop.desktopLyrics,
              onChanged: (_) => unawaited(_toggleDesktopLyrics(context, ref)),
            ),
          ),
          if (desktop.desktopLyrics)
            row(
              const DsIcon(DsIcons.lock),
              t.music.desktopLyricLock,
              DsSwitch(
                semanticLabel: t.music.desktopLyricLock,
                value: desktop.desktopLyricLocked,
                onChanged: (value) =>
                    unawaited(ref.read(musicPlayerProvider.notifier).setDesktopLyricLocked(locked: value)),
              ),
            ),
        ],
      ],
    );
  }
}

Future<void> _toggleDesktopLyrics(BuildContext context, WidgetRef ref) async {
  final t = context.t;
  final wasVisible = ref.read(musicDesktopLyricsSettingsProvider).desktopLyrics;
  final visible = await ref.read(musicPlayerProvider.notifier).toggleDesktopLyric();
  if (!context.mounted) return;
  showDsToast(
    context: context,
    title: visible
        ? t.music.desktopLyricsOn
        : wasVisible
        ? t.music.desktopLyricsOff
        : t.music.desktopLyricsUnavailable,
    status: visible || wasVisible ? DsStatus.success : DsStatus.warning,
  );
}
