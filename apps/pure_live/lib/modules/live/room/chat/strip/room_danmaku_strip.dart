part of '../messages/room_chat.dart';

/// The compact window's bottom danmaku list: recent room messages, newest at
/// the bottom, without the full panel's tabs, notices or composer.
final class RoomDanmakuStrip extends ConsumerWidget {
  const RoomDanmakuStrip({this.onVideo = false, super.key});

  final bool onVideo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chat = ref.watch(roomChatProvider);
    final standing = ref.watch(roomProvider.select((state) => state.chat));
    final room = ref.watch(roomProvider.select((state) => state.room));
    final lines = chat
        .where((message) => message.type != LiveMessageType.superChat && !isStandaloneBadgeEcho(message))
        .toList(growable: false);
    // On the picture an empty strip is noise: hide it instead of drawing an
    // empty-state line over the video.
    if (onVideo && lines.isEmpty) return const SizedBox.shrink();
    final colors = DsTheme.colorsOf(context);
    final emptyStyle = DsTheme.of(context).typography.caption
        .copyWith(color: onVideo ? OnVideoColors.inkMuted : colors.textMuted);
    final empty = Padding(
      padding: const EdgeInsets.all(DsSpace.s12),
      child: switch (standing.status) {
        RoomChatStatus.connecting => DsSpinner(
          style: DsSpinnerStyle(size: 16, color: onVideo ? OnVideoColors.foreground : null),
        ),
        RoomChatStatus.failed => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                context.t.room.chatFailedTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: emptyStyle,
              ),
            ),
            if (onVideo)
              PlayerBarButton(
                icon: DsIcons.rotateCcw,
                label: context.t.common.retry,
                onPressed: () => unawaited(ref.read(roomProvider.notifier).retryChat()),
              )
            else
              DsTooltip(
                message: context.t.common.retry,
                excludeFromSemantics: true,
                child: DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  onPressed: () => unawaited(ref.read(roomProvider.notifier).retryChat()),
                  icon: const DsIcon(DsIcons.rotateCcw),
                  semanticLabel: context.t.common.retry,
                ),
              ),
          ],
        ),
        RoomChatStatus.unsupported => Text(context.t.room.chatUnsupported, style: emptyStyle),
        _ => Text(context.t.room.noChat, style: emptyStyle),
      },
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: onVideo ? OnVideoColors.clear : colors.surface,
        border: onVideo ? null : Border(top: BorderSide(color: colors.border)),
      ),
      child: lines.isEmpty
          ? onVideo
                ? Align(alignment: Alignment.bottomCenter, child: empty)
                : Center(child: empty)
          // A bare reversed list, unlike the chat feed's held copy: scrolling
          // up here lets an arrival push the read row by one line height. In
          // this compact strip the drift is the accepted cost of the feed's
          // simpler shape — the tall chat column is where reading is meant
          // to happen, and that one holds its lines.
          : ListView.builder(
              reverse: true,
              padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s8, DsSpace.s6, DsSpace.s8, DsSpace.s8),
              itemCount: lines.length,
              itemBuilder: (context, index) {
                final message = lines[lines.length - 1 - index];
                final above = index + 1 < lines.length ? lines[lines.length - 2 - index] : null;
                return _ChatLine(
                  message: message,
                  anchorName: room?.anchor?.name ?? '',
                  platform: room?.ref.platform ?? '',
                  repeats: above != null && _continuesSpeaker(above, message),
                  onVideo: onVideo,
                );
              },
            ),
    );
  }
}
