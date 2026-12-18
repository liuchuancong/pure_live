part of 'room_page.dart';

/// The window fullscreen's own Windows caption: a dark drag band that moves the
/// window and carries the way back, minimize / maximize / close.
final class _WindowFullscreenCaption extends ConsumerWidget {
  const _WindowFullscreenCaption({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    const ink = OnVideoColors.foreground;
    final detail = ref.watch(roomProvider.select((state) => state.room));
    final roomTitle = (detail?.content.title ?? '').trim();
    final anchor = (detail?.anchor?.name ?? '').trim();
    final title = roomTitle.isEmpty ? anchor : roomTitle;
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
              if (title.isNotEmpty)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 4, end: 12),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                          color: ink,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                  ),
                )
              else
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
