import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/app/app.dart' show RouteCaptionTail, routeCaptionTitle;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/layout/layout.dart' show AdaptiveLayoutScope;
import 'package:pure_live/shared/shared.dart' show LiveWindow, OnVideoColors;

/// The visual language the settings previews share with the wallpaper preview
/// page: a stage with a chip in its corner and round controls over it, under a
/// heading led by a tinted icon tile. A media sample's stage is black; one
/// that shows a card on the app's page takes the page's own colour.

/// A settings sample shown full-window, in the wallpaper preview page's frame:
/// the sample on its stage with the controls that shape it beside it, and on a
/// narrow window the same stage over the controls, which take the lower half
/// while they are open.
///
/// Only the frame lives here. Each preview brings its own sample and its own
/// controls, so the wallpaper, danmaku and room-card previews read as one
/// feature without sharing a subject.
/// The controls column's width on a wide window: wide enough for a
/// segmented control and a labelled slider row. The stage's Expanded takes
/// the rest, so the sample holds the larger half once the window has room
/// past ~1050px; right at the expanded threshold the split sits near even
/// and the stage still leads.
const double _kPreviewSettingsWidth = 500;

final class SettingsPreviewPage extends StatefulWidget {
  /// The page showing [stage] with [settings].
  const SettingsPreviewPage({
    required this.icon,
    required this.title,
    required this.stage,
    required this.settings,
    this.subtitle,
    this.footer,
    this.stageColor,
    this.barTrailing,
    super.key,
  });

  /// The icon tile in the sidebar's heading.
  final DsIconData icon;

  /// What the preview shows.
  final String title;

  /// The state beside the subject, e.g. the active preset.
  final String? subtitle;

  /// The sample, filling the stage. The caller draws its own chip and
  /// controls over it.
  final Widget stage;

  /// The controls that shape the sample, laid out as the settings pages lay
  /// their rows out.
  final Widget settings;

  /// The stage's backdrop; null keeps the black a media sample is judged
  /// against. A sample that stands on the app's own page — a card, say —
  /// passes the page's colour so it follows the theme instead of sitting on
  /// black in a light skin.
  final Color? stageColor;

  /// An action row under the controls on a wide window, or under the lower
  /// half's controls on a narrow one. Previews whose changes are instant leave
  /// it out.
  final Widget? footer;

  /// A control at the title bar's top-right, held before the narrow window's
  /// panel toggle — a whole-sample action such as restoring its defaults.
  final Widget? barTrailing;

  @override
  State<SettingsPreviewPage> createState() => _SettingsPreviewPageState();
}

final class _SettingsPreviewPageState extends State<SettingsPreviewPage> {
  /// On a narrow window the controls start folded away, so the sample opens
  /// full-height; opening them takes the lower half and lifts the sample.
  bool _settingsOpen = false;

  @override
  Widget build(BuildContext context) {
    // The frame follows the app's light or dark skin; the stage's backdrop is
    // the sample's own, because the sample — not the shell — owns it.
    final colors = DsTheme.colorsOf(context);
    final wide = LiveWindow.isExpanded(AdaptiveLayoutScope.of(context).area.size.width);
    return PopScope(
      // A folded-away panel answers the system back before the page does.
      canPop: wide || !_settingsOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _settingsOpen) setState(() => _settingsOpen = false);
      },
      child: ColoredBox(
        color: colors.canvas,
        child: SafeArea(child: wide ? _wide(context) : _narrow(context)),
      ),
    );
  }

  /// The sample on its stage: the same backdrop at any width, so a preview
  /// never inherits the shell's surface from the layout.
  Widget _stage() => ColoredBox(color: widget.stageColor ?? OnVideoColors.ground, child: widget.stage);

  /// The bar's back, answering exactly as the system gesture does: fold the
  /// narrow window's controls away first, then leave the preview.
  void _back(BuildContext context) {
    if (_settingsOpen) {
      setState(() => _settingsOpen = false);
      return;
    }
    Navigator.of(context).maybePop();
  }

  /// The narrow window's way into the controls, at the bar's right edge: a
  /// bare glyph like the bar's other controls, tinted with the accent while
  /// the panel stands open.
  Widget _panelToggle(BuildContext context) => DsTooltip(
    message: context.t.settings.backgroundPreviewSettingsTitle,
    // The tip reads as the verb's name and the button already says it.
    excludeFromSemantics: true,
    child: DsButton.icon(
      variant: DsButtonVariant.ghost,
      onPressed: () => setState(() => _settingsOpen = !_settingsOpen),
      icon: DsIcon(DsIcons.settings, color: _settingsOpen ? DsTheme.colorsOf(context).accent : null),
      semanticLabel: context.t.settings.backgroundPreviewSettingsTitle,
    ),
  );

  /// The title bar: the way back, the preview's icon and subject, and on a
  /// narrow window the control that folds the panel in and out.
  Widget _bar(BuildContext context, {required bool wide}) {
    return SettingsPreviewTitleBar(
      icon: widget.icon,
      title: widget.title,
      subtitle: widget.subtitle,
      onBack: () => _back(context),
      trailing: switch ((widget.barTrailing, wide)) {
        (null, true) => null,
        (final barTrailing?, true) => barTrailing,
        // A narrow bar keeps its panel toggle at the edge, after any action.
        (final barTrailing?, false) => Row(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s8,
          children: [barTrailing, _panelToggle(context)],
        ),
        (null, false) => _panelToggle(context),
      },
    );
  }

  Widget _wide(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    return Padding(
      padding: const EdgeInsets.all(DsSpace.s24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1400, maxHeight: 920),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colors.border),
              // A physical drop shade, not a theme role: the card floats the
              // same dark shadow over canvas in either theme.
              boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 56, offset: Offset(0, 28))],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Column(
                children: [
                  _bar(context, wide: true),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(DsSpace.s16),
                            child: ClipRRect(borderRadius: BorderRadius.circular(14), child: _stage()),
                          ),
                        ),
                        Container(
                          width: _kPreviewSettingsWidth,
                          decoration: BoxDecoration(
                            border: BorderDirectional(start: BorderSide(color: colors.border)),
                          ),
                          child: _controls(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The narrow layout: the title bar, the sample full-height with the
  /// controls folded away, and the controls over the lower half once opened.
  /// The sample keeps the upper half, so it moves up as the controls arrive.
  Widget _narrow(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _bar(context, wide: false),
          Expanded(child: _stage()),
          if (_settingsOpen)
            SizedBox(
              height: constraints.maxHeight * 0.5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: BorderDirectional(top: BorderSide(color: colors.border)),
                ),
                child: _controls(),
              ),
            ),
        ],
      ),
    );
  }

  /// The scrollable controls and the optional footer: the wide window's
  /// sidebar and the narrow window's lower half. The title bar carries the
  /// subject and the way back, so the panel starts with the rows themselves.
  Widget _controls() {
    final footer = widget.footer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            // The first section keeps its own outline clear of the bar:
            // with no top inset it reads as cut off the moment the viewer
            // scrolls even a few pixels.
            padding: const EdgeInsets.fromLTRB(DsSpace.s20, DsSpace.s12, DsSpace.s20, DsSpace.s8),
            child: widget.settings,
          ),
        ),
        if (footer != null) Padding(padding: const EdgeInsets.all(DsSpace.s20), child: footer),
      ],
    );
  }
}

/// The preview pages' title bar: the way back, the preview's icon and its
/// subject over a muted line, and an optional control at the row's end.
final class SettingsPreviewTitleBar extends StatelessWidget {
  /// The bar for [title].
  const SettingsPreviewTitleBar({
    required this.icon,
    required this.title,
    required this.onBack,
    this.subtitle,
    this.trailing,
    super.key,
  });

  /// The icon tile's glyph.
  final DsIconData icon;

  /// What the preview shows.
  final String title;

  /// The state beside the subject, e.g. the current size and speed.
  final String? subtitle;

  /// Leaves the preview; a preview that folds a panel away answers here too.
  final VoidCallback onBack;

  /// A control at the row's end, e.g. the narrow window's settings toggle.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    final subtitle = this.subtitle;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: BorderDirectional(bottom: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s12, DsSpace.s8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact =
                constraints.maxWidth < LiveWindow.toolbar || AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;
            final back = DsTooltip(
              message: t.common.back,
              // The tip reads as the verb's name and the button already
              // says it — no second thing to hear.
              excludeFromSemantics: true,
              child: DsButton.icon(
                variant: DsButtonVariant.ghost,
                onPressed: onBack,
                icon: const DsIcon(DsIcons.chevronLeft),
                semanticLabel: t.common.back,
              ),
            );
            final iconTile = Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: colors.accent.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(child: DsIcon(icon, size: 18, color: colors.accent)),
            );
            final heading = Expanded(
              child: routeCaptionTitle(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.bodyStrong.copyWith(color: colors.text),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.small.copyWith(color: colors.textSubtle),
                      ),
                  ],
                ),
              ),
            );
            if (!compact) {
              return Row(spacing: DsSpace.s8, children: [back, iconTile, heading, ?trailing, const RouteCaptionTail()]);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: DsSpace.s4,
              children: [
                Row(
                  spacing: DsSpace.s8,
                  children: [back, if (constraints.maxWidth >= 360) iconTile, heading, const RouteCaptionTail()],
                ),
                if (trailing != null) Align(alignment: AlignmentDirectional.centerEnd, child: trailing),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A chip over a stage: the pixel size, a video's kind, a setting's value.
final class SettingsPreviewChip extends StatelessWidget {
  /// The chip showing [label].
  const SettingsPreviewChip({required this.label, super.key});

  /// What the chip says.
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        // The sample chip's soft fill: the feed-cover mark token, the same
        // strength the simulated overlay chip carries on the artwork.
        color: OnVideoColors.coverMark,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: OnVideoColors.chipFill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s4),
        child: Text(label, style: theme.typography.caption.copyWith(color: OnVideoColors.foreground)),
      ),
    );
  }
}

/// A round control floating over a stage or its strip.
final class SettingsPreviewCircleButton extends StatelessWidget {
  /// The control.
  const SettingsPreviewCircleButton({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.size = 36,
    this.selected = false,
    this.onSurface = false,
    super.key,
  });

  /// The glyph.
  final DsIconData icon;

  /// What the control does, for screen readers.
  final String semanticLabel;

  /// Fired on tap; null draws the control out of reach.
  final VoidCallback? onPressed;

  /// The circle's diameter.
  final double size;

  /// Whether this is one of a set's active choice: the circle fills with
  /// white and the glyph turns dark, so a toggle reads at a glance.
  final bool selected;

  /// Whether the circle sits on the page's own surface — a strip under the
  /// stage — instead of floating over media. It then takes the theme's
  /// control fill, border and text, so a strip in either skin reads as part
  /// of it rather than a grey disc.
  final bool onSurface;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final Color background;
    final Color border;
    final Color glyph;
    if (onSurface) {
      background = selected ? colors.accent : colors.control;
      border = selected ? colors.accent : colors.border;
      glyph = selected
          ? colors.onAccent
          : onPressed == null
          ? colors.textSubtle
          : colors.text;
    } else {
      background = selected ? OnVideoColors.inkMuted : OnVideoColors.dimLight;
      border = selected ? OnVideoColors.foreground : OnVideoColors.edge;
      glyph = selected
          ? OnVideoColors.ground
          : onPressed == null
          // Over the picture the muted ink is a surface token — invisible on
          // the scrim in the light theme. The picture's own dim ink stands in.
          ? OnVideoColors.iconDim
          : OnVideoColors.foreground;
    }
    // The label is more than the screen reader's name: these circles are
    // real controls (a strip's replay, a layout toggle, the wallpaper
    // pager), and an icon-only button owes a hover name like any other.
    return DsTooltip(
      message: semanticLabel,
      // The tip reads as the verb's name and the pressable already says
      // it — no second thing to hear.
      excludeFromSemantics: true,
      child: DsPressable(
        semanticLabel: semanticLabel,
        onPressed: onPressed,
        builder: (context, states, _) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            // The stage's chrome sits over media, so the pointer's answer is the
            // theme's hover wash blended onto its own fill rather than a swap:
            // the button stays legible on a bright or a dark frame alike.
            // Focus lights the same wash — the pressable draws nothing of its
            // own, and a keyboard or remote landing here would otherwise be
            // invisible.
            color:
                states.contains(WidgetState.hovered) ||
                    states.contains(WidgetState.pressed) ||
                    states.contains(WidgetState.focused)
                ? Color.alphaBlend(colors.hover, background)
                : background,
            border: Border.all(color: border),
          ),
          child: Center(
            child: DsIcon(icon, size: size * 0.45, color: glyph),
          ),
        ),
      ),
    );
  }
}

/// The gradient bar along a stage's bottom edge, where its controls float.
final class SettingsPreviewBar extends StatelessWidget {
  /// The bar holding [children].
  const SettingsPreviewBar({required this.children, super.key});

  /// The controls and labels, laid out in a row.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(gradient: OnVideoColors.shade(edge: VerticalDirection.down)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s24, DsSpace.s12, DsSpace.s8),
        child: Row(spacing: DsSpace.s4, children: children),
      ),
    );
  }
}
