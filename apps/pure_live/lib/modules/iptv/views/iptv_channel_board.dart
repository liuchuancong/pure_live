import 'dart:async' show Timer, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_iptv/live_iptv.dart';

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/iptv/browse/iptv_browse_settings.dart' show iptvBrowseSettingsProvider;
import 'package:pure_live/modules/iptv/library/iptv_controller.dart' show iptvLibraryProvider;
import 'package:pure_live/modules/iptv/views/iptv_guide_panel.dart' show iptvClockLabel;
import 'package:pure_live/modules/iptv/views/iptv_panels.dart' show IptvChannelLogo;

/// Sleek single-row broadcast info bar docked cleanly below the cinema video:
/// channel mark + name + metadata on the left, live on-air programme pill with
/// subtle progress bar in the middle, and favourite + right-side EPG drawer
/// toggle on the right. Keeps 90%+ of vertical height for the video itself.
final class IptvCompactChannelBar extends ConsumerStatefulWidget {
  const IptvCompactChannelBar({
    required this.channel,
    required this.lineCount,
    required this.catchup,
    required this.onBackToLive,
    required this.onToggleFavourite,
    required this.guideOpen,
    required this.onToggleGuide,
    this.catchupProgress,
    this.showIdentity = true,
    this.roundedBottom = false,
    super.key,
  });

  final IptvChannel channel;
  final int lineCount;
  final EpgProgramme? catchup;
  final double? catchupProgress;
  final Future<void> Function() onBackToLive;
  final VoidCallback onToggleFavourite;
  final bool guideOpen;
  final VoidCallback onToggleGuide;

  /// Whether the bar names the channel — its mark, its name and its facts —
  /// and offers the heart at its end.
  ///
  /// The play page draws the channel in the picture's identity capsule, so
  /// its board under the stage passes false and keeps only the programme and
  /// the guide door: one identity, one heart, the live room's rule.
  final bool showIdentity;

  final bool roundedBottom;

  @override
  ConsumerState<IptvCompactChannelBar> createState() => _IptvCompactChannelBarState();
}

final class _IptvCompactChannelBarState extends ConsumerState<IptvCompactChannelBar> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final channel = widget.channel;
    final entry = channel.entry;
    final library = ref.watch(iptvLibraryProvider).value;
    final slot = library?.programmeSlot(channel);
    final onAir = slot?.current;
    final replaying = widget.catchup != null;
    final programme = replaying ? widget.catchup : onAir;
    final progress = replaying ? widget.catchupProgress : slot?.progress;
    final showNumber = ref.watch(iptvBrowseSettingsProvider.select((settings) => settings.showChannelNumber));
    final facts = [
      // The library's own display number — the figure the list, the zapper
      // and the top capsule all show — not the playlist's raw tvg-chno hint
      // (the two differ under any numbering mode), and only when the viewer
      // asked for numbers at all.
      if (showNumber && channel.number != null) '${channel.number}',
      iptvGroupKeyOf(channel),
      t.player.lineNumber(n: '${widget.lineCount}'),
    ].where((fact) => fact.trim().isNotEmpty).join(' · ');

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
        borderRadius: widget.roundedBottom ? BorderRadius.vertical(bottom: Radius.circular(theme.radii.card)) : null,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // The bar without the channel's identity is the programme's own
          // row: the capsule above already tells wide from wide, so the
          // programme may take the room it used to share with the name.
          final showProgrammeInline = programme != null && constraints.maxWidth >= (widget.showIdentity ? 560 : 360);
          final compactActions = constraints.maxWidth < 460;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
            child: Row(
              spacing: DsSpace.s12,
              children: [
                if (widget.showIdentity) IptvChannelLogo(channel: channel, size: DsSize.md),
                if (widget.showIdentity)
                  Expanded(
                    flex: showProgrammeInline ? 2 : 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      spacing: 2,
                      children: [
                        Text(
                          entry.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.bodyStrong.copyWith(color: colors.text),
                        ),
                        if (facts.isNotEmpty)
                          Text(
                            facts,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.caption.copyWith(color: colors.textMuted),
                          ),
                      ],
                    ),
                  ),
                if (programme != null && (showProgrammeInline || !widget.showIdentity))
                  Expanded(
                    flex: 3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s6),
                      decoration: DsBoxDecoration(
                        color: colors.control,
                        borderRadius: BorderRadius.circular(theme.radii.control(10)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        spacing: 4,
                        children: [
                          Row(
                            spacing: DsSpace.s6,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: replaying ? colors.warning.signal : colors.danger.signal,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  // A title-less guide row keeps the pill's
                                  // middle column alive, the way the guide
                                  // panel's and the zapper's rows do.
                                  programme.title.isEmpty ? '—' : programme.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.typography.caption.copyWith(
                                    color: colors.text,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  '${iptvClockLabel(programme.start)}–${iptvClockLabel(programme.stop)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.typography.numeric(
                                    theme.typography.caption.copyWith(color: colors.textSubtle),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (progress case final value?)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: SizedBox(
                                height: 2,
                                child: Stack(
                                  children: [
                                    Positioned.fill(child: ColoredBox(color: colors.border.withValues(alpha: 0.5))),
                                    FractionallySizedBox(
                                      widthFactor: value.clamp(0.0, 1.0),
                                      child: ColoredBox(color: colors.accent),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                // The board without an identity is the picture's own foot:
                // its one verb keeps the bar's end, the way every player's
                // tail does. (With a programme block before it the Expanded
                // already owns the slack, so this asks for nothing.)
                if (!widget.showIdentity) const Spacer(),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: DsSpace.s6,
                  children: [
                    if (replaying)
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        leading: const DsIcon(DsIcons.radio, size: 14),
                        onPressed: () => unawaited(widget.onBackToLive()),
                        child: Text(t.iptv.backToLive),
                      ),
                    // The live room card's heart pair: heart-plus invites the
                    // first favouriting, the heart solid and red holds it.
                    // The identity capsule owns the heart when the board is
                    // programme-only — one channel, one heart.
                    if (widget.showIdentity)
                      DsTooltip(
                        message: channel.favorite ? t.iptv.unfavouriteAction : t.iptv.favouriteAction,
                        // Tooltip and the button label are the same words at
                        // runtime: exclude the tooltip so the reader hears the
                        // action once (DsTooltip's own doc rule).
                        excludeFromSemantics: true,
                        child: DsButton.icon(
                          variant: channel.favorite ? DsButtonVariant.secondary : DsButtonVariant.ghost,
                          size: DsSize.sm,
                          semanticLabel: channel.favorite ? t.iptv.unfavouriteAction : t.iptv.favouriteAction,
                          onPressed: widget.onToggleFavourite,
                          icon: DsIcon(
                            channel.favorite ? DsIcons.heart : DsIcons.heartPlus,
                            size: 16,
                            fill: channel.favorite ? true : null,
                            color: channel.favorite ? colors.danger.signal : colors.textMuted,
                          ),
                        ),
                      ),
                    if (compactActions)
                      DsTooltip(
                        // The button already speaks its own label; the tip
                        // is for the pointer, not a second thing to hear.
                        excludeFromSemantics: true,
                        message: t.iptv.guideTitle,
                        child: DsButton.icon(
                          variant: widget.guideOpen ? DsButtonVariant.primary : DsButtonVariant.secondary,
                          size: DsSize.sm,
                          semanticLabel: t.iptv.guideTitle,
                          onPressed: widget.onToggleGuide,
                          icon: DsIcon(widget.guideOpen ? DsIcons.panelRightClose : DsIcons.calendarDays, size: 16),
                        ),
                      )
                    else
                      DsButton(
                        variant: widget.guideOpen ? DsButtonVariant.primary : DsButtonVariant.secondary,
                        size: DsSize.sm,
                        leading: DsIcon(widget.guideOpen ? DsIcons.panelRightClose : DsIcons.panelRightOpen, size: 15),
                        onPressed: widget.onToggleGuide,
                        child: Text(t.iptv.guideTitle),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
