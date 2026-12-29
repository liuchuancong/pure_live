import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/player/control_bar/player_bar_tier.dart' show PlayerBarButton, PlayerBarTier;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';

/// One frosted chip over the picture: uses a crisp, high-contrast translucent
/// surface with a subtle glass hairline instead of a per-frame `BackdropFilter`
/// blur over 60 fps video and danmaku, avoiding expensive offscreen `saveLayer`
/// compositing passes on every video frame.
///
/// The glass is read, not simulated with a blur: a top edge that catches light
/// (the brighter top border), a fill that lifts toward its light (the faint
/// top-down wash over the dark ground) and one soft drop that lifts the chip
/// off the picture. Three cheap paints, no filter passes.
final class PlayerGlassPill extends StatelessWidget {
  /// The pill's contents.
  const PlayerGlassPill({required this.child, this.radius, super.key});

  /// What the pill holds, usually a row of icon buttons or badges.
  final Widget child;

  /// The glass box's corner rule; the classic capsule when null. A host
  /// whose content grows past one line — the immersive capsule's unfolded
  /// facts — rounds smaller, so the corners stop cutting its words.
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final corners = BorderRadius.circular(radius ?? DsRadii.pill);
    return Container(
      decoration: BoxDecoration(
        color: OnVideoColors.ground.withValues(alpha: 0.72),
        borderRadius: corners,
        border: Border.all(color: OnVideoColors.foreground.withValues(alpha: 0.14)),
        boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 16, offset: Offset(0, 4))],
      ),
      child: ClipRRect(
        borderRadius: corners,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [OnVideoColors.foreground.withValues(alpha: 0.08), OnVideoColors.foreground.withValues(alpha: 0)],
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// The edge square's own plate — the live room's `RoomOverlaySquareButton`
/// recipe in one place: a neutral scrim plate with a hairline, the square's
/// own corners and a soft drop; the hot states are white washes, and a
/// selected square turns white, for a black glyph to sit on.
BoxDecoration playerOverlaySquarePlate({
  required double size,
  bool selected = false,
  bool hot = false,
  bool pressed = false,
}) {
  return BoxDecoration(
    color: selected
        ? OnVideoColors.foreground
        : hot
        ? (pressed ? OnVideoColors.inkPressed : const Color(0x33FFFFFF))
        : OnVideoColors.dimLight,
    borderRadius: BorderRadius.circular(size * 0.28),
    border: Border.all(color: selected ? OnVideoColors.clear : const Color(0x29FFFFFF)),
    boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 14, offset: Offset(0, 4))],
  );
}

/// One square floating control over the picture — the live room's own edge
/// square (`RoomOverlaySquareButton`), carried to the replay pages so the
/// capture-and-lock column reads the same on every player: a neutral scrim
/// plate with a hairline, the square's own corners and a soft drop; the hot
/// states are white washes, and a selected square turns white with a black
/// glyph (the lock, taken).
final class PlayerOverlaySquareButton extends StatelessWidget {
  const PlayerOverlaySquareButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected = false,
    this.size = 36,
    this.iconSize = 20,
    this.tooltipSide = DsSide.start,
    super.key,
  });

  final DsIconData icon;

  /// The word a screen reader reads and the tooltip says.
  final String label;

  final VoidCallback? onPressed;

  /// A lit state that holds without the pointer — the lock taken.
  final bool selected;

  final double size;
  final double iconSize;

  /// Where the tooltip opens: toward the picture's middle for an edge square
  /// (the default), wherever a host's corner needs it.
  final DsSide tooltipSide;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final corners = BorderRadius.circular(size * 0.28);
    final button = SizedBox(
      width: size,
      height: size,
      child: DsPressable(
        semanticLabel: label,
        selected: selected,
        onPressed: onPressed,
        builder: (context, states, _) {
          final hovered = states.contains(WidgetState.hovered);
          final pressed = states.contains(WidgetState.pressed);
          final focused = states.contains(WidgetState.focused);
          final hot = enabled && (hovered || focused);
          final glyph = !enabled
              ? OnVideoColors.iconDim
              : selected
              ? const Color(0xFF000000)
              : OnVideoColors.foreground;
          return Container(
            decoration: playerOverlaySquarePlate(size: size, selected: selected, hot: hot, pressed: pressed),
            foregroundDecoration: focused
                ? BoxDecoration(
                    border: Border.all(color: OnVideoColors.foreground, width: 1.5),
                    borderRadius: corners,
                  )
                : null,
            child: Center(
              child: DsIcon(icon, size: iconSize, color: glyph),
            ),
          );
        },
      ),
    );
    return DsTooltip(message: label, side: tooltipSide, excludeFromSemantics: true, child: button);
  }
}

/// The edge square's plate around a control another widget already draws —
/// the live room's top-right verbs are these squares. A strip verb built as a
/// `PlayerBarButton` (a bundled svg glyph, a latched tint, a tooltip of its
/// own) takes the square's own box without being rebuilt: the plate sits
/// behind it, and the control keeps its hover, its focus and its state. The
/// plate never takes the selected white itself — a latched verb says so with
/// its own white wash and glyph, which white would swallow.
final class PlayerOverlaySquareFrame extends StatelessWidget {
  const PlayerOverlaySquareFrame({required this.child, this.size = 34, super.key});

  /// The control on the plate.
  final Widget child;

  /// The plate's side — the room's own top squares are 34, its edge ones 36.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: playerOverlaySquarePlate(size: size),
      child: child,
    );
  }
}

/// Keeps a player's mounted overlay layer out of the pointer, semantics and
/// focus trees while it is hidden. Hosts that keep a bar mounted preserve its
/// state; the invisible controls can no longer be tapped, announced or reached
/// with Tab or a remote. The hide itself answers in place: the layer drifts
/// a step toward [slideFrom] and fades, so chrome leaving the picture reads
/// as chrome and not as a frame dropped.
final class PlayerOverlayVisibility extends StatelessWidget {
  /// Shows or hides [child] without unmounting it.
  const PlayerOverlayVisibility({required this.visible, required this.child, this.slideFrom = Offset.zero, super.key});

  /// Whether the layer participates in interaction and accessibility.
  final bool visible;

  /// The overlay layer, usually a bar and its seek line.
  final Widget child;

  /// Where the hidden layer drifts toward, as a fraction of its size — a
  /// bottom bar's `(0, 0.08)` sinks, a top strip's `(0, -0.08)` lifts.
  final Offset slideFrom;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return AnimatedSlide(
      offset: visible ? Offset.zero : slideFrom,
      duration: theme.motion.toneDuration,
      curve: theme.motion.toneCurve,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: theme.motion.toneDuration,
        curve: theme.motion.toneCurve,
        child: IgnorePointer(
          ignoring: !visible,
          child: ExcludeSemantics(
            excluding: !visible,
            child: ExcludeFocus(excluding: !visible, child: child),
          ),
        ),
      ),
    );
  }
}

/// The chrome's entrance: a fresh mount slides a short way to its place and
/// fades in, so a bar returning to the picture arrives instead of popping.
/// The leave is the unmount itself, which stays instant — a leaving veil
/// would hold the picture's frames back.
final class PlayerChromeReveal extends StatelessWidget {
  /// Reveals [child] with [shift] pixels of travel toward its place.
  const PlayerChromeReveal({required this.child, this.shift = 12, super.key});

  /// The chrome layer, usually the bar or the strip the page mounts while
  /// the controls are up.
  final Widget child;

  /// The pixels the child starts away from its place: positive arrives from
  /// below (a bottom bar rising), negative from above (a strip settling).
  final double shift;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: theme.motion.toneDuration,
      curve: theme.motion.toneCurve,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, shift * (1 - t)), child: child),
      ),
      child: child,
    );
  }
}

/// The replay pages' top-left head: one radius-10 glass capsule holding the
/// way back and the title — the room's own capsule language, so a video
/// page's top-left reads as one piece instead of a loose arrow beside loose
/// words. The back control follows the shared bar's footprint and focus rules.
final class PlayerCapsuleHead extends StatelessWidget {
  /// The head naming [title]; [onBack] null leaves the arrow out.
  const PlayerCapsuleHead({required this.title, this.onBack, this.onTitleTap, super.key});

  /// The words the capsule names; null leaves only the navigation control.
  final String? title;

  /// Leaves the page; null draws no arrow.
  final VoidCallback? onBack;

  /// What tapping the title does; null leaves it a label — the live room's
  /// caption opens its details, a page with no details sheet to open passes
  /// nothing. The press carries no ink of its own: the capsule is the
  /// surface, and the title is the caption's whole point.
  final VoidCallback? onTitleTap;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: PlayerGlassPill(
        radius: 10,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s4, DsSpace.s3, DsSpace.s4, DsSpace.s3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s4,
            children: [
              if (onBack != null)
                PlayerBarButton(
                  icon: DsIcons.arrowLeft,
                  label: context.t.common.back,
                  size: PlayerBarTier.controlFootprint(context),
                  onPressed: onBack,
                ),
              if (title case final title?)
                Flexible(
                  child: onTitleTap == null
                      ? Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption.copyWith(
                            color: OnVideoColors.foreground,
                            fontWeight: FontWeight.w600,
                          ),
                        )
                      // No label: the title text is the caption's whole point
                      // and merges into the press (the room title caption's
                      // rule).
                      : DsPressable(
                          onPressed: onTitleTap,
                          builder: (context, _, _) => Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.caption.copyWith(
                              color: OnVideoColors.foreground,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The line left at the picture's bottom edge while the bar is away.
///
/// A seekable picture shows how far it has played; a live one has no end to
/// draw against, so [position] and [duration] stay null and the line is the
/// live edge alone. The strip is taller than the line it draws, so the
/// pointer finds it without aiming, and resting on it wakes the full bar —
/// the line itself thickening under the pointer first, so the strip answers
/// before the bar arrives.
final class PlayerIdleProgress extends StatefulWidget {
  /// The idle line; [onWake] brings the bar back.
  const PlayerIdleProgress({required this.onWake, this.position, this.duration, super.key});

  /// How far the picture has played; null for a live stream.
  final Duration? position;

  /// The picture's whole length; null for a live stream.
  final Duration? duration;

  /// Wakes the bar the line belongs to.
  final VoidCallback onWake;

  @override
  State<PlayerIdleProgress> createState() => _PlayerIdleProgressState();
}

final class _PlayerIdleProgressState extends State<PlayerIdleProgress> {
  bool _handOn = false;

  @override
  Widget build(BuildContext context) {
    final total = widget.duration?.inMilliseconds ?? 0;
    final played = total <= 0 ? null : ((widget.position?.inMilliseconds ?? 0) / total).clamp(0.0, 1.0);
    final on = _handOn;
    final height = on ? 6.0 : 3.0;
    final track = Container(height: height, color: OnVideoColors.track);
    final fill = Container(height: height, color: OnVideoColors.foreground);
    return ExcludeSemantics(
      // A wake strip is a pointer's door, not a control.
      child: MouseRegion(
        onHover: (_) => widget.onWake(),
        onEnter: (_) => setState(() => _handOn = true),
        onExit: (_) => setState(() => _handOn = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onWake,
          child: SizedBox(
            height: 14,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: SizedBox(
                height: height,
                width: double.infinity,
                child: played == null
                    ? track
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          track,
                          FractionallySizedBox(
                            alignment: AlignmentDirectional.centerStart,
                            widthFactor: played,
                            child: fill,
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The panel a picker drops over the picture: a dark glass card with the
/// catalogue's name and its rows, the tick on the one in force.
///
/// It is the one popup language of the app's players: the live room's strip
/// and the video page's bar both hang the same card under their control, so
/// "choose a rendition" reads the same wherever it is offered.
final class PlayerOverlayPanel extends StatelessWidget {
  /// A panel titled [title] holding [children], usually [PlayerPanelOption]s.
  const PlayerOverlayPanel({required this.title, required this.children, this.width = 220, super.key});

  /// The catalogue's name, e.g. "清晰度".
  final String title;

  /// The panel's rows.
  final List<Widget> children;

  /// The card's width; a line's catalogue gets a little more for its detail.
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    // A card wider than the picture it hangs over loses its start edge to
    // the picture's own rounded clip, so the host's measure wins over the
    // card's ideal where the two disagree.
    return LayoutBuilder(
      builder: (context, constraints) {
        final effective = constraints.maxWidth < width ? constraints.maxWidth : width;
        return Container(
          width: effective,
          padding: const EdgeInsets.symmetric(vertical: DsSpace.s6),
          decoration: BoxDecoration(
            color: OnVideoColors.menuPlate,
            borderRadius: BorderRadius.circular(theme.radii.card),
            border: Border.all(color: OnVideoColors.inkHover),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s4, DsSpace.s12, DsSpace.s6),
                child: Text(
                  title,
                  style: theme.typography.caption.copyWith(color: OnVideoColors.inkSubtle, fontWeight: FontWeight.w600),
                ),
              ),
              // A long catalogue — a multi-part upload's parts — scrolls
              // inside the card instead of growing it past the picture.
              Flexible(
                child: SingleChildScrollView(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// One row of a picker panel: the choice, an optional second line, and the
/// tick when it is the one in force.
final class PlayerPanelOption extends StatelessWidget {
  /// A row choosing [label], marked [selected] and fired by [onPressed].
  const PlayerPanelOption({
    required this.label,
    required this.selected,
    required this.onPressed,
    this.detail,
    super.key,
  });

  /// The choice's name.
  final String label;

  /// A muted second line, e.g. what a line's container and codec are.
  final String? detail;

  /// Whether this is the choice in force.
  final bool selected;

  /// What choosing it does; null disables an unavailable choice.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return DsPressable(
      semanticLabel: detail == null || detail!.isEmpty ? label : '$label, $detail',
      selected: selected,
      onPressed: onPressed,
      builder: (context, states, _) {
        final focused = states.contains(WidgetState.focused);
        final active = states.contains(WidgetState.hovered) || focused;
        final disabled = states.contains(WidgetState.disabled);
        return Container(
          // The plate under this row is near-black; the bar's 14% hover step
          // disappears on it, so the row answers with its own 20% wash.
          color: active ? OnVideoColors.foreground.withValues(alpha: 0.20) : null,
          foregroundDecoration: focused
              ? BoxDecoration(border: Border.all(color: OnVideoColors.foreground, width: 2))
              : null,
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s6),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 1,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(
                        color: disabled
                            ? OnVideoColors.inkSubtle
                            : selected
                            ? OnVideoColors.foreground
                            : OnVideoColors.inkMuted,
                        fontWeight: selected ? FontWeight.w600 : null,
                      ),
                    ),
                    if (detail case final detail?)
                      Text(
                        detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(color: OnVideoColors.inkSubtle),
                      ),
                  ],
                ),
              ),
              if (selected)
                DsIcon(DsIcons.check, size: 14, color: disabled ? OnVideoColors.inkSubtle : OnVideoColors.foreground),
            ],
          ),
        );
      },
    );
  }
}

/// The mark a numbered tile carries beside its number: nothing, a tick for
/// what is finished, the play glyph for where the viewer stopped part-way.
enum PlayerPanelTileMark {
  /// No mark.
  none,

  /// Finished: a tick.
  watched,

  /// Stopped part-way: the play glyph.
  resume,
}

/// One numbered tile of a picker panel — the grid a catalogue with no names
/// of its own is read by: a short drama's episodes, a recording's parts. It
/// is lit white while it is the one playing, ticked once it is finished, and
/// marked with a play glyph where the viewer stopped part-way; the one
/// playing carries no mark, the light saying it.
final class PlayerPanelTile extends StatelessWidget {
  /// The tile for one numbered entry.
  const PlayerPanelTile({
    required this.label,
    required this.selected,
    required this.onPressed,
    this.mark = PlayerPanelTileMark.none,
    this.semanticLabel,
    super.key,
  });

  /// The number on the tile.
  final String label;

  /// Whether this is the one playing.
  final bool selected;

  /// Opens the entry; the caller closes the panel first.
  final VoidCallback onPressed;

  /// What the viewer has done with the entry, where it is not the one
  /// playing.
  final PlayerPanelTileMark mark;

  /// What a screen reader announces; [label] alone where null — a part has
  /// no other name, an episode may have a title the tile does not draw.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final height = theme.sizes.xs;
    final mark = selected ? PlayerPanelTileMark.none : this.mark;
    return DsPressable(
      semanticLabel: semanticLabel ?? label,
      selected: selected,
      onPressed: onPressed,
      builder: (context, states, _) {
        final focused = states.contains(WidgetState.focused);
        final lit = states.contains(WidgetState.hovered) || focused;
        // The dark the card itself is cut from, for the words on a lit tile —
        // the menu plate's own value held opaque.
        final ink = selected
            ? OnVideoColors.menuPlate.withValues(alpha: 1)
            : mark == PlayerPanelTileMark.watched
            ? OnVideoColors.inkSubtle
            : OnVideoColors.inkMuted;
        return Container(
          constraints: BoxConstraints(minHeight: height, minWidth: height + 20),
          alignment: Alignment.center,
          decoration: DsBoxDecoration(
            color: selected
                ? OnVideoColors.foreground
                : lit
                ? OnVideoColors.inkHover
                : OnVideoColors.chipFill,
            borderRadius: theme.radii.controlCorners(null, height),
          ),
          foregroundDecoration: focused
              ? BoxDecoration(
                  border: Border.all(color: selected ? OnVideoColors.ground : OnVideoColors.foreground, width: 2),
                  borderRadius: theme.radii.controlCorners(null, height),
                )
              : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 2,
            children: [
              if (mark == PlayerPanelTileMark.resume)
                DsIcon(DsIcons.play, size: 10, color: ink)
              else if (mark == PlayerPanelTileMark.watched)
                DsIcon(DsIcons.check, size: 10, color: ink),
              Text(
                label,
                style: theme.typography.numeric(
                  theme.typography.caption.copyWith(color: ink, fontWeight: selected ? FontWeight.w600 : null),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// One small ink control inside a picker panel. The panels' rows are
/// [PlayerPanelOption]s and their tiles are numbered boxes; a range button —
/// one page of a long catalogue — is neither, but it carries the same
/// white-on-dark the card is drawn in.
final class PlayerPanelChip extends StatelessWidget {
  /// The chip for one range.
  const PlayerPanelChip({required this.label, required this.selected, required this.onPressed, super.key});

  /// The range's words.
  final String label;

  /// Whether this is the page the grid is showing.
  final bool selected;

  /// Shows the range's page.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return DsPressable(
      semanticLabel: label,
      selected: selected,
      onPressed: onPressed,
      builder: (context, states, _) {
        final focused = states.contains(WidgetState.focused);
        final hovered = states.contains(WidgetState.hovered) || focused;
        return Container(
          constraints: BoxConstraints(minHeight: theme.sizes.xs),
          padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, 0, DsSpace.s8, 0),
          alignment: Alignment.center,
          decoration: DsBoxDecoration(
            // Hover sits one step under the selected ink: the current page
            // must stay tellable from the one under the pointer, so the
            // option row's own hover token would read as "selected" here.
            color: selected
                ? OnVideoColors.inkHover
                : hovered
                ? OnVideoColors.chipFill
                : null,
            borderRadius: theme.radii.controlCorners(null, theme.sizes.xs),
          ),
          foregroundDecoration: focused
              ? BoxDecoration(
                  border: Border.all(color: OnVideoColors.foreground, width: 2),
                  borderRadius: theme.radii.controlCorners(null, theme.sizes.xs),
                )
              : null,
          child: Text(
            label,
            style: theme.typography.numeric(
              theme.typography.caption.copyWith(
                color: selected ? OnVideoColors.foreground : OnVideoColors.inkSubtle,
                fontWeight: selected ? FontWeight.w600 : null,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The numbered grid of a picker panel: the catalogue's [PlayerPanelTile]s
/// wrapped inside the card's inset, five to a row at the width a grid's
/// panel is drawn (300), and — over them — the row of [ranges] that pages
/// through a catalogue too long for one page. Empty [ranges] draws the tiles
/// alone.
///
/// It is the one child a numbered catalogue hands [PlayerOverlayPanel]: the
/// panel's own list is a column of rows, and a grid is laid out from the
/// width the card gives it.
final class PlayerPanelGrid extends StatelessWidget {
  /// Lays one page of [tiles] out under its [ranges].
  const PlayerPanelGrid({required this.tiles, this.ranges = const [], super.key});

  /// One page of the catalogue's tiles, in order.
  final List<Widget> tiles;

  /// The catalogue's pages as chips; a page is [PlayerPanelChip].
  final List<Widget> ranges;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ranges.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, 0, DsSpace.s12, DsSpace.s8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(spacing: DsSpace.s6, children: ranges),
            ),
          ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, 0, DsSpace.s12, DsSpace.s6),
          child: Wrap(spacing: DsSpace.s6, runSpacing: DsSpace.s6, children: tiles),
        ),
      ],
    );
  }
}

/// One measure inside a picker panel: the figure's name at the line's start,
/// its value at its end, and the slider under them — the form a setting that
/// is a measure takes over the picture, a comment's size or speed, where the
/// theme's own row would draw in the app's ink on the card's dark. The slider
/// speaks in the accent ink; a host whose chrome settles away wakes it inside
/// [onChanged].
final class PlayerPanelSlider extends StatelessWidget {
  /// The slider for one measure.
  const PlayerPanelSlider({
    required this.label,
    required this.value,
    required this.current,
    required this.min,
    required this.max,
    required this.onChanged,
    this.divisions,
    this.formatter,
    this.dark = true,
    super.key,
  });

  /// The measure's name, read by the eye and announced to a screen reader.
  final String label;

  /// The current value in words.
  final String value;

  /// The measure itself.
  final double current;

  /// The least it can be.
  final double min;

  /// The most it can be.
  final double max;

  /// How many steps it takes between them; null slides freely.
  final int? divisions;

  /// The value's words for a screen reader.
  final String Function(double)? formatter;

  /// A new value, as the thumb moves.
  final ValueChanged<double> onChanged;

  /// Whether the seat is the player's dark plate — white inks and the
  /// dark-ground slider, the overlays' own reading. False reads the app
  /// theme's own slider and inks: a panel that stands on the page's light
  /// ground (the windowed rail's seat) instead of over the picture.
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final muted = dark ? OnVideoColors.inkMuted : theme.colors.textMuted;
    final ink = dark ? OnVideoColors.foreground : theme.colors.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s4,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.caption.copyWith(color: muted),
              ),
            ),
            const SizedBox(width: DsSpace.s8),
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.caption.copyWith(color: ink),
              ),
            ),
          ],
        ),
        DsSlider(
          value: current,
          min: min,
          max: max,
          divisions: divisions,
          semanticLabel: label,
          semanticFormatter: formatter,
          // The dark plate's own grounds; null gives the light seat the
          // theme's own slider, which already reads on it.
          style: dark
              ? const DsSliderStyle(
                  trackColor: OnVideoColors.inkHover,
                  fillColor: OnVideoColors.foreground,
                  thumbColor: OnVideoColors.foreground,
                  tickColor: OnVideoColors.inkMuted,
                  tickFilledColor: OnVideoColors.foreground,
                )
              : null,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// Where a picker's catalogue hangs relative to the picture's edge.
enum PlayerPanelSide {
  /// Above its button, and above the bar the button sits in.
  above,

  /// Below its button — a strip that runs along the top of the picture.
  below,
}

/// The width of a bar's choice card — a list of options with one lit: the
/// quality, the stream's line or aspect, the sleep timer. One measure for
/// every player's card; the pages used to write the number out by hand.
const double kPlayerPanelChoiceWidth = 220;

/// The speed card's width: a short word to a row, and nothing beside it.
const double kPlayerPanelSpeedWidth = 180;

/// A catalogue placed against the picker that opened it.
///
/// The player pages used to pin the card to the picture's end edge, so a menu
/// opened from the middle of the bar appeared several buttons away from its
/// own control and read as belonging to a neighbour. This measures the trigger
/// (and, when [barKey] names one, the bar it sits in), centres the card over
/// the trigger, and keeps it inside the picture.
///
/// With a [barKey] the host is a layer of the player's own stack and hangs
/// above the bar (or below it); without one it is an inline child of a column
/// — the live room's top strip — and only moves the card horizontally, which
/// is the placement a strip with no room above it can offer.
final class PlayerPanelHost extends StatefulWidget {
  /// Places [child] over the picker behind [anchorKey].
  const PlayerPanelHost({
    required this.anchorKey,
    required this.width,
    required this.child,
    this.barKey,
    this.side = PlayerPanelSide.above,
    this.hugTrigger = false,
    this.inset = DsSpace.s8,
    this.gap = DsSpace.s4,
    super.key,
  });

  /// The picker button that opened the catalogue.
  final GlobalKey anchorKey;

  /// The bar the picker sits in; null places the card inline instead.
  final GlobalKey? barKey;

  /// Hangs the card on the trigger's own top rather than on the bar's — for
  /// a picker whose bar draws rows above its button, so the card sits on the
  /// control that opened it instead of floating a row higher.
  final bool hugTrigger;

  /// The card's ideal width; the picture's own measure wins when it is
  /// narrower.
  final double width;

  /// The catalogue itself.
  final Widget child;

  /// Which side of the button the card goes to.
  final PlayerPanelSide side;

  /// The least distance the card keeps from the picture's edges.
  final double inset;

  /// The distance between the card and its button or bar.
  final double gap;

  @override
  State<PlayerPanelHost> createState() => _PlayerPanelHostState();
}

final class _PlayerPanelHostState extends State<PlayerPanelHost> {
  Rect? _anchor;
  Rect? _bar;
  bool _measureScheduled = false;

  bool get _inline => widget.barKey == null;

  @override
  void initState() {
    super.initState();
    _scheduleMeasure();
  }

  @override
  void didUpdateWidget(covariant PlayerPanelHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.anchorKey != widget.anchorKey || oldWidget.barKey != widget.barKey) {
      // The card moved to another picker: the old box says nothing about this
      // one, and a stale placement would flash it over the button just left.
      _anchor = null;
      _bar = null;
    }
    _scheduleMeasure();
  }

  /// Measures after the frame that laid the picker out. Until then the host
  /// draws nothing, which is one frame the viewer never notices.
  void _scheduleMeasure() {
    if (_measureScheduled) return;
    _measureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureScheduled = false;
      if (!mounted) return;
      _measure();
    });
  }

  void _measure() {
    final self = context.findRenderObject();
    if (self is! RenderBox || !self.hasSize) return;
    final anchor = _rectOf(widget.anchorKey, self);
    if (anchor == null) {
      // The picker is not laid out yet (an inserted bar): ask again next
      // frame rather than guessing a position.
      _scheduleMeasure();
      return;
    }
    final bar = widget.barKey == null ? null : _rectOf(widget.barKey!, self);
    if (anchor == _anchor && bar == _bar) return;
    setState(() {
      _anchor = anchor;
      _bar = bar;
    });
  }

  static Rect? _rectOf(GlobalKey key, RenderBox self) {
    final box = key.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    // The picker is a sibling of this layer, not a descendant: measure both
    // in the root's coordinates and subtract, rather than naming an ancestor
    // the render tree does not have.
    return (box.localToGlobal(Offset.zero) - self.localToGlobal(Offset.zero)) & box.size;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // A resize moves the picker without moving this layer's state, so the
        // measurement follows the layout.
        _scheduleMeasure();
        final anchor = _anchor;
        final available = constraints.maxWidth;
        final width = math.min(widget.width, math.max(0, available - 2 * widget.inset).toDouble());
        if (anchor == null || width <= 0) return const SizedBox.shrink();
        final left = (anchor.center.dx - width / 2)
            .clamp(widget.inset, math.max(widget.inset, available - width - widget.inset))
            .toDouble();
        if (_inline) {
          return Padding(
            padding: EdgeInsetsDirectional.only(start: left),
            child: SizedBox(
              width: width,
              child: _PanelEnter(up: widget.side == PlayerPanelSide.above, child: widget.child),
            ),
          );
        }
        final height = constraints.maxHeight;
        final barTop = widget.hugTrigger ? anchor.top : _bar?.top ?? anchor.top;
        final top = widget.side == PlayerPanelSide.below ? anchor.bottom + widget.gap : null;
        final bottom = widget.side == PlayerPanelSide.above ? height - barTop + widget.gap : null;
        final room = widget.side == PlayerPanelSide.above
            ? height - (bottom ?? 0) - widget.inset
            : height - (top ?? 0) - widget.inset;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: left,
              top: top,
              bottom: bottom,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: width, maxHeight: math.max(0, room).toDouble()),
                child: SizedBox(
                  width: width,
                  child: _PanelEnter(up: widget.side == PlayerPanelSide.above, child: widget.child),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The catalogue's entrance: the card fades in and grows a hair out of the
/// control that opened it — a menu arriving under the button, not a
/// rectangle appearing over the picture. A fresh mount plays it once; the
/// leave is the host unmounting, which stays instant.
final class _PanelEnter extends StatelessWidget {
  const _PanelEnter({required this.child, required this.up});

  /// The card.
  final Widget child;

  /// Whether the card hangs above its trigger — a card growing out of the
  /// button above it scales from its bottom edge, one below from its top.
  final bool up;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: theme.motion.moveDuration,
      curve: theme.motion.moveCurve,
      builder: (context, t, child) => Opacity(
        // The move spring overshoots past one on purpose — the scale's hair
        // of growth rides that bounce — but the fade may not: Opacity
        // refuses anything outside 0–1, and a theme with a bouncing move
        // crashed the entrance on every frame of the overshoot.
        opacity: t.clamp(0.0, 1.0),
        child: Transform.scale(
          scale: 0.96 + 0.04 * t,
          alignment: up ? Alignment.bottomCenter : Alignment.topCenter,
          child: child,
        ),
      ),
      child: child,
    );
  }
}
