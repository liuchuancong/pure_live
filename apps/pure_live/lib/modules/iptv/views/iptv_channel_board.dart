import 'dart:async' show Timer, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_iptv/live_iptv.dart';

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/iptv/controllers/iptv_controller.dart' show iptvLibraryProvider;
import 'package:pure_live/modules/iptv/views/iptv_guide_panel.dart' show iptvClockLabel, showIptvGuide;
import 'package:pure_live/modules/iptv/views/iptv_panels.dart' show IptvChannelLogo;
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/shared.dart' show LiveWindow, avatarInitials, cachedImage;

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
    final facts = [
      ?entry.channelNumber?.toString(),
      ?entry.group?.toString(),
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
          final showProgrammeInline = constraints.maxWidth >= 560 && programme != null;
          final compactActions = constraints.maxWidth < 460;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
            child: Row(
              spacing: DsSpace.s12,
              children: [
                IptvChannelLogo(channel: channel, size: DsSize.md),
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
                          style: theme.typography.caption.copyWith(color: colors.textMuted, fontSize: 11),
                        ),
                    ],
                  ),
                ),
                if (showProgrammeInline)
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
                                  color: replaying ? colors.warning.fill : colors.danger.fill,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  programme.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.typography.caption.copyWith(
                                    color: colors.text,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                '${iptvClockLabel(programme.start)}–${iptvClockLabel(programme.stop)}',
                                style: theme.typography.numeric(
                                  theme.typography.caption.copyWith(color: colors.textSubtle, fontSize: 11),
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
                    DsButton.icon(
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
                    if (compactActions)
                      DsButton.icon(
                        variant: widget.guideOpen ? DsButtonVariant.primary : DsButtonVariant.secondary,
                        size: DsSize.sm,
                        semanticLabel: t.iptv.guideTitle,
                        onPressed: widget.onToggleGuide,
                        icon: DsIcon(widget.guideOpen ? DsIcons.panelRightClose : DsIcons.calendarDays, size: 16),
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

/// Legacy channel board kept for narrow modal/fallback contexts; refined with
/// clean favourite heart icon and hairline inner ring.
final class IptvChannelBoard extends ConsumerStatefulWidget {
  const IptvChannelBoard({
    required this.channel,
    required this.lineCount,
    required this.catchup,
    required this.onCatchup,
    required this.onBackToLive,
    required this.onToggleFavourite,
    this.catchupProgress,
    super.key,
  });

  final IptvChannel channel;
  final int lineCount;
  final EpgProgramme? catchup;
  final double? catchupProgress;
  final Future<void> Function(EpgProgramme programme) onCatchup;
  final Future<void> Function() onBackToLive;
  final VoidCallback onToggleFavourite;

  @override
  ConsumerState<IptvChannelBoard> createState() => _IptvChannelBoardState();
}

final class _IptvChannelBoardState extends ConsumerState<IptvChannelBoard> {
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
    final upNext = slot?.next;
    final replaying = widget.catchup != null;
    final programme = replaying ? widget.catchup : onAir;
    final progress = replaying ? widget.catchupProgress : slot?.progress;
    final facts = [
      ?entry.channelNumber?.toString(),
      ?entry.group?.toString(),
      t.player.lineNumber(n: '${widget.lineCount}'),
    ].where((fact) => fact.trim().isNotEmpty).join(' · ');
    final caption = theme.typography.caption.copyWith(color: colors.textMuted);
    final name = entry.name;
    final logo = entry.tvgLogo ?? '';
    final favourite = DsButton(
      variant: channel.favorite ? DsButtonVariant.secondary : DsButtonVariant.primary,
      size: DsSize.sm,
      leading: DsIcon(
        channel.favorite ? DsIcons.heart : DsIcons.heartPlus,
        size: 16,
        fill: channel.favorite ? true : null,
        color: channel.favorite ? colors.danger.signal : null,
      ),
      onPressed: widget.onToggleFavourite,
      child: Text(channel.favorite ? t.iptv.unfavouriteAction : t.iptv.favouriteAction),
    );
    final programmeAction = replaying
        ? DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.radio, size: 16),
            onPressed: () => unawaited(widget.onBackToLive()),
            child: Text(t.iptv.backToLive),
          )
        : DsBadge(label: Text(t.iptv.onAir), status: DsStatus.success);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact =
            constraints.maxWidth < LiveWindow.table || AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s12,
          children: [
            Row(
              spacing: DsSpace.s12,
              children: [
                DsAvatar(
                  initials: avatarInitials(name),
                  image: logo.isEmpty ? null : cachedImage(logo, policy: ImageCachePolicies.avatar),
                  size: DsSize.md,
                  toneIndex: DsAvatar.toneFor(name),
                  semanticLabel: name,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: DsSpace.s3,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.title.copyWith(color: colors.text),
                      ),
                      if (facts.isNotEmpty) Text(facts, maxLines: 1, overflow: TextOverflow.ellipsis, style: caption),
                    ],
                  ),
                ),
                favourite,
              ],
            ),
            if (programme != null)
              DecoratedBox(
                decoration: DsBoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(theme.radii.card),
                  shadows: [DsShadow.innerRing(colors.border)],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(DsSpace.s12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: DsSpace.s6,
                    children: [
                      if (compact)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: DsSpace.s6,
                          children: [
                            Text(
                              programme.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.bodyStrong.copyWith(color: colors.text),
                            ),
                            Align(alignment: AlignmentDirectional.centerEnd, child: programmeAction),
                          ],
                        )
                      else
                        Row(
                          spacing: DsSpace.s8,
                          children: [
                            Expanded(
                              child: Text(
                                programme.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.typography.bodyStrong.copyWith(color: colors.text),
                              ),
                            ),
                            programmeAction,
                          ],
                        ),
                      Text(
                        '${iptvClockLabel(programme.start)}–${iptvClockLabel(programme.stop)}',
                        style: theme.typography.numeric(caption),
                      ),
                      if (progress case final value?)
                        DsProgressBar(
                          value: value.clamp(0.0, 1.0),
                          semanticLabel: replaying ? t.iptv.playingCatchup : t.iptv.onAir,
                        ),
                      if (!replaying)
                        if (slot?.remaining case final remaining? when remaining > Duration.zero)
                          Text(t.iptv.remainingMinutes(count: remaining.inMinutes), style: caption),
                    ],
                  ),
                ),
              ),
            if (!replaying && upNext != null)
              Row(
                spacing: DsSpace.s6,
                children: [
                  DsIcon(DsIcons.clock, size: 14, color: colors.textSubtle),
                  Expanded(
                    child: Text(
                      '${t.iptv.upNext} ${iptvClockLabel(upNext.start)} ${upNext.title}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: caption,
                    ),
                  ),
                ],
              ),
            DsButton(
              variant: DsButtonVariant.secondary,
              leading: const DsIcon(DsIcons.calendarDays, size: 16),
              onPressed: () => unawaited(
                showIptvGuide(
                  context,
                  channel: channel,
                  catchup: widget.catchup,
                  onCatchup: widget.onCatchup,
                  onBackToLive: widget.onBackToLive,
                ),
              ),
              child: Text(t.iptv.guideTitle),
            ),
          ],
        );
      },
    );
  }
}
