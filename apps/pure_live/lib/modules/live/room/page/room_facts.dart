import 'dart:async' show Timer;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/room/controller/room_controller.dart';
import 'package:pure_live/shared/player/on_video_colors.dart';
import 'package:pure_live/shared/utils/audience_format.dart';

final class RoomFacts extends ConsumerWidget {
  const RoomFacts({this.onVideo = false, this.style, super.key});

  final bool onVideo;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(roomProvider.select((room) => room.room));
    if (detail == null) return const SizedBox.shrink();
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final t = context.t;
    final ink = onVideo ? OnVideoColors.inkSubtle : colors.textMuted;
    final caption = style ?? theme.typography.caption.copyWith(color: ink);
    final number = theme.typography.numeric(caption).copyWith(fontWeight: FontWeight.w700);
    final viewers = detail.audience.onlineViewers ?? detail.audience.totalViewers;
    final audience = AudienceFormat.format(viewers);
    return Text.rich(
      TextSpan(
        style: caption,
        children: [
          if (audience.isNotEmpty) ...[TextSpan(text: audience, style: number), const TextSpan(text: ' ')],
          TextSpan(text: t.room.statViewers),
          TextSpan(text: ' · ${t.room.statWatched} '),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: _RoomWatchedClock(style: number),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

final class _RoomWatchedClock extends ConsumerStatefulWidget {
  const _RoomWatchedClock({required this.style});

  final TextStyle style;

  @override
  ConsumerState<_RoomWatchedClock> createState() => _RoomWatchedClockState();
}

final class _RoomWatchedClockState extends ConsumerState<_RoomWatchedClock> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final startedAt = ref.watch(roomProvider.select((room) => room.watchStartedAt));
    final elapsed = DateTime.now().difference(startedAt);
    String two(int value) => value.toString().padLeft(2, '0');
    final clock = elapsed.isNegative
        ? '00:00:00'
        : '${two(elapsed.inHours)}:${two(elapsed.inMinutes.remainder(60))}:${two(elapsed.inSeconds.remainder(60))}';
    return Text(clock, style: widget.style);
  }
}
