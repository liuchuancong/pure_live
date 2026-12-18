import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:live_sites/live_sites.dart';
import 'package:media_core/media_core.dart' show PresentationMode;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/browse/audience/audience_metric_provider.dart'
    show audienceFigureOf, audienceMetricProvider, audiencePolicyProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/favorites/repository/follow_repository.dart' show followsProvider;
import 'package:pure_live/modules/live/room/controller/room_controller.dart';
import 'package:pure_live/modules/live/room/identity/room_identity_bar.dart';
import 'package:pure_live/modules/live/room/page/follow/room_follow.dart';
import 'package:pure_live/modules/live/room/panels/room_panel.dart' show showRoomDetails;
import 'package:pure_live/shared/shared.dart' show AudienceFormat, avatarInitials, cachedImage;

/// Dark room-chrome tokens from the live-player master design (Desen UI
/// 0.3.3 dark seed indigo). The picture and the chrome that sits on it keep
/// these values in both app themes; the chat column beside them stays themed.
abstract final class RoomChrome {
  static const Color surface = Color(0xFF212428);
  static const Color sidebar = Color(0xFF181B1E);
  static const Color overlay = Color(0xFF34373B);
  static const Color field = Color(0xFF2B2E32);
  static const Color text = Color(0xFFE7E8E9);
  static const Color textMuted = Color(0xFFBCBEC0);
  static const Color textSubtle = Color(0xFFA3A5A7);
  static const Color accent = Color(0xFF5368EC);
  static const Color accentTint = Color(0x2E8A9FF0);
  static const Color accentText = Color(0xFFA6BAFF);
  static const Color selection = Color(0xFF364276);
  static const Color selectionHover = Color(0xFF404D82);
  static const Color onSelection = Color(0xFFD0DCFF);
  static const Color hover = Color(0x12FFFFFF);
  static const Color press = Color(0x1CFFFFFF);
  static const Color border = Color(0x1FFFFFFF);
  static const Color borderControl = Color(0x26FFFFFF);
  static const Color onDisabled = Color(0xFF717579);
  static const Color signal = Color(0xFFF84C45);
  static const Color track = Color(0x3DFFFFFF);

  /// Controls over the black live picture speak plain white ink and washes.
  static const Color ink = Color(0xFFFFFFFF);
  static const Color inkMuted = Color(0xB3FFFFFF);
  static const Color inkDisabled = Color(0x66FFFFFF);
  static const Color washHover = Color(0x1FFFFFFF);
  static const Color washPressed = Color(0x33FFFFFF);
  static const Color washSelected = Color(0x3DFFFFFF);
  static const Color washOpen = Color(0x2EFFFFFF);
  static const Color scrimControl = Color(0x66000000);
  static const Color controlBorder = Color(0x29FFFFFF);
}

/// The bottom Player Dock's measurements for one room shape.
final class RoomDockSpec {
  const RoomDockSpec({
    required this.height,
    required this.button,
    required this.icon,
    required this.padding,
    required this.chevron,
    required this.labelSize,
    required this.gap,
    required this.touch,
    required this.compact,
    required this.fullscreen,
    required this.phone,
    required this.tv,
  });

  final double height;
  final double button;
  final double icon;
  final double padding;
  final double chevron;
  final double labelSize;
  final double gap;
  final bool touch;
  final bool compact;
  final bool fullscreen;
  final bool phone;
  final bool tv;

  bool get showVolumeSlider => !phone && !compact && !touch || (fullscreen && !phone);
}

/// Resolves the dock for the device and window. Desktop standard is 60 px,
/// compact desktop / tablet 56, phone 52, fullscreen 64 and TV 68.
RoomDockSpec roomDockSpec({
  required FormFactor formFactor,
  required Size windowSize,
  required bool fullscreen,
  required bool tv,
}) {
  if (tv) {
    return const RoomDockSpec(
      height: 68,
      button: 44,
      icon: 24,
      padding: 16,
      chevron: 16,
      labelSize: 14,
      gap: 8,
      touch: true,
      compact: false,
      fullscreen: false,
      phone: false,
      tv: true,
    );
  }
  final phone = formFactor == FormFactor.phone;
  final tablet = formFactor == FormFactor.tablet;
  if (fullscreen) {
    return RoomDockSpec(
      height: 64,
      button: 42,
      icon: 22,
      padding: 24,
      chevron: 14,
      labelSize: 13.5,
      gap: 6,
      touch: true,
      compact: false,
      fullscreen: true,
      phone: phone,
      tv: false,
    );
  }
  if (phone) {
    return const RoomDockSpec(
      height: 52,
      button: 36,
      icon: 20,
      padding: 6,
      chevron: 12,
      labelSize: 12.5,
      gap: 2,
      touch: true,
      compact: true,
      fullscreen: false,
      phone: true,
      tv: false,
    );
  }
  if (tablet) {
    return const RoomDockSpec(
      height: 56,
      button: 40,
      icon: 20,
      padding: 12,
      chevron: 14,
      labelSize: 13,
      gap: 4,
      touch: true,
      compact: false,
      fullscreen: false,
      phone: false,
      tv: false,
    );
  }
  final compact = windowSize.width < 1280;
  return RoomDockSpec(
    height: compact ? 56 : 60,
    button: compact ? 36 : 40,
    icon: 20,
    padding: compact ? 10 : 14,
    chevron: 14,
    labelSize: compact ? 12.5 : 13,
    gap: compact ? 4 : 6,
    touch: false,
    compact: compact,
    fullscreen: false,
    phone: false,
    tv: false,
  );
}

/// One topbar action: 34 px ghost chip with hover, pressed, selected and open
/// states from the dark chrome tokens.
final class RoomTopActionButton extends StatelessWidget {
  const RoomTopActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected = false,
    this.open = false,
    this.size = 34,
    this.iconSize = 18,
    this.tooltipSide = DsSide.bottom,
    super.key,
  });

  final DsIconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool selected;
  final bool open;
  final double size;
  final double iconSize;
  final DsSide tooltipSide;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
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
          final fill = open
              ? RoomChrome.washOpen
              : selected
              ? RoomChrome.washSelected
              : hot
              ? (pressed ? RoomChrome.washPressed : RoomChrome.washHover)
              : null;
          final glyph = !enabled ? RoomChrome.inkDisabled : RoomChrome.ink;
          return Container(
            decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(9)),
            foregroundDecoration: focused
                ? BoxDecoration(
                    border: Border.all(color: RoomChrome.ink, width: 1.5),
                    borderRadius: BorderRadius.circular(9),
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

/// Solid 44 px room topbar in normal flow above the stage: desktop shows the
/// live status and audience; tablet / phone show back, title and actions.
final class RoomTopBar extends ConsumerWidget {
  const RoomTopBar({
    required this.onBack,
    required this.onMore,
    this.onSwitchRoom,
    this.showTitle = false,
    this.showBack = true,
    this.showAudio = true,
    this.showPip = true,
    this.showMore = true,
    this.recordingAction,
    this.height = 44,
    super.key,
  });

  final VoidCallback onBack;
  final VoidCallback onMore;

  /// Opens the room switcher. The bar shows its icon when the room receives
  /// enough width for it; otherwise the same verb stays in More.
  final VoidCallback? onSwitchRoom;
  final bool showTitle;
  final bool showBack;
  final bool showAudio;
  final bool showPip;
  final bool showMore;

  /// The bar's height; the windowed layouts match the dock's so the chrome
  /// above and below the picture reads as one pair.
  final double height;

  /// The room's recording control (idle disc / red dot + elapsed time),
  /// placed at the end of the action group before audio and PiP.
  final Widget? recordingAction;

  Future<void> _togglePip(BuildContext context, WidgetRef ref) async {
    final t = context.t;
    final player = ref.read(roomProvider).handle?.id;
    if (player == null) return;
    final accepted = await ref.read(roomPresentationProvider.notifier).togglePip(player);
    if (accepted || !context.mounted) return;
    showDsToast(context: context, title: t.common.pipUnavailable);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final room = ref.watch(roomProvider);
    final detail = room.room;
    final presentation = ref.watch(roomPresentationProvider);
    final anchor = (detail?.anchor?.name ?? '').trim();
    final roomTitle = (detail?.content.title ?? '').trim();
    final title = roomTitle.isEmpty ? anchor : roomTitle;
    final audience = detail == null
        ? null
        : audienceFigureOf(detail, ref.watch(audienceMetricProvider), policy: ref.watch(audiencePolicyProvider));
    final pipAvailable = room.handle != null && ref.read(roomPresentationProvider.notifier).pipAvailable();
    final audioOnly = room.audioOnly;
    return LayoutBuilder(
      builder: (context, constraints) {
        // The switch verb is the first to yield: the title, audience and the
        // session verbs keep their room, and More already carries the switcher.
        final showsSwitch = onSwitchRoom != null && detail != null && constraints.maxWidth >= _kTopBarSwitchFloor;
        return Container(
          height: height,
          decoration: const BoxDecoration(
            color: RoomChrome.sidebar,
            border: Border(bottom: BorderSide(color: RoomChrome.border)),
          ),
          padding: EdgeInsetsDirectional.only(start: showBack ? 6 : 12, end: 6),
          child: Row(
            spacing: 2,
            children: [
              if (showBack)
                RoomTopActionButton(
                  icon: DsIcons.arrowLeft,
                  label: t.common.back,
                  size: 34,
                  iconSize: 20,
                  onPressed: onBack,
                ),
              if (showTitle)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 2, end: 4),
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                        color: RoomChrome.ink,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                )
              else
                Expanded(
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(start: showBack ? 6 : 4, end: 4),
                    child: Row(
                      spacing: 7,
                      children: [
                        if (title.isNotEmpty)
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                height: 1.2,
                                color: RoomChrome.ink,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ),
                        if (audience != null) ...[
                          if (title.isNotEmpty) Container(width: 1, height: 14, color: RoomChrome.controlBorder),
                          const DsIcon(DsIcons.flame, size: 13, color: RoomChrome.inkMuted),
                          Text(
                            AudienceFormat.format(audience),
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.2,
                              color: RoomChrome.inkMuted,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ?recordingAction,
              if (showAudio)
                RoomTopActionButton(
                  icon: audioOnly ? DsIcons.video : DsIcons.headphones,
                  label: audioOnly ? t.player.restoreVideo : t.player.audioOnlyMode,
                  selected: audioOnly,
                  onPressed: () => unawaited(ref.read(roomProvider.notifier).setAudioOnly(value: !audioOnly)),
                ),
              if (showPip && pipAvailable)
                RoomTopActionButton(
                  icon: presentation == PresentationMode.pip ? DsIcons.pictureInPicture2 : DsIcons.pictureInPicture,
                  label: presentation == PresentationMode.pip ? t.player.pipOff : t.player.pipOn,
                  selected: presentation == PresentationMode.pip,
                  onPressed: () => unawaited(_togglePip(context, ref)),
                ),
              if (showsSwitch)
                RoomTopActionButton(icon: DsIcons.arrowLeftRight, label: t.room.switchRoom, onPressed: onSwitchRoom),
              if (showMore) RoomTopActionButton(icon: DsIcons.ellipsis, label: t.common.more, onPressed: onMore),
            ],
          ),
        );
      },
    );
  }
}

/// The narrowest windowed topbar that still carries the room-switch icon
/// beside its title, audience and session verbs; below it More keeps it.
const double _kTopBarSwitchFloor = 400;

/// One dock button: project SVG icons or Desen glyphs, with the design's
/// hover / pressed / selected / open states over the dark sidebar dock.
final class RoomDockButton extends StatelessWidget {
  const RoomDockButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.iconAsset,
    this.selected = false,
    this.open = false,
    this.size = 40,
    this.iconSize = 20,
    this.tooltipSide = DsSide.top,
    this.autofocus = false,
    this.focusRing = false,
    super.key,
  }) : assert((icon == null) != (iconAsset == null), 'give exactly one glyph source: icon or iconAsset');

  final String label;
  final VoidCallback? onPressed;
  final DsIconData? icon;
  final String? iconAsset;
  final bool selected;
  final bool open;
  final double size;
  final double iconSize;
  final DsSide tooltipSide;
  final bool autofocus;
  final bool focusRing;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final button = SizedBox(
      width: size,
      height: size,
      child: DsPressable(
        semanticLabel: label,
        selected: selected,
        onPressed: onPressed,
        autofocus: autofocus,
        builder: (context, states, _) {
          final hovered = states.contains(WidgetState.hovered);
          final pressed = states.contains(WidgetState.pressed);
          final focused = states.contains(WidgetState.focused);
          final hot = enabled && (hovered || focused);
          final fill = open
              ? RoomChrome.washOpen
              : selected
              ? (hot ? const Color(0x47FFFFFF) : RoomChrome.washSelected)
              : hot
              ? (pressed ? RoomChrome.washPressed : RoomChrome.washHover)
              : null;
          final glyph = enabled ? RoomChrome.ink : RoomChrome.inkDisabled;
          final radius = BorderRadius.circular(size * 0.25);
          return Container(
            decoration: BoxDecoration(color: fill, borderRadius: radius),
            foregroundDecoration: focusRing && focused && enabled
                ? BoxDecoration(
                    border: Border.all(color: RoomChrome.ink, width: 2),
                    borderRadius: radius,
                  )
                : null,
            child: Center(
              child: switch (iconAsset) {
                final String asset => SvgPicture.asset(
                  asset,
                  width: iconSize,
                  height: iconSize,
                  colorFilter: ColorFilter.mode(glyph, BlendMode.srcIn),
                ),
                _ => DsIcon(icon!, size: iconSize, color: glyph),
              },
            ),
          );
        },
      ),
    );
    return DsTooltip(message: label, side: tooltipSide, excludeFromSemantics: true, child: button);
  }
}

/// A dock picker trigger: always the current selection's words plus the
/// chevron that says which way the panel opens (never a glyph alone).
final class RoomDockPickerButton extends StatelessWidget {
  const RoomDockPickerButton({
    required this.label,
    required this.open,
    required this.semanticLabel,
    required this.onPressed,
    required this.spec,
    this.tooltipSide = DsSide.top,
    super.key,
  });

  final String label;
  final bool open;
  final String semanticLabel;
  final VoidCallback onPressed;
  final RoomDockSpec spec;
  final DsSide tooltipSide;

  @override
  Widget build(BuildContext context) {
    final height = spec.phone ? 32.0 : (spec.compact ? 34.0 : (spec.fullscreen ? 38.0 : 36.0));
    final button = DsPressable(
      semanticLabel: label.isEmpty || label == semanticLabel ? semanticLabel : '$semanticLabel: $label',
      selected: open,
      onPressed: onPressed,
      builder: (context, states, _) {
        final hovered = states.contains(WidgetState.hovered);
        final pressed = states.contains(WidgetState.pressed);
        final focused = states.contains(WidgetState.focused);
        final hot = hovered || focused;
        final fill = open
            ? RoomChrome.washOpen
            : hot
            ? (pressed ? RoomChrome.washPressed : RoomChrome.washHover)
            : null;
        const ink = RoomChrome.ink;
        final chevronInk = open || hot ? RoomChrome.ink : RoomChrome.inkMuted;
        return Container(
          height: height,
          padding: EdgeInsetsDirectional.only(
            start: spec.phone ? 5 : (spec.compact ? 6 : 10),
            end: spec.phone ? 3 : (spec.compact ? 6 : 7),
          ),
          decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(9)),
          foregroundDecoration: focused
              ? BoxDecoration(
                  border: Border.all(color: RoomChrome.ink, width: 1.5),
                  borderRadius: BorderRadius.circular(9),
                )
              : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: spec.phone ? 1 : 4,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 128),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: spec.labelSize,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                    color: ink,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
              DsIcon(open ? DsIcons.chevronDown : DsIcons.chevronUp, size: spec.chevron, color: chevronInk),
            ],
          ),
        );
      },
    );
    return DsTooltip(
      message: label.isEmpty ? semanticLabel : label,
      side: tooltipSide,
      excludeFromSemantics: true,
      child: button,
    );
  }
}

/// The solid deep-ink dock shell: sidebar fill, top hairline, fixed height.
final class RoomDockSurface extends StatelessWidget {
  const RoomDockSurface({required this.spec, required this.child, this.overlay = false, super.key});

  final RoomDockSpec spec;
  final Widget child;
  final bool overlay;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: spec.height,
      decoration: BoxDecoration(
        color: RoomChrome.sidebar,
        border: const Border(top: BorderSide(color: RoomChrome.border)),
        boxShadow: overlay ? const [BoxShadow(color: Color(0x47000000), blurRadius: 24, offset: Offset(0, -8))] : null,
      ),
      padding: EdgeInsets.symmetric(horizontal: spec.padding),
      child: child,
    );
  }
}

/// A square floating control over the picture (edge capture/lock cluster, the
/// landscape back button): sidebar fill, hairline, 10 px corners, soft drop.
final class RoomOverlaySquareButton extends StatelessWidget {
  const RoomOverlaySquareButton({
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
  final String label;
  final VoidCallback? onPressed;
  final bool selected;
  final double size;
  final double iconSize;
  final DsSide tooltipSide;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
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
          final fill = selected
              ? RoomChrome.ink
              : hot
              ? (pressed ? RoomChrome.washPressed : const Color(0x33FFFFFF))
              : RoomChrome.scrimControl;
          final glyph = !enabled
              ? RoomChrome.inkDisabled
              : selected
              ? const Color(0xFF000000)
              : RoomChrome.ink;
          return Container(
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(size * 0.28),
              border: Border.all(color: selected ? const Color(0x00000000) : RoomChrome.controlBorder),
              boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 14, offset: Offset(0, 4))],
            ),
            foregroundDecoration: focused
                ? BoxDecoration(
                    border: Border.all(color: RoomChrome.ink, width: 1.5),
                    borderRadius: BorderRadius.circular(size * 0.28),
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

/// The room bar floating at the top-left of immersive shapes: avatar, name
/// with live mark, title, and the follow verb. A fullscreen room's follow
/// surface lives here.
final class RoomOverlayRoomBar extends ConsumerWidget {
  const RoomOverlayRoomBar({this.small = false, this.showFollow = true, super.key});

  final bool small;
  final bool showFollow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final detail = ref.watch(roomProvider.select((state) => state.room));
    if (detail == null) return const SizedBox.shrink();
    final anchor = (detail.anchor?.name ?? '').trim();
    final roomTitle = detail.content.title.trim();
    final name = anchor.isEmpty ? roomTitle : anchor;
    if (name.isEmpty) return const SizedBox.shrink();
    final subtitle = roomTitle.isEmpty || roomTitle == name ? '' : roomTitle;
    final avatar = (detail.anchor?.avatarUrl ?? detail.content.coverUrl).trim();
    final level = detail.anchor?.anchorLevel;
    final key = detail.ref.identityKey;
    final followed = ref.watch(
      followsProvider.select((follows) => follows.rooms.any((room) => room.ref.identityKey == key)),
    );
    final height = small ? 50.0 : 56.0;

    final identityRow = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: small ? 8 : 10,
      children: [
        DsAvatar(
          initials: avatarInitials(anchor.isEmpty ? name : anchor),
          image: avatar.isEmpty ? null : cachedImage(avatar, policy: ImageCachePolicies.avatar),
          size: small ? DsSize.xs : DsSize.sm,
          semanticLabel: anchor.isEmpty || anchor == name ? null : anchor,
        ),
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 1,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 5,
                children: [
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: small ? 13 : 14,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                        color: RoomChrome.ink,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                  if (level != null && level > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      height: 16,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: const Color(0x2EFFFFFF), borderRadius: BorderRadius.circular(5)),
                      child: Text(
                        'Lv.$level',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                          color: RoomChrome.ink,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                ],
              ),
              if (subtitle.isNotEmpty)
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: small ? 210 : 300),
                  child: Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: small ? 11 : 12,
                      height: 1.35,
                      color: RoomChrome.inkMuted,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    final identity = DsPressable(
      onPressed: () => unawaited(showRoomDetails(context)),
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: DecoratedBox(
            decoration: BoxDecoration(color: lit ? RoomChrome.washHover : null, borderRadius: BorderRadius.circular(8)),
            child: identityRow,
          ),
        );
      },
    );

    final followStyle =
        DsButtonStyle.solid(
          background: RoomChrome.accent,
          foreground: const Color(0xFFFFFFFF),
          brightness: Brightness.dark,
        ).merge(
          DsButtonStyle(
            height: small ? 30 : 34,
            padding: EdgeInsetsDirectional.only(start: small ? 8 : 10, end: small ? 10 : 12),
            borderRadius: BorderRadius.circular(small ? 8 : 9),
            gap: small ? 5 : 6,
            textStyle: TextStyle(
              fontSize: small ? 12 : 13,
              fontWeight: FontWeight.w600,
              height: 1.2,
              color: const Color(0xFFFFFFFF),
              decoration: TextDecoration.none,
            ),
          ),
        );

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: small ? 280 : 380),
      child: Container(
        height: height,
        padding: EdgeInsetsDirectional.only(start: small ? 5 : 6, end: small ? 6 : 8),
        decoration: BoxDecoration(
          color: const Color(0xB3000000),
          borderRadius: BorderRadius.circular(small ? 12 : 14),
          border: Border.all(color: RoomChrome.controlBorder),
          boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 16, offset: Offset(0, 4))],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: small ? 8 : 10,
          children: [
            Flexible(child: identity),
            if (showFollow)
              DsButton(
                variant: DsButtonVariant.primary,
                size: DsSize.sm,
                style: followStyle,
                onPressed: () => unawaited(toggleRoomFollow(context, ref)),
                leading: DsIcon(followed ? DsIcons.heart : DsIcons.heartPlus, size: small ? 14 : 16),
                child: Text(followed ? t.room.unfollow : t.room.follow),
              ),
          ],
        ),
      ),
    );
  }
}

/// The chat door floating at the top-right of fullscreen and landscape rooms:
/// chat glyph, word, and the unread/total count badge.
final class RoomOverlayChatButton extends ConsumerWidget {
  const RoomOverlayChatButton({required this.onPressed, this.active = false, this.small = false, super.key});

  final VoidCallback onPressed;
  final bool active;
  final bool small;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final count = ref.watch(roomChatProvider.select((messages) => messages.length));
    final badge = count > 99 ? '99+' : '$count';
    final height = small ? 34.0 : 40.0;
    final button = DsPressable(
      semanticLabel: t.room.chatTitle,
      selected: active,
      onPressed: onPressed,
      builder: (context, states, _) {
        final hovered = states.contains(WidgetState.hovered);
        final pressed = states.contains(WidgetState.pressed);
        final focused = states.contains(WidgetState.focused);
        final hot = hovered || focused;
        final fill = active
            ? RoomChrome.ink
            : hot
            ? (pressed ? RoomChrome.washPressed : const Color(0x33FFFFFF))
            : RoomChrome.scrimControl;
        final ink = active ? const Color(0xFF000000) : RoomChrome.ink;
        final labelInk = active ? const Color(0xFF000000) : RoomChrome.ink;
        return Container(
          height: height,
          padding: EdgeInsetsDirectional.only(start: small ? 8 : 10, end: small ? 10 : 12),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(small ? 10 : 12),
            border: Border.all(color: active ? const Color(0x00000000) : RoomChrome.controlBorder),
            boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 14, offset: Offset(0, 4))],
          ),
          foregroundDecoration: focused
              ? BoxDecoration(
                  border: Border.all(color: RoomChrome.ink, width: 1.5),
                  borderRadius: BorderRadius.circular(small ? 10 : 12),
                )
              : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: small ? 5 : 7,
            children: [
              DsIcon(DsIcons.messageCircle, size: small ? 14 : 16, color: ink),
              Text(
                t.room.chatTitle,
                style: TextStyle(
                  fontSize: small ? 12 : 13,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                  color: labelInk,
                  decoration: TextDecoration.none,
                ),
              ),
              if (count > 0)
                Container(
                  constraints: BoxConstraints(minWidth: small ? 17 : 18),
                  height: small ? 17 : 18,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active ? const Color(0xFF000000) : RoomChrome.ink,
                    borderRadius: BorderRadius.circular(DsRadii.pill),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      height: 1.1,
                      color: active ? const Color(0xFFFFFFFF) : const Color(0xFF000000),
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
    return DsTooltip(message: t.room.chatTitle, excludeFromSemantics: true, child: button);
  }
}

/// Follow pill used in the chat column header.
final class RoomFollowButton extends ConsumerWidget {
  const RoomFollowButton({this.iconOnly = false, super.key});

  final bool iconOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final detail = ref.watch(roomProvider.select((state) => state.room));
    if (detail == null) return const SizedBox.shrink();
    final followed = ref.watch(
      followsProvider.select((follows) => follows.rooms.any((room) => room.ref.identityKey == detail.ref.identityKey)),
    );
    final variant = followed ? DsButtonVariant.secondary : DsButtonVariant.primary;
    if (iconOnly) {
      return DsTooltip(
        excludeFromSemantics: true,
        message: followed ? t.room.unfollow : t.room.follow,
        child: DsButton.icon(
          variant: variant,
          size: DsSize.sm,
          semanticLabel: followed ? t.room.unfollow : t.room.follow,
          onPressed: () => unawaited(toggleRoomFollow(context, ref)),
          icon: DsIcon(followed ? DsIcons.heart : DsIcons.heartPlus, size: theme.sizes.iconSm),
        ),
      );
    }
    return DsButton(
      variant: variant,
      size: DsSize.sm,
      onPressed: () => unawaited(toggleRoomFollow(context, ref)),
      leading: DsIcon(followed ? DsIcons.heart : DsIcons.heartPlus, size: theme.sizes.iconSm),
      child: Text(followed ? t.room.unfollow : t.room.follow),
    );
  }
}

/// The chat column's streamer header: the room identity, follow and the
/// column's fold verb, separated from the talk below by a hairline.
final class RoomChatHeader extends ConsumerWidget {
  const RoomChatHeader({
    this.onCollapse,
    this.collapseIcon = DsIcons.panelRightClose,
    this.showFollow = true,
    this.showCollapse = true,
    this.compact = false,
    super.key,
  });

  final VoidCallback? onCollapse;
  final DsIconData collapseIcon;
  final bool showFollow;
  final bool showCollapse;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(compact ? 10 : 12, compact ? 8 : 10, compact ? 6 : 8, compact ? 8 : 10),
        child: Row(
          spacing: 6,
          children: [
            const Expanded(child: RoomIdentityBar()),
            if (showFollow) const RoomFollowButton(),
            if (showCollapse && onCollapse != null)
              DsTooltip(
                message: t.room.collapseChat,
                excludeFromSemantics: true,
                child: DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  icon: DsIcon(collapseIcon, size: 16),
                  semanticLabel: t.room.collapseChat,
                  onPressed: onCollapse,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The slim rail the theater workspace keeps when the chat column is folded:
/// the way to unfold it, the chat mark with its count, and its vertical word.
final class RoomChatRail extends ConsumerWidget {
  const RoomChatRail({required this.onExpand, super.key});

  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final count = ref.watch(roomChatProvider.select((messages) => messages.length));
    final badge = count > 99 ? '99+' : '$count';
    final word = t.room.chatTitle;
    final vertical = word.split('').join('\n');
    return Container(
      width: 48,
      decoration: BoxDecoration(
        color: colors.surface,
        border: BorderDirectional(start: BorderSide(color: colors.border)),
      ),
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        spacing: 4,
        children: [
          DsTooltip(
            message: t.room.expandChat,
            excludeFromSemantics: true,
            child: DsButton.icon(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              icon: const DsIcon(DsIcons.panelRightOpen, size: 16),
              semanticLabel: t.room.expandChat,
              onPressed: onExpand,
            ),
          ),
          Container(width: 20, height: 1, color: colors.border),
          DsTooltip(
            message: t.room.chatTitle,
            excludeFromSemantics: true,
            child: SizedBox(
              width: 32,
              height: 32,
              child: DsPressable(
                semanticLabel: t.room.chatTitle,
                onPressed: onExpand,
                builder: (context, states, _) {
                  final hot = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: hot ? colors.hover : null,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: DsIcon(DsIcons.messageCircle, size: 16, color: colors.textMuted),
                      ),
                      if (count > 0)
                        Positioned(
                          top: -4,
                          right: -5,
                          child: Container(
                            constraints: const BoxConstraints(minWidth: 17),
                            height: 17,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: colors.accent,
                              borderRadius: BorderRadius.circular(DsRadii.pill),
                              border: Border.all(color: colors.surface, width: 2),
                            ),
                            child: Text(
                              badge,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                height: 1.1,
                                color: colors.onAccent,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
          if (vertical.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                vertical,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.25,
                  letterSpacing: 1,
                  color: colors.textSubtle,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
