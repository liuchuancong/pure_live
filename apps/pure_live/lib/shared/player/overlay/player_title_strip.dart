import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:media_core/media_core.dart' show PresentationMode;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/layout/window_breakpoints.dart' show LiveWindow;
import 'package:pure_live/shared/player/control_bar/player_bar_tier.dart' show PlayerBarButton, PlayerBarTier;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/player/overlay/player_overlay.dart'
    show PlayerCapsuleHead, PlayerGlassPill, PlayerOverlaySquareButton, PlayerOverlaySquareFrame;

/// Builds a strip's verbs once the strip knows its own width. [compact] is
/// the strip's own fold verdict — the same reading the more container's
/// content takes, so a folded cluster's picture verbs reappear as menu rows
/// instead of vanishing.
typedef PlayerStripVerbsBuilder = List<Widget> Function(BuildContext context, {required bool compact});

/// The strip over a replay picture's top edge — the live room's strip, kept
/// for the replay pages: the way back (or, over a shape that owns the window,
/// that shape's way out), what plays naming itself, and one cluster of the
/// verbs that act on the picture. A page whose page header is gone — the
/// strip is its head — passes its title here, so the way out and the name
/// stay where a viewer's eye already is at every width.
///
/// Two shapes, the room's own two. The inline strip — a page still in its
/// window — is the shaded band with the glass capsule and the glass pill the
/// room's TV strip wears. The framed strip — the shapes that fill their
/// window, the fullscreen ones and the short landscape stage — is the room's
/// own fullscreen band: no shade behind it, the way out and the name in the
/// picture's top-left corner, and the verbs as edge squares at the top-right,
/// each on its own scrim plate, eight apart. A TV keeps the band whatever the
/// shape: from the sofa the whole row is one readable strip.
///
/// The band rides the bars' auto-hide with everything else: the host shows it
/// only while its controls are up, and the idle progress line is what brings
/// it back. One fold rule for every surface — below the pair width, or a
/// text scale that would overrun the row, the verbs take a line of their own
/// under the head — so no page remembers a width of its own.
final class PlayerTitleStrip extends StatelessWidget {
  /// A strip naming [title], riding [immersive] when the shape owns the
  /// window.
  const PlayerTitleStrip({
    required this.title,
    required this.verbs,
    this.immersive = false,
    this.showBack = true,
    this.presentation = PresentationMode.normal,
    this.onBack,
    this.onExit,
    this.onTitleTap,
    this.trailing,
    this.identity,
    this.clusterKey,
    this.framed,
    this.insets = EdgeInsetsDirectional.zero,
    super.key,
  });

  /// What plays: the inline capsule names it; a fullscreen shape states it
  /// plainly. Null draws no name.
  final String? title;

  /// The verbs that act on the picture, the more door included. Empty, no
  /// cluster draws — pills would only promise what cannot run yet.
  final PlayerStripVerbsBuilder verbs;

  /// Whether this strip rides a shape that owns the window: the back pill
  /// becomes the shape's own way out.
  final bool immersive;

  /// Whether the strip draws its own way back: the inline head's back pill,
  /// or the immersive exit pill. A host whose back already lives elsewhere —
  /// the page's header bar above the picture, the window-fullscreen caption
  /// band's own back — passes false, so no surface wears two backs.
  final bool showBack;

  /// The mode the way out names — the window fullscreen hands the window
  /// back, the system fullscreen the screen — and never falls into the other
  /// on the way, the way the bar's pair never does.
  final PresentationMode presentation;

  /// Leaves the page (inline); a cold start with nothing to pop walks to the
  /// feed inside the closure, the room page's own fallback.
  final VoidCallback? onBack;

  /// Leaves the fullscreen the strip rides (immersive).
  final VoidCallback? onExit;

  /// What tapping the caption does; null leaves it inert — the live room's
  /// caption opens its details, a replay page with no details sheet to open
  /// passes nothing.
  final VoidCallback? onTitleTap;

  /// One more pill between the name and the cluster — an action the
  /// fullscreen picture has no other surface for (the archive's bookmark).
  final Widget? trailing;

  /// The immersive name's own block: a host whose fullscreen carries the
  /// maker's identity capsule — the live room's avatar, title, follow verb
  /// and facts' door in one glass pill — passes it here, and it stands where
  /// the plain name would. The inline shapes ignore it: their head is the
  /// capsule head. Null keeps the plain name.
  final Widget? identity;

  /// The cluster pill's key, for a host whose anchored panels measure the
  /// cluster they hang from — a picker anchored to the verbs it was opened
  /// from, not to a width the host guesses at.
  final GlobalKey? clusterKey;

  /// Whether the strip wears the room's fullscreen band — the corner squares
  /// with no shade behind them. Null reads [immersive]; a host whose short
  /// landscape stage fills its window passes true for it too.
  final bool? framed;

  /// The safe area the shape leaves the system — the notch and its sides —
  /// for a host that fills its window edge to edge, so the strip keeps its
  /// corners clear of the display's edges the way the room's own band does.
  /// A page already laid out inside a safe area passes nothing.
  final EdgeInsetsDirectional insets;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final t = context.t;
        final tv = PlayerBarTier.tvOf(context);
        // The room's two shapes: framed where the strip fills a window of its
        // own — the fullscreen shapes, the short landscape stage — and never
        // on a TV, whose strip keeps the whole row in glass.
        final framed = (this.framed ?? immersive) && !tv;
        // The one fold rule every replay page reads — huya's, promoted: the
        // pair width is the smallest surface a strip still names itself on,
        // and a grown text scale outruns a row before the width does.
        final compact = constraints.maxWidth < LiveWindow.pair || MediaQuery.textScalerOf(context).scale(14) > 21;
        final verbWidgets = verbs(context, compact: compact);
        final cluster = verbWidgets.isEmpty
            ? null
            : framed
            ? Row(
                key: clusterKey,
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s8,
                children: [for (final verb in verbWidgets) PlayerOverlaySquareFrame(child: verb)],
              )
            : PlayerGlassPill(
                key: clusterKey,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: tv ? DsSpace.s8 : DsSpace.s4,
                  children: verbWidgets,
                ),
              );
        // The exit's word: the tooltip says which fullscreen it leaves.
        final exitLabel = switch (presentation) {
          PresentationMode.windowFullscreen => t.player.windowFullscreenOff,
          _ => t.player.fullscreenOff,
        };
        if (framed) {
          // The way out is the room's own back square, beside the name — the
          // arrow every surface's way back wears, pointing out of the shape
          // it sits in. A shape whose back lives elsewhere draws none.
          final Widget? back = showBack
              ? Padding(
                  padding: const EdgeInsetsDirectional.only(end: DsSpace.s8),
                  child: PlayerOverlaySquareButton(
                    icon: DsIcons.arrowLeft,
                    label: immersive ? exitLabel : t.common.back,
                    size: 34,
                    onPressed: immersive ? onExit : onBack,
                  ),
                )
              : null;
          final name = identity ?? _framedTitle(context, title, onTitleTap);
          // The identity side yields before the verbs do: a slot too narrow
          // for the whole capsule squeezes the name inside it instead of
          // pushing the squares off the edge.
          final lead = Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DsSpace.s8,
            children: [
              ?back,
              if (name != null) Flexible(child: name),
            ],
          );
          return Padding(
            // The room band's own margins: twelve in from the shape's edges,
            // outside whatever the safe area already kept.
            padding: EdgeInsetsDirectional.fromSTEB(
              insets.start + DsSpace.s12,
              insets.top + DsSpace.s12,
              insets.end + DsSpace.s12,
              0,
            ),
            child: compact
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    spacing: DsSpace.s8,
                    children: [
                      Row(
                        spacing: DsSpace.s8,
                        children: [
                          Expanded(child: lead),
                          ?trailing,
                        ],
                      ),
                      if (cluster case final cluster?) Align(alignment: AlignmentDirectional.centerEnd, child: cluster),
                    ],
                  )
                : Row(
                    spacing: DsSpace.s8,
                    children: [
                      Expanded(child: lead),
                      ?trailing,
                      ?cluster,
                    ],
                  ),
          );
        }
        // The leading pill is the shape's own way out, wearing the back
        // arrow every surface's way back wears — it points out of the shape
        // it sits in, and the tooltip says which fullscreen that is. It
        // takes the focus when the strip first builds — a remote's first
        // press has a door to press.
        //
        // The immersive leading is the room's own capsule: the way out and
        // the name in one glass piece — a video page's top-left reads as
        // one group instead of a loose arrow beside loose words (the inline
        // head's capsule, wearing the exit's label). A host that brings its
        // own identity capsule — the maker's card — keeps the exit beside
        // it, the vod page's shape.
        final pill = immersive && showBack
            ? PlayerGlassPill(
                radius: 10,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s4, DsSpace.s3, DsSpace.s4, DsSpace.s3),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: DsSpace.s4,
                    children: [
                      PlayerBarButton(icon: DsIcons.arrowLeft, label: exitLabel, autofocus: true, onPressed: onExit),
                      if (identity == null && (title ?? '').isNotEmpty)
                        Flexible(
                          child: Text(
                            title!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DsTheme.of(context).typography.caption
                                .copyWith(color: OnVideoColors.foreground, fontWeight: FontWeight.w600),
                          ),
                        ),
                    ],
                  ),
                ),
              )
            : null;
        // The fullscreen name is a label, not a door (the room capsule's own
        // rule), in the type the room's identity wears; the inline shape's
        // head is the capsule with the back.
        final Widget name;
        if (immersive) {
          // No opaque gesture wall around the name: one would eat the taps
          // this stretch owes the picture — the same wake/toggle the rest of
          // the surface answers. The name rides the leading capsule (the
          // room capsule's own rule); a host's identity capsule keeps its
          // seat, and a strip with no back pill still states the name
          // plainly.
          final Widget inner;
          if (identity != null) {
            inner = identity!;
          } else if (pill != null) {
            inner = const SizedBox.shrink();
          } else {
            inner = Text(
              title ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DsTheme.of(context).typography.bodyStrong.copyWith(color: OnVideoColors.foreground),
            );
          }
          name = Expanded(
            child: Align(alignment: AlignmentDirectional.centerStart, child: inner),
          );
        } else if (!showBack) {
          // The host's own header carries the way back — the strip keeps
          // only its verbs, the head's seat left to the picture's taps.
          name = const Expanded(child: SizedBox.shrink());
        } else {
          name = Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: PlayerCapsuleHead(title: title, onBack: onBack, onTitleTap: onTitleTap),
            ),
          );
        }
        // The strip's one body, built with the exit pill leading or not:
        // split mode builds it twice — the pill's own always-on layer, and
        // the chrome fading behind it.
        Widget body({required bool withPill}) {
          if (compact) {
            return Container(
              padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, DsSpace.s8, DsSpace.s12, DsSpace.s20),
              decoration: BoxDecoration(
                gradient: OnVideoColors.shade(
                  edge: VerticalDirection.up,
                  mid: OnVideoColors.scrim.withValues(alpha: 0.5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s4,
                children: [
                  Row(spacing: DsSpace.s8, children: [if (withPill && pill != null) pill, name, ?trailing]),
                  if (cluster case final cluster?) Align(alignment: AlignmentDirectional.centerEnd, child: cluster),
                ],
              ),
            );
          }
          return Container(
            padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, DsSpace.s8, DsSpace.s12, DsSpace.s20),
            decoration: BoxDecoration(
              gradient: OnVideoColors.shade(
                edge: VerticalDirection.up,
                mid: OnVideoColors.scrim.withValues(alpha: 0.5),
              ),
            ),
            child: Row(spacing: DsSpace.s8, children: [if (withPill && pill != null) pill, name, ?trailing, ?cluster]),
          );
        }

        // The strip hides as one layer with its host's chrome — the live
        // room's top band's own rule: the way out folds with everything
        // else, and the wake (a moved pointer, a tap) brings it all back.
        return body(withPill: true);
      },
    );
  }
}

/// The name where a framed strip has no identity capsule to carry it — the
/// room's title caption: one glass capsule naming what plays, a tap on it
/// doing what the host's caption does. Null for a strip that names nothing.
Widget? _framedTitle(BuildContext context, String? title, VoidCallback? onTitleTap) {
  if ((title ?? '').isEmpty) return null;
  final theme = DsTheme.of(context);
  final words = Padding(
    padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
    child: Text(
      title!,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.typography.caption.copyWith(color: OnVideoColors.foreground, fontWeight: FontWeight.w600),
    ),
  );
  return ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 420),
    child: PlayerGlassPill(
      radius: 10,
      // A caption with a door of its own is the press itself — no label: the
      // title text is the caption's whole point (the room title caption's
      // rule). One without stays a plain label, never a disabled press.
      child: onTitleTap == null ? words : DsPressable(onPressed: onTitleTap, builder: (context, _, _) => words),
    ),
  );
}

/// The replay picture's right edge: the frame's copy above the lock — the
/// live room's capture-and-lock column, in the room's own shape: its edge
/// squares, eight apart, at the middle of the edge, an optional door over
/// them. Locked, the unlock square is the only thing drawn, whatever the page
/// does next; the caller owns when the column shows at all (a small window
/// draws none of it, and a phone keeps its capture and lock in the more
/// container, the room's own rule) — and a page whose picture's edge belongs
/// to another column (the short drama's episode rail) keeps its capture and
/// lock in its own cluster instead, that edge having no room for a second.
final class PlayerEdgeActions extends StatelessWidget {
  /// A column showing the lock; [onScreenshot] null leaves the copy out.
  const PlayerEdgeActions({
    required this.locked,
    required this.onToggleLock,
    this.onScreenshot,
    this.bottomInset = 0,
    this.endInset = DsSpace.s8,
    this.door,
    super.key,
  });

  /// Whether the picture is locked: the square unlocks, and the copy stands
  /// down — nothing reads as chrome but the unlock.
  final bool locked;

  /// Toggles the lock.
  final VoidCallback? onToggleLock;

  /// Copies the frame; null hides the square.
  final VoidCallback? onScreenshot;

  /// How much of the picture's bottom edge a dock in the flow holds under
  /// the picture: the column centres on the picture alone, the room's own
  /// reading (`bottom: dockH` where its stacked dock stands under the stage).
  final double bottomInset;

  /// The picture's end edge to the column: the room's own eight, plus the
  /// side a shape that fills its window keeps for the system (the safe area's
  /// own side), and the width of a drawer standing at that edge where one is.
  final double endInset;

  /// One square over the capture — the vertical room's chat door's own seat:
  /// a shape whose column is not on the page (a phone held upright) puts the
  /// way into its floors here. Built by the host as an overlay square; it
  /// stands down under the lock with everything else.
  final Widget? door;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return PositionedDirectional(
      end: endInset,
      top: 0,
      bottom: bottomInset,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s8,
          children: [
            if (!locked && door != null) door!,
            if (!locked && onScreenshot != null)
              PlayerOverlaySquareButton(icon: DsIcons.camera, label: t.player.screenshot, onPressed: onScreenshot),
            PlayerOverlaySquareButton(
              icon: locked ? DsIcons.unlock : DsIcons.lock,
              label: locked ? t.room.unlockControls : t.room.lockControls,
              selected: locked,
              onPressed: onToggleLock,
            ),
          ],
        ),
      ),
    );
  }
}
