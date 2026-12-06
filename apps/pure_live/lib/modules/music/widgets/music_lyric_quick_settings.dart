import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/controller/lyric/music_desktop_lyric_settings.dart';
import 'package:pure_live/modules/music/controller/lyric/music_lyric_settings.dart';
import 'package:pure_live/modules/music/controller/playback/music_playback.dart' show musicPlayerProvider;
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/shared.dart' show LiveWindow;

/// The lyric settings a listener reaches for while the song plays: what a line
/// carries beside the words, how large it reads, which style and depth blur
/// paint it, where it sits, and whether the words also go to the desktop
/// window. The bar raises this list; the offset, the secondary lines' order
/// and the word timing stay on the settings page.
final class MusicLyricQuickSettings extends ConsumerWidget {
  /// The list.
  const MusicLyricQuickSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final lyrics = ref.watch(musicLyricsSettingsProvider);
    final controller = ref.read(musicLyricsSettingsProvider.notifier);
    final desktop = ref.watch(musicDesktopLyricsSettingsProvider);
    final scale = lyrics.lyricFontScale;
    Widget row(Widget leading, String title, Widget trailing, {bool stackControl = false}) => LayoutBuilder(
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
            children: [Text(title), trailing],
          ),
        );
      },
    );
    return DsListSection(
      children: [
        row(
          const DsIcon(DsIcons.languages),
          t.music.lyricTranslation,
          DsSwitch(
            value: lyrics.showTranslation,
            onChanged: (value) => unawaited(controller.setShowTranslation(value: value)),
          ),
        ),
        row(
          const DsIcon(DsIcons.audioLines),
          t.music.lyricRomanization,
          DsSwitch(
            value: lyrics.showRomanization,
            onChanged: (value) => unawaited(controller.setShowRomanization(value: value)),
          ),
        ),
        // The size steps by ten, the range the settings row keeps (100–200%).
        row(
          const DsIcon(DsIcons.fontSize),
          t.music.lyricFontScale,
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s4,
            children: [
              DsTooltip(
                excludeFromSemantics: true,
                message: t.music.lyricFontSmaller,
                child: DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  semanticLabel: t.music.lyricFontSmaller,
                  onPressed: scale <= 100 ? null : () => unawaited(controller.setLyricFontScale(scale - 10)),
                  icon: const DsIcon(DsIcons.minus),
                ),
              ),
              Text(
                '$scale%',
                style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted)),
              ),
              DsTooltip(
                excludeFromSemantics: true,
                message: t.music.lyricFontLarger,
                child: DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  semanticLabel: t.music.lyricFontLarger,
                  onPressed: scale >= 200 ? null : () => unawaited(controller.setLyricFontScale(scale + 10)),
                  icon: const DsIcon(DsIcons.plus),
                ),
              ),
            ],
          ),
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
        ),
        row(
          const DsIcon(DsIcons.eye),
          t.music.lyricBlur,
          DsSwitch(
            value: lyrics.lyricBlur,
            onChanged: (value) => unawaited(controller.setLyricBlur(value: value)),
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
          const DsIcon(DsIcons.monitor),
          t.music.desktopLyrics,
          DsSwitch(value: desktop.desktopLyrics, onChanged: (_) => unawaited(_toggleDesktopLyrics(context, ref))),
        ),
        // The window's own lock, only while the window is up.
        if (desktop.desktopLyrics)
          row(
            const DsIcon(DsIcons.lock),
            t.music.desktopLyricLock,
            DsSwitch(
              value: desktop.desktopLyricLocked,
              onChanged: (value) =>
                  unawaited(ref.read(musicPlayerProvider.notifier).setDesktopLyricLocked(locked: value)),
            ),
          ),
      ],
    );
  }
}

/// Shows or hides the desktop lyric window and says which it did: the engine
/// answers whether the window is up, and a platform without one says so
/// instead of a switch that silently flips back.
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
