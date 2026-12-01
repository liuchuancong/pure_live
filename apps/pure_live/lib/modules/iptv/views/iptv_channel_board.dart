import 'dart:async' show Timer, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_iptv/live_iptv.dart';

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/iptv/controllers/iptv_controller.dart' show iptvLibraryProvider;
import 'package:pure_live/modules/iptv/views/iptv_guide_panel.dart' show iptvClockLabel, showIptvGuide;
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/shared.dart' show LiveWindow, avatarInitials, cachedImage;

/// What stands under a channel's picture: identity, lines and favourite,
/// the programme on air with its progress and what comes after, and the
/// replay state. The full programme list opens from this board's guide button
/// instead of permanently occupying the player's lower pane.
final class IptvChannelBoard extends ConsumerStatefulWidget {
  /// The board for [channel].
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

  /// The channel whose picture stands above.
  final IptvChannel channel;

  /// How many addresses the playlist gives the channel.
  final int lineCount;

  /// The programme being replayed, while a catch-up plays; null live.
  final EpgProgramme? catchup;

  /// The replay's playback position, 0–1; null while its duration is unknown.
  final double? catchupProgress;

  /// Replays a past programme.
  final Future<void> Function(EpgProgramme programme) onCatchup;

  /// Leaves a replay for the live picture.
  final Future<void> Function() onBackToLive;

  /// Puts the channel on the favourites or takes it off.
  final VoidCallback onToggleFavourite;

  @override
  ConsumerState<IptvChannelBoard> createState() => _IptvChannelBoardState();
}

final class _IptvChannelBoardState extends ConsumerState<IptvChannelBoard> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // A minute is the guide's own resolution: the on-air progress moves
    // without a provider rebuild.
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
    // A replay is its own programme card. Falling back to the live slot made
    // the replay wear today's title and hid "back to live" when no EPG existed.
    final programme = replaying ? widget.catchup : onAir;
    final progress = replaying ? widget.catchupProgress : slot?.progress;
    final facts = [
      // The guide's dial number is whatever type the playlist parser read;
      // the card shows it as it was written.
      ?entry.channelNumber?.toString(),
      ?entry.group?.toString(),
      // The lines the playlist gives the channel: one address names itself
      // too, so the count reads as what it is rather than a choice.
      t.player.lineNumber(n: '${widget.lineCount}'),
    ].where((fact) => fact.trim().isNotEmpty).join(' · ');
    final caption = theme.typography.caption.copyWith(color: colors.textMuted);
    final name = entry.name;
    final logo = entry.tvgLogo ?? '';
    final favourite = DsButton(
      variant: channel.favorite ? DsButtonVariant.secondary : DsButtonVariant.primary,
      size: DsSize.sm,
      leading: DsIcon(channel.favorite ? DsIcons.heartOff : DsIcons.heart, size: 16),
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
          spacing: DsSpace.s16,
          children: [
            // The channel's card.
            if (compact)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s8,
                children: [
                  Row(
                    spacing: DsSpace.s12,
                    children: [
                      DsAvatar(
                        initials: avatarInitials(name),
                        image: logo.isEmpty ? null : cachedImage(logo, policy: ImageCachePolicies.avatar),
                        size: DsSize.lg,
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
                            if (facts.isNotEmpty)
                              Text(facts, maxLines: 1, overflow: TextOverflow.ellipsis, style: caption),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Align(alignment: AlignmentDirectional.centerEnd, child: favourite),
                ],
              )
            else
              Row(
                spacing: DsSpace.s12,
                children: [
                  DsAvatar(
                    initials: avatarInitials(name),
                    image: logo.isEmpty ? null : cachedImage(logo, policy: ImageCachePolicies.avatar),
                    size: DsSize.lg,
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
            // The programme on air — or the one being replayed — with how far it
            // has run; a guide that knows the channel but names no programme at
            // this hour shows the card alone rather than an empty frame.
            if (programme != null)
              DecoratedBox(
                decoration: DsBoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(theme.radii.card),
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
                        // Live uses the guide's clock; replay uses the player's
                        // own position, so each card measures what it is showing.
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
              leading: const DsIcon(DsIcons.calendarClock, size: 16),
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
