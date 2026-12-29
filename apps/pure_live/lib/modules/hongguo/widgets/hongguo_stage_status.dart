import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/modules/hongguo/covers/hongguo_covers.dart' show hongguoCoverImage;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart';

/// One recovery verb on the stage status pane: exactly one is drawn as
/// `primary`, the rest as quiet `secondary`/`ghost` buttons.
final class HongguoStageAction {
  const HongguoStageAction({required this.label, required this.onPressed, this.variant = DsButtonVariant.secondary});

  final String label;
  final VoidCallback onPressed;
  final DsButtonVariant variant;
}

/// The stage loading / buffering / error layer: drawn BETWEEN the top bar and
/// the bottom Dock, over an HEIC-safe `hongguoCoverImage` backdrop with an
/// opaque dark scrim (never a translucent veil over buttons), and its content
/// centered inside a `SingleChildScrollView` so a short landscape stage never
/// clips the recovery buttons. Always sits on `OnVideoColors.ground` and uses
/// a local dark `DsTheme` so button text and muted copy are white-on-dark.
final class HongguoStageStatus extends StatelessWidget {
  const HongguoStageStatus({
    required this.title,
    this.cover = '',
    this.reason,
    this.busy = false,
    this.mark = DsIcons.circleAlert,
    this.actions = const [],
    super.key,
  });

  final String title;
  final String cover;
  final String? reason;
  final bool busy;
  final DsIconData mark;
  final List<HongguoStageAction> actions;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final darkTheme = theme.copyWith(brightness: Brightness.dark);
    return ColoredBox(
      color: OnVideoColors.ground,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (cover.isNotEmpty)
            Positioned.fill(
              child: Image(
                image: hongguoCoverImage(cover),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => const SizedBox.shrink(),
              ),
            ),
          const Positioned.fill(
            child: IgnorePointer(child: ColoredBox(color: OnVideoColors.scrimDeep)),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(DsSpace.s16),
              child: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: DsTheme(
                    data: darkTheme,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: DsSpace.s12,
                      children: [
                        Center(
                          child: busy
                              ? const DsSpinner(style: DsSpinnerStyle(size: 28))
                              : DsIcon(mark, size: 28, color: OnVideoColors.inkMuted),
                        ),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.heading.copyWith(color: OnVideoColors.foreground),
                        ),
                        if (reason != null && reason!.isNotEmpty)
                          Text(
                            reason!,
                            textAlign: TextAlign.center,
                            style: theme.typography.body.copyWith(color: OnVideoColors.inkMuted),
                          ),
                        if (actions.isNotEmpty)
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: DsSpace.s8,
                            runSpacing: DsSpace.s8,
                            children: [
                              for (final action in actions)
                                DsButton(
                                  variant: action.variant,
                                  size: DsSize.md,
                                  onPressed: action.onPressed,
                                  child: Text(action.label, maxLines: 1, overflow: TextOverflow.ellipsis),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
