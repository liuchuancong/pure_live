import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/hongguo/models/hongguo_models.dart' show HongguoEpisode;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart' show OnVideoColors;

/// Next-episode countdown card placed above the player Dock: one countdown
/// title line and the play-now / cancel-autoplay verbs, capped at 480px wide
/// with buttons wrapping on narrow windows and large text scales.
final class HongguoNextEpisodeNotice extends StatelessWidget {
  /// Creates the countdown card.
  const HongguoNextEpisodeNotice({
    required this.episode,
    required this.seconds,
    required this.onPlayNow,
    required this.onCancel,
    super.key,
  });

  /// The episode about to auto-play.
  final HongguoEpisode episode;

  /// Seconds left on the countdown; 0 when the timer is not ticking.
  final int seconds;

  /// Starts the next episode immediately and retires the card.
  final VoidCallback onPlayNow;

  /// Cancels auto-play and dismisses the card.
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final countdownText = seconds > 0
        ? '${t.hongguo.nextEpisodeCountdownTitle(index: episode.index)} · ${seconds}s'
        : t.hongguo.nextEpisodeCountdownTitle(index: episode.index);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
          decoration: BoxDecoration(
            color: OnVideoColors.solidBar.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: OnVideoColors.edge),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s6,
            children: [
              Text(
                countdownText,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: DsTheme.of(context).typography.caption.copyWith(color: OnVideoColors.foreground),
              ),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: DsSpace.s8,
                runSpacing: DsSpace.s4,
                children: [
                  DsButton(
                    variant: DsButtonVariant.primary,
                    size: DsSize.sm,
                    leading: const DsIcon(DsIcons.play, size: 14),
                    onPressed: onPlayNow,
                    child: Text(t.hongguo.playNowVerb),
                  ),
                  DsButton(
                    size: DsSize.sm,
                    onPressed: onCancel,
                    child: Text(t.hongguo.cancelAutoplayVerb),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
