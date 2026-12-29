/// The watch page's information block: what the archive is, who made it and
/// what the viewer can do with it, standing on the page's own ground under
/// the picture — the alerts first, then the name over its figures, the maker
/// beside the follow with the station's verbs at the line's end, the blurb
/// and the tags. Every row reads from one left edge.
library;

import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_vod/live_vod.dart' show VodDetail, VodPart, VodUser;

import 'package:pure_live/app/app.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodUploaderCardProvider;
import 'package:pure_live/modules/vod/playback/vod_playback_settings.dart' show vodPlaybackSettingsProvider;
import 'package:pure_live/modules/vod/social/vod_social.dart' show vodWriteReadyProvider;
import 'package:pure_live/modules/vod/widgets/vod_action_row.dart' show VodActionRow;
import 'package:pure_live/modules/vod/widgets/vod_follow_button.dart' show VodFollowButton;
import 'package:pure_live/shared/shared.dart';

/// The maker row's height: the follow button's and the verbs' own line.
const double kVodWatchMakerExtent = 40;

/// The width from which the maker and the station's verbs share one line;
/// under it the verbs take the line of their own below.
const double kVodWatchInlineActionsFrom = 760;

/// The longest maker name before it folds to an ellipsis, so the verbs keep
/// their share of the line beside it.
const double _kMakerNameMax = 200;

/// How far the block rises as it lands, in pixels — the page push's own travel.
const double _kArrivalRise = 8;

/// Whether the part carries a name of its own — anything but its number,
/// bare or behind a P: the station's own naming for an unnamed part.
bool vodPartHasOwnName(VodPart part) {
  final title = part.title.trim();
  return title.isNotEmpty && title != '${part.page}' && title != 'P${part.page}';
}

/// The block under the picture for [detail]. The station's surfaces — the
/// maker, the figures, the blurb and the tags — stand or fall together on
/// the playback setting's 显示详情; the name and the verbs are the archive's
/// own and stay. The maker's follow stands only for a credential that can
/// write, the one rule every follow control answers.
final class VodWatchInfo extends ConsumerWidget {
  /// The block for [detail]; [part] is the part the page is playing, when
  /// one is.
  const VodWatchInfo({
    required this.detail,
    this.part,
    this.alerts = const [],
    this.onFiguresWritten,
    this.dense = false,
    this.showTitle = true,
    super.key,
  });

  final VodDetail detail;

  /// The part the page is playing; null while none is.
  final VodPart? part;

  /// What the page has to say before anything else — a failure and its way
  /// back, a notice about the sound or the cut.
  final List<Widget> alerts;

  /// Runs after a like, coin, save or 三连 finished, so the page can re-read
  /// the archive's figures.
  final VoidCallback? onFiguresWritten;

  /// The narrow document's cut: the block keeps the page gutter's own inset
  /// instead of the theatre's, and its sections read a tighter step.
  final bool dense;

  /// Whether the name heads the block. False where the bar above the picture
  /// already carries it — the narrow document's header — so the words stand
  /// once and the block opens on the figures.
  final bool showTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final detail = this.detail;
    final part = this.part;
    final showDetails = ref.watch(vodPlaybackSettingsProvider).showDetails;
    final writable = ref.watch(vodWriteReadyProvider);
    final uploader = (detail.uploader ?? '').trim();
    final mid = detail.uploaderMid ?? 0;
    final parts = detail.parts;
    // The maker's own card — the signature and the crowd the station's
    // space gives — rides beside the name where the fetch has landed; until
    // then the row is a face, a name and the ask.
    final card = mid > 0 ? ref.watch(vodUploaderCardProvider(mid)).value : null;
    final maker = !showDetails || uploader.isEmpty
        ? null
        : _MakerRow(
            user: VodUser(
              mid: mid,
              name: uploader,
              avatar: detail.uploaderAvatar,
              sign: card?.sign ?? '',
              fans: card?.fans,
            ),
            follow: mid > 0 && writable,
            onOpen: mid > 0 ? () => unawaited(context.push('/vod/u/$mid')) : null,
          );
    // The counts are the station's own figures, and the blurb's day the
    // station's own — the setting that strips the archive's data stands the
    // line down with the maker.
    final plays = showDetails ? detail.playCount : null;
    final danmaku = showDetails ? detail.danmakuCount : null;
    final figures = [
      if (plays case final value? when value > 0) '${AudienceFormat.format(value)} ${t.vod.views}',
      if (danmaku case final value? when value > 0) '${AudienceFormat.format(value)} ${t.vod.danmaku}',
      if (detail.publishedAt case final day?) mediaDateText(day),
    ].join(' · ');
    // A course says where it stands: the part's place beside the name, and
    // the part's own name under it where it has one.
    final String? place;
    final String? partLine;
    if (part case final playing? when parts.length > 1) {
      place = 'P${playing.page} / ${parts.length}';
      partLine = vodPartHasOwnName(playing) ? 'P${playing.page} · ${playing.title.trim()}' : null;
    } else {
      place = null;
      partLine = null;
    }
    final description = showDetails ? detail.description.trim() : '';
    final tags = showDetails ? detail.tags : const <String>[];
    // The narrow document's cut reads a tighter step, so the block stays one
    // glance tall under the picture.
    final gap = dense ? DsSpace.s12 : DsSpace.s16;
    return Padding(
      padding: EdgeInsetsDirectional.symmetric(horizontal: dense ? DsSpace.s16 : DsSpace.s20),
      child: _Arrival(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final alert in alerts)
              Padding(
                padding: const EdgeInsetsDirectional.only(bottom: DsSpace.s12),
                child: alert,
              ),
            // The name — dropped where the bar above the picture already
            // carries it, the narrow document's header, which opens on the
            // figures instead.
            if (showTitle)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: DsSpace.s8,
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        detail.title.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.title.copyWith(color: colors.text),
                      ),
                    ),
                  ),
                  if (place != null)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(top: DsSpace.s4),
                      child: DsBadge(label: Text(place), dot: false),
                    ),
                ],
              ),
            if (partLine != null) ...[
              const SizedBox(height: DsSpace.s4),
              Text(
                partLine,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.caption.copyWith(color: colors.textMuted),
              ),
            ],
            // The maker first — the face, the name over its signature and
            // the ask — then the archive's own figures under it, the
            // station's own order.
            if (maker != null || detail.aid > 0) ...[
              SizedBox(height: showTitle ? DsSpace.s16 : DsSpace.s12),
              LayoutBuilder(builder: (context, constraints) => _identityLine(context, maker, constraints.maxWidth)),
            ],
            if (figures.isNotEmpty) ...[
              const SizedBox(height: DsSpace.s8),
              Text(
                figures,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.caption.copyWith(color: colors.textMuted),
              ),
            ],
            if (description.isNotEmpty) ...[SizedBox(height: gap), AppFoldedText(text: description, maxLines: 2)],
            if (tags.isNotEmpty) ...[
              const SizedBox(height: DsSpace.s8),
              Wrap(
                spacing: DsSpace.s6,
                runSpacing: DsSpace.s6,
                children: [
                  for (final tag in tags)
                    DsChip(
                      label: Text(tag, maxLines: 1, overflow: TextOverflow.ellipsis),
                      selected: false,
                      onChanged: (_) =>
                          unawaited(context.push('${RouteNames.vodSearch}?q=${Uri.encodeComponent(tag)}')),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// The maker and the station's verbs on one line while the width carries
  /// both — the maker shrink-wrapped at the start, the verbs right-aligned in
  /// the slack — and on two under it.
  Widget _identityLine(BuildContext context, Widget? maker, double width) {
    final actions = detail.aid > 0 ? VodActionRow(detail: detail, part: part?.page, onWritten: onFiguresWritten) : null;
    if (maker == null || actions == null) return maker ?? actions ?? const SizedBox.shrink();
    if (width < kVodWatchInlineActionsFrom) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: DsSpace.s8, children: [maker, actions]);
    }
    return Row(
      children: [
        maker,
        const SizedBox(width: DsSpace.s12),
        Expanded(
          child: Align(alignment: AlignmentDirectional.centerEnd, child: actions),
        ),
      ],
    );
  }
}

/// The archive's maker: the face, the name, and the follow beside it — the
/// station's own reading, where the verb stands with the name rather than at
/// the row's far end. The face and the name open the maker's page; the wash
/// behind them overhangs the row so the face keeps the block's left edge.
final class _MakerRow extends StatelessWidget {
  const _MakerRow({required this.user, required this.follow, this.onOpen});

  final VodUser user;

  /// Whether the follow verb stands beside the name.
  final bool follow;

  /// Opens the maker's page; null leaves the row a name and nothing to press.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final avatar = user.avatar;
    final sign = user.sign.trim();
    // The face, and beside it the name over the maker's own line — the
    // signature where the station's space gave one, the official card's
    // stack — with the ask (wearing the crowd's figure) at the row's end.
    final identity = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(
          user.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.typography.bodyStrong.copyWith(color: colors.text),
        ),
        if (sign.isNotEmpty)
          Text(
            sign,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.caption.copyWith(color: colors.textMuted),
          ),
      ],
    );
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s8,
      children: [
        DsAvatar(
          initials: avatarInitials(user.name),
          image: avatar == null || avatar.isEmpty ? null : cachedImage(avatar, policy: ImageCachePolicies.avatar),
          size: DsSize.sm,
          semanticLabel: user.name,
        ),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _kMakerNameMax),
            child: identity,
          ),
        ),
        if (follow) VodFollowButton(mid: user.mid, name: user.name, fans: user.fans),
      ],
    );
    // The wash's reach past the row on either side, so the hover ground
    // reads as the row's own air and not a box bolted onto the face.
    const overhang = DsSpace.s8;
    final radius = BorderRadius.circular(theme.radii.control(kVodWatchMakerExtent));
    Widget washed(Set<WidgetState> states, Widget child) {
      final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed);
      return Stack(
        clipBehavior: Clip.none,
        children: [
          PositionedDirectional(
            start: -overhang,
            end: -overhang,
            top: 0,
            bottom: 0,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(color: lit ? colors.hover : const Color(0x00000000), borderRadius: radius),
              ),
            ),
          ),
          child,
        ],
      );
    }

    if (onOpen == null) return washed(const <WidgetState>{}, row);
    return DsPressable(
      onPressed: onOpen,
      builder: (context, states, _) =>
          DsFocusRing(focused: states.contains(WidgetState.focused), borderRadius: radius, child: washed(states, row)),
    );
  }
}

/// The block's arrival: a rise and a fade on the move token, the page
/// push's own travel. A remote walks rather than glances, so there the block
/// only fades in, the way every TV transition does; reduce motion lands it
/// at once — the move token is zero there.
final class _Arrival extends StatelessWidget {
  const _Arrival({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final motion = PlMotion.of(context);
    final rise = PlayerBarTier.tvOf(context) ? 0.0 : _kArrivalRise;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: motion.move,
      curve: motion.moveCurve,
      builder: (context, value, child) => Opacity(
        opacity: value.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, rise * (1 - value)), child: child),
      ),
      child: child,
    );
  }
}
