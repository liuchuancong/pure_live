part of 'room_page.dart';

/// The follows the room page reads (the follow button's watched list).
final followsRoomProvider = Provider<List<LiveRoom>>((ref) {
  ref.watch(followsProvider);
  return ref.read(followsProvider).rooms;
});

/// Unified theater header bar for desktop wide & tablet landscape rooms.
/// Carries the room title, streamer/partition/facts identity, follow pill
/// aligned to the stage/chat seam, room tools and (on own-chrome desktops)
/// window caption controls in one 52px bar with a crisp 1px bottom hairline.
PreferredSizeWidget _roomAppBar(
  BuildContext context, {
  required DsColors colors,
  required bool ownChrome,
  required VoidCallback leave,
  double chatColumnWidth = 0,
}) {
  final t = context.t;
  final typography = DsTheme.of(context).typography;
  final facts = AdaptiveLayoutScope.of(context);
  final scaler = facts.window.textScaler;
  double lineHeight(TextStyle style) => scaler.scale(style.fontSize ?? 14) * (style.height ?? 1.4);
  final identityHeight = math
      .max(
        52,
        math.max(
          scaler.scale(34) + DsSpace.s12,
          math.max(
            lineHeight(typography.bodyStrong) + 1 + lineHeight(typography.caption) + DsSpace.s12,
            lineHeight(typography.labelStrong) + 2 * DsSpace.s8,
          ),
        ),
      )
      .toDouble();
  var height = WindowClassScope.toolbarHeightOf(context);
  if (height < identityHeight) height = identityHeight;
  final compact = facts.area.size.width < kPlaybackCompactBreakpoint;
  final trailingAfterFollow =
      (compact ? 0.0 : 5 * 36.0) + // switch room, share, details, theme, chat column
      (ownChrome ? DsSpace.s4 + 1.0 + 3 * 36.0 : 0.0) + // inset, divider, min/max/close
      DsSpace.s4; // the row's own trailing inset
  final followGap = math.max(0, chatColumnWidth - trailingAfterFollow).toDouble();
  // No outer tooltip: ChromeIconButton carries its own (same side), and a
  // second wrapper would read the word twice and pop two overlays.
  final leading = Center(
    child: ChromeIconButton(
      icon: DsIcons.arrowLeft,
      semanticLabel: t.common.back,
      tooltip: t.common.back,
      size: 36,
      onPressed: leave,
    ),
  );
  return AppBar(
    backgroundColor: colors.surface,
    surfaceTintColor: const Color(0x00000000),
    elevation: 0,
    automaticallyImplyLeading: false,
    toolbarHeight: height,
    leadingWidth: 40,
    leading: leading,
    titleSpacing: DsSpace.s4,
    title: ownChrome
        ? const SizedBox(
            width: double.infinity,
            child: WindowDragArea(child: RoomIdentityBar()),
          )
        : const RoomIdentityBar(),
    actions: [
      const _FollowPill(),
      SizedBox(width: followGap),
      if (!compact) ...[
        const _SwitchRoomButton(),
        const _ShareButton(),
        DsTooltip(
          // The button already speaks its own label; the tip is for the
          // pointer, not a second thing to hear.
          excludeFromSemantics: true,
          message: t.room.detailsHint,
          side: DsSide.bottom,
          child: ChromeIconButton(
            icon: DsIcons.badgeInfo,
            semanticLabel: t.room.detailsHint,
            tooltip: t.room.detailsHint,
            size: 36,
            onPressed: () => unawaited(showRoomDetails(context)),
          ),
        ),
        const ThemeModeToggle(size: 36),
        const _ChatColumnToggle(),
      ],
      if (ownChrome) ...[
        const SizedBox(width: DsSpace.s4),
        const SizedBox(height: 16, child: DsDivider.vertical()),
        const WindowCaptionControls(height: 36),
      ],
      const SizedBox(width: DsSpace.s4),
    ],
    bottom: PreferredSize(
      preferredSize: const Size.fromHeight(1),
      child: ColoredBox(
        color: colors.border,
        child: const SizedBox(height: 1, width: double.infinity),
      ),
    ),
  );
}

/// Theme-adapted 38px window chrome strip for narrow desktop rooms in compact
/// landscape stack: carries back, drag band (plus fallback room title when the
/// info bar below is hidden for height), and window caption keys. Room tools
/// float at the video stage's top-right corner instead.
final class _CompactDarkChrome extends StatelessWidget {
  const _CompactDarkChrome({required this.onLeave, required this.ownChrome, this.showTitle = false});

  final VoidCallback onLeave;
  final bool ownChrome;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    const height = kCompactDesktopChromeHeight;
    final middle = showTitle ? const _CompactChromeTitle() : const SizedBox.expand();
    return ColoredBox(
      color: colors.surface,
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            ChromeIconButton(
              semanticLabel: t.common.back,
              tooltip: t.common.back,
              icon: DsIcons.arrowLeft,
              size: height,
              onPressed: onLeave,
            ),
            Expanded(child: ownChrome ? WindowDragArea(child: middle) : middle),
            if (ownChrome) const WindowCaptionControls(height: height),
            const SizedBox(width: DsSpace.s4),
          ],
        ),
      ),
    );
  }
}

/// Fallback room title shown in the compact strip only when height pressure
/// hides [_RoomInlineInfoBar], avoiding duplicate titles in normal height.
final class _CompactChromeTitle extends ConsumerWidget {
  const _CompactChromeTitle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = DsTheme.colorsOf(context);
    final detail = ref.watch(roomProvider.select((room) => room.room));
    if (detail == null) return const SizedBox.expand();
    final anchor = (detail.anchor?.name ?? '').trim();
    final roomTitle = detail.content.title.trim();
    final title = roomTitle.isEmpty ? anchor : roomTitle;
    if (title.isEmpty) return const SizedBox.expand();
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: DsSpace.s8, end: DsSpace.s6),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DsTheme.of(context).typography.caption.copyWith(color: colors.text, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// Computes the estimated height of [_RoomInlineInfoBar] for layout budgeting
/// so large system text scales cleanly without clipping or overflow.
double _inlineInfoBarHeight(BuildContext context) {
  final typography = DsTheme.of(context).typography;
  final scaler = AdaptiveLayoutScope.of(context).window.textScaler;
  double lineHeight(TextStyle style) => scaler.scale(style.fontSize ?? 14) * (style.height ?? 1.45);
  final content = math.max(scaler.scale(38), lineHeight(typography.bodyStrong) + 4 + lineHeight(typography.caption));
  return math.max(66, content + DsSpace.s20 + 2).toDouble();
}

/// Theme-adapted streamer header bar placed above the ratio-fitted video stage
/// in narrow desktop & phone/tablet portrait rooms. On mobile (without desktop
/// chrome), it also carries the leading back action; room tools float at the
/// video stage's top-right corner.
final class _RoomInlineInfoBar extends StatelessWidget {
  const _RoomInlineInfoBar({required this.width, this.onLeave});

  final double width;
  final VoidCallback? onLeave;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final hasNav = onLeave != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          onLeave != null ? DsSpace.s4 : DsSpace.s12,
          DsSpace.s6,
          DsSpace.s12,
          DsSpace.s8,
        ),
        child: Row(
          spacing: DsSpace.s6,
          children: [
            if (onLeave != null)
              ChromeIconButton(
                icon: DsIcons.arrowLeft,
                semanticLabel: t.common.back,
                tooltip: t.common.back,
                size: 36,
                onPressed: onLeave,
              ),
            const Expanded(child: RoomIdentityBar()),
            _FollowPill(iconOnly: width < (hasNav ? 380 : 340)),
          ],
        ),
      ),
    );
  }
}

/// Top-right room switcher action: opens the room switcher directly without
/// burying it inside the overflow menu.
final class _SwitchRoomButton extends ConsumerWidget {
  const _SwitchRoomButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final detail = ref.watch(roomProvider.select((room) => room.room));
    return DsTooltip(
      // The button already speaks its own label; the tip is for the
      // pointer, not a second thing to hear.
      excludeFromSemantics: true,
      message: t.room.switchRoom,
      side: DsSide.bottom,
      child: ChromeIconButton(
        icon: DsIcons.arrowLeftRight,
        semanticLabel: t.room.switchRoom,
        tooltip: t.room.switchRoom,
        size: 36,
        onPressed: detail == null ? null : () => unawaited(openRoomSwitcher(context, ref, current: detail)),
      ),
    );
  }
}

/// The bar's share verb.
final class _ShareButton extends ConsumerWidget {
  const _ShareButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final detail = ref.watch(roomProvider.select((room) => room.room));
    return DsTooltip(
      // The button already speaks its own label; the tip is for the
      // pointer, not a second thing to hear.
      excludeFromSemantics: true,
      message: t.room.share,
      side: DsSide.bottom,
      child: ChromeIconButton(
        icon: DsIcons.share2,
        semanticLabel: t.room.share,
        tooltip: t.room.share,
        size: 36,
        onPressed: detail == null ? null : () => unawaited(shareRoom(context, detail)),
      ),
    );
  }
}

/// The follow action in the theater header and inline streamer info bar.
final class _FollowPill extends ConsumerWidget {
  const _FollowPill({this.iconOnly = false});

  final bool iconOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final detail = ref.watch(roomProvider.select((room) => room.room));
    if (detail == null) return const SizedBox.shrink();
    final followed = ref.watch(
      followsRoomProvider.select((follows) {
        final key = detail.ref.identityKey;
        return follows.any((followed_) => followed_.ref.identityKey == key);
      }),
    );
    if (iconOnly) {
      return DsTooltip(
        // The heart already speaks its own label; the tip is for the
        // pointer, not a second thing to hear.
        excludeFromSemantics: true,
        message: followed ? t.room.unfollow : t.room.follow,
        child: DsButton.icon(
          variant: followed ? DsButtonVariant.secondary : DsButtonVariant.primary,
          size: DsSize.sm,
          semanticLabel: followed ? t.room.unfollow : t.room.follow,
          onPressed: () => unawaited(toggleRoomFollow(context, ref)),
          icon: DsIcon(followed ? DsIcons.heart : DsIcons.heartPlus, size: theme.sizes.iconSm),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: DsSpace.s4),
      child: DsButton(
        variant: followed ? DsButtonVariant.secondary : DsButtonVariant.primary,
        size: DsSize.sm,
        onPressed: () => unawaited(toggleRoomFollow(context, ref)),
        leading: DsIcon(followed ? DsIcons.heart : DsIcons.heartPlus, size: theme.sizes.iconSm),
        child: Text(followed ? t.room.unfollow : t.room.follow),
      ),
    );
  }
}

/// Shows or folds the chat column from the theater header.
final class _ChatColumnToggle extends ConsumerWidget {
  const _ChatColumnToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (AdaptiveLayoutScope.of(context).area.size.width < kPlaybackWideBreakpoint) return const SizedBox.shrink();
    final open = !ref.watch(chatCollapsedProvider);
    return ChromeIconButton(
      icon: open ? DsIcons.panelRightClose : DsIcons.panelRightOpen,
      semanticLabel: open ? context.t.room.collapseChat : context.t.room.expandChat,
      tooltip: open ? context.t.room.collapseChat : context.t.room.expandChat,
      size: 36,
      onPressed: () {
        ref.read(roomSwitcherDockedProvider.notifier).close();
        if (open) {
          unawaited(ref.read(chatCollapsedProvider.notifier).set(value: true));
        } else {
          unawaited(ref.read(chatCollapsedProvider.notifier).set(value: false));
        }
      },
    );
  }
}

/// The window fullscreen's own Windows caption: a dark drag band that moves the
/// window and carries the way back, minimize / maximize / close.
final class _WindowFullscreenCaption extends ConsumerWidget {
  const _WindowFullscreenCaption({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    const ink = OnVideoColors.foreground;
    return ColoredBox(
      color: kPlayerStageColor,
      child: SizedBox(
        height: 40,
        child: WindowDragArea(
          child: Row(
            children: [
              WindowCaptionButton(
                semanticLabel: t.common.back,
                icon: DsIcons.arrowLeft,
                size: 40,
                ink: ink,
                onPressed: onBack,
              ),
              const Expanded(child: SizedBox.expand()),
              const WindowCaptionControls(height: 40, ink: ink),
              const SizedBox(width: DsSpace.s4),
            ],
          ),
        ),
      ),
    );
  }
}
