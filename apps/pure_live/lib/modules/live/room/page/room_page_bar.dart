part of 'room_page.dart';

/// The follows the room page reads (the follow button's watched list).
final followsRoomProvider = Provider<List<LiveRoom>>((ref) {
  ref.watch(followsProvider);
  return ref.read(followsProvider).rooms;
});

/// The room page's app bar — the title bar, redesigned (the layout ledger's
/// twenty-first round): the avatar with two lines beside it, the anchor's
/// name over the platform and area; at the end the follow and — on a window
/// wide enough for them — the reference's system group (share, the details
/// door, the theme, the chat column's toggle) and, where the app draws its
/// own caption, the window's three buttons. A compact bar keeps the follow
/// and the window keys alone: the room's verbs live in the more container
/// there, and the bar answers "who and where" and nothing more.
/// On a desktop that draws its own caption the bar *is* the caption: the
/// identity block sits inside the drag band, so the page never stacks two
/// title bars.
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
        56,
        math.max(
          scaler.scale(34),
          math.max(
            lineHeight(typography.bodyStrong) + 1 + lineHeight(typography.caption),
            lineHeight(typography.labelStrong) + 2 * DsSpace.s8,
          ),
        ),
      )
      .toDouble();
  var height = WindowClassScope.toolbarHeightOf(context);
  if (height < identityHeight) height = identityHeight;
  // The compact bar trims to follow plus the window keys (the reference's
  // own compact topbar): share and the details live in the more container,
  // the theme in the settings, and the column toggle folds itself away
  // under the wide breakpoint.
  final compact = facts.area.size.width < kPlaybackCompactBreakpoint;
  // The follow pill pins to the video area's right edge — the seam where the
  // docked chat column starts. The actions the row lays after the pill (the
  // verbs, then the window's own buttons) are measured here, and the spacer
  // between the pill and the verbs carries the difference, so the pill's end
  // lands on the seam. A verb added to the row is counted here too.
  final trailingAfterFollow =
      (compact ? 0.0 : 4 * 36.0) + // share, details, theme, chat column
      (ownChrome ? DsSpace.s4 + 1.0 + 3 * 36.0 : 0.0) + // inset, divider, min/max/close
      DsSpace.s4; // the row's own trailing inset
  final followGap = math.max(0, chatColumnWidth - trailingAfterFollow);
  final leading = DsTooltip(
    message: t.common.back,
    side: DsSide.bottom,
    // The toolbar hands the leading slot the bar's exact height, so the
    // button stretches to it and its hover fill rides the full bar; the
    // actions row's buttons stay loose and inset. Center loosens the slot —
    // the same way the AppBar centers its own IconButton leadings.
    child: Center(
      child: ChromeIconButton(
        icon: DsIcons.arrowLeft,
        semanticLabel: t.common.back,
        tooltip: t.common.back,
        size: 36,
        onPressed: leave,
      ),
    ),
  );
  return AppBar(
    backgroundColor: colors.surface,
    surfaceTintColor: const Color(0x00000000),
    elevation: 0,
    automaticallyImplyLeading: false,
    toolbarHeight: height,
    leadingWidth: 36,
    leading: leading,
    titleSpacing: DsSpace.s4,
    // The identity block is the window's handle where the app draws its own
    // caption: the drag band wraps it, never a second title bar.
    title: ownChrome
        ? const SizedBox(
            width: double.infinity,
            child: WindowDragArea(child: RoomIdentityBar()),
          )
        : const RoomIdentityBar(),
    actions: [
      const _FollowPill(),
      SizedBox(width: followGap.toDouble()),
      if (!compact) ...[
        const _ShareButton(),
        DsTooltip(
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
  );
}

/// The bar's share verb (the reference's sys group head): the same share
/// sheet the more container's circle opens.
final class _ShareButton extends ConsumerWidget {
  const _ShareButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final detail = ref.watch(roomProvider.select((room) => room.room));
    return DsTooltip(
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

/// The follow action in the app bar: a labelled pill on a wide window, the
/// same pill on a phone (it gives way only if the header needs the room).
final class _FollowPill extends ConsumerWidget {
  const _FollowPill();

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
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: DsSpace.s4),
      child: DsButton(
        variant: followed ? DsButtonVariant.secondary : DsButtonVariant.primary,
        size: DsSize.sm,
        onPressed: () => unawaited(toggleRoomFollow(context, ref)),
        leading: DsIcon(followed ? DsIcons.heart : DsIcons.heartCrack, size: theme.sizes.iconSm),
        child: Text(followed ? t.room.unfollow : t.room.follow),
      ),
    );
  }
}

/// Shows or folds the chat column from the room bar — the live sites' panel
/// verb, beside share and more. Only the wide room has a column to fold.
final class _ChatColumnToggle extends ConsumerWidget {
  const _ChatColumnToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The column exists wherever the wide layout does (840 and up), not only
    // past the sidebar breakpoint: a viewer who folded the chat at 900 must
    // still be able to unfold it at 900.
    if (AdaptiveLayoutScope.of(context).area.size.width < kPlaybackWideBreakpoint) return const SizedBox.shrink();
    final open = !ref.watch(chatCollapsedProvider);
    return ChromeIconButton(
      icon: open ? DsIcons.panelRightClose : DsIcons.panelRightOpen,
      semanticLabel: open ? context.t.room.collapseChat : context.t.room.expandChat,
      tooltip: open ? context.t.room.collapseChat : context.t.room.expandChat,
      size: 36,
      onPressed: () {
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
/// window and carries the way back, minimize / maximize / close, so the mode
/// reads as a real window over the picture. It carries no title. Its ink stays on the video's own
/// dark palette — the theme's text would vanish on the black stage.
final class _WindowFullscreenCaption extends ConsumerWidget {
  const _WindowFullscreenCaption({required this.onBack});

  /// Leaves the mode; the caption's back arrow walks the same way out the
  /// Escape key and the bar's verbs do.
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
              // No title here: the identity capsule under the strip already
              // names the room — the anchor, the platform and the follow — and
              // two lines that both say whose room this is read as two
              // headers. The space between stays the window's handle.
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
