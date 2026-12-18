import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:media_core/media_core.dart' show PresentationMode;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/layout/window_breakpoints.dart' show LiveWindow;
import 'package:pure_live/shared/player/control_bar/player_bar_tier.dart' show PlayerBarButton, PlayerBarTier;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';
import 'package:pure_live/shared/player/overlay/player_overlay.dart' show PlayerCapsuleHead, PlayerGlassPill;

/// Builds a strip's verbs once the strip knows its own width. [compact] is
/// the strip's own fold verdict — the same reading the more container's
/// content takes, so a folded cluster's picture verbs reappear as menu rows
/// instead of vanishing.
typedef PlayerStripVerbsBuilder = List<Widget> Function(BuildContext context, {required bool compact});

/// The strip over a replay picture's top edge — the live room's strip, kept
/// for the replay pages: the way back (or, over a shape that owns the window,
/// that shape's way out), what plays naming itself, and one glass cluster of
/// the verbs that act on the picture. A page whose page header is gone — the
/// strip is its head — passes its title here, so the way out and the name
/// stay where a viewer's eye already is at every width.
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

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // The one fold rule every replay page reads — huya's, promoted: the
        // pair width is the smallest surface a strip still names itself on,
        // and a grown text scale outruns a row before the width does.
        final compact = constraints.maxWidth < LiveWindow.pair || MediaQuery.textScalerOf(context).scale(14) > 21;
        final verbWidgets = verbs(context, compact: compact);
        final cluster = verbWidgets.isEmpty
            ? null
            : PlayerGlassPill(
                key: clusterKey,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: PlayerBarTier.tvOf(context) ? DsSpace.s8 : DsSpace.s4,
                  children: verbWidgets,
                ),
              );
        // The leading pill is the shape's own way out, wearing the back
        // arrow every surface's way back wears — it points out of the shape
        // it sits in, and the tooltip says which fullscreen that is. It
        // takes the focus when the strip first builds — a remote's first
        // press has a door to press.
        final t = context.t;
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
                      PlayerBarButton(
                        icon: DsIcons.arrowLeft,
                        label: switch (presentation) {
                          PresentationMode.windowFullscreen => t.player.windowFullscreenOff,
                          _ => t.player.fullscreenOff,
                        },
                        autofocus: true,
                        onPressed: onExit,
                      ),
                      if (identity == null && (title ?? '').isNotEmpty)
                        Flexible(
                          child: Text(
                            title!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DsTheme.of(context).typography.caption.copyWith(
                              color: OnVideoColors.foreground,
                              fontWeight: FontWeight.w600,
                            ),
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
          // this stretch owes the picture — the same wake/toggle the rest
          // of the surface answers. The name rides the leading capsule (the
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
          name = Expanded(child: Align(alignment: AlignmentDirectional.centerStart, child: inner));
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

/// The replay picture's right edge: the frame's copy above the lock — the
/// live room's capture-and-lock column, kept for the replay pages. Locked,
/// the unlock pill is the only thing drawn, whatever the page does next; the
/// caller owns when the column shows at all (a small window draws none of
/// it) — and a page whose picture's edge belongs to another column (the
/// short drama's episode rail) keeps its capture and lock in its own cluster
/// instead, that edge having no room for a second.
final class PlayerEdgeActions extends StatelessWidget {
  /// A column showing the lock; [onScreenshot] null leaves the copy out.
  const PlayerEdgeActions({required this.locked, required this.onToggleLock, this.onScreenshot, super.key});

  /// Whether the picture is locked: the pill unlocks, and the copy stands
  /// down — nothing reads as chrome but the unlock.
  final bool locked;

  /// Toggles the lock.
  final VoidCallback? onToggleLock;

  /// Copies the frame; null hides the pill.
  final VoidCallback? onScreenshot;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return PositionedDirectional(
      end: DsSpace.s8,
      top: 0,
      bottom: 0,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: DsSpace.s4,
          children: [
            if (!locked && onScreenshot != null)
              PlayerGlassPill(
                child: PlayerBarButton(icon: DsIcons.camera, label: t.player.screenshot, onPressed: onScreenshot),
              ),
            PlayerGlassPill(
              child: PlayerBarButton(
                icon: locked ? DsIcons.unlock : DsIcons.lock,
                label: locked ? t.room.unlockControls : t.room.lockControls,
                onPressed: onToggleLock,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
