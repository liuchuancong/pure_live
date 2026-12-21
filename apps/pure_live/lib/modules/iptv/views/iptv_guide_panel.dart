import 'dart:async' show Timer, unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_iptv/live_iptv.dart';
import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/iptv/library/iptv_controller.dart' show iptvLibraryProvider;
import 'package:pure_live/modules/iptv/reminders/iptv_reminders.dart'
    show IptvReminder, IptvReminderToggle, iptvRemindersProvider;
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/shared.dart' show LiveWindow, PlMotion;
import 'package:pure_live/shared/widgets/app_panel.dart';

/// Opens the channel's guide: one day of programmes, the one on air marked
/// with its progress, the past ones replayable where the playlist offers
/// catch-up. The panel closes before replaying, so the picture is never
/// covered by the list it was chosen from.
Future<void> showIptvGuide(
  BuildContext context, {
  required IptvChannel channel,
  required EpgProgramme? catchup,
  required Future<void> Function(EpgProgramme programme) onCatchup,
  required Future<void> Function() onBackToLive,
}) => showAppPanel<void>(
  context: context,
  builder: (context) => AppPanel(
    title: Text(context.t.iptv.guideTitle),
    // The day's table scrolls itself (a day can hold hundreds of rows);
    // a wrapping scroll view would eager-build all of them on open.
    scrollable: false,
    child: IptvGuidePanel(channel: channel, catchup: catchup, onCatchup: onCatchup, onBackToLive: onBackToLive),
  ),
);

/// Whether [programme] can be replayed on [channel], from the playlist's
/// own catch-up attributes and the archive window.
IptvCatchupAvailability catchupAvailabilityOf(IptvChannel channel, EpgProgramme programme, {DateTime? now}) =>
    evaluateIptvCatchupAvailability(
      programmeStop: programme.stop,
      now: now ?? DateTime.now(),
      mode: channel.entry.catchupMode,
      source: channel.entry.catchupSource,
      days: double.tryParse(channel.entry.catchupDays?.trim() ?? ''),
      catchupId: programme.catchupId,
    );

/// The URL that replays [programme] on [channel], or null when the playlist
/// offers no usable catch-up for it.
String? catchupUrlOf(IptvChannel channel, EpgProgramme programme) {
  final now = DateTime.now();
  if (!programme.stop.toUtc().isBefore(now.toUtc())) return null;
  if (catchupAvailabilityOf(channel, programme, now: now) != IptvCatchupAvailability.available) return null;
  try {
    return buildIptvCatchupUrl(
      originalUrl: channel.entry.url,
      start: programme.start,
      stop: programme.stop,
      mode: channel.entry.catchupMode,
      source: channel.entry.catchupSource,
      catchupId: programme.catchupId,
    );
  } on Object {
    return null;
  }
}

/// The channel's guide as one column: a day's programmes, the one on air
/// marked with its progress, and the past ones replayable where the playlist
/// offers catch-up. The panel closes before replaying, so the picture is never
/// covered by the list its programme was chosen from.
/// The minute's clock is its own: the panel re-paints once a minute while it
/// is up (the progress and the "on air" mark move with the clock, not with a
/// reload).
final class IptvGuidePanel extends ConsumerStatefulWidget {
  const IptvGuidePanel({
    required this.channel,
    required this.catchup,
    required this.onCatchup,
    required this.onBackToLive,
    this.docked = false,
    super.key,
  });

  final IptvChannel channel;
  final EpgProgramme? catchup;
  final Future<void> Function(EpgProgramme programme) onCatchup;
  final Future<void> Function() onBackToLive;

  /// True when docked beside the video in a fixed-height sidebar rather than
  /// presented in a modal sheet: scrolls its own list and never pops a route.
  final bool docked;

  @override
  ConsumerState<IptvGuidePanel> createState() => _IptvGuidePanelState();
}

final class _IptvGuidePanelState extends ConsumerState<IptvGuidePanel> {
  late DateTime _day = iptvStartOfDay(DateTime.now());
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // A minute is the guide's own resolution: the on-air mark and the
    // progress bar move without a provider rebuild.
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
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    // The remote's stepper and the rows' verbs: on a TV the small controls
    // take the standard size and the larger glyph — the room top bar's rule
    // for a control the focus ring has to be read around from the sofa.
    final tv = ref.watch(adaptiveDeviceProvider.select((device) => device.isTv));
    final controlSize = tv ? DsSize.md : DsSize.sm;
    final glyphSize = tv ? 20.0 : 16.0;
    final library = ref.watch(iptvLibraryProvider).value;
    final now = DateTime.now();
    final nextDay = DateTime(_day.year, _day.month, _day.day + 1);
    final schedule =
        library?.schedule(widget.channel, from: _day, span: nextDay.difference(_day)) ?? const <EpgProgramme>[];
    final Widget scheduleBody;
    if (library == null) {
      // A still-opening library is not an empty guide: the honest word here
      // is the wait, or a deep-link open would read 「暂无节目单」 for a
      // beat before the real rows land (the recent page's null-value rule).
      scheduleBody = const Center(child: DsSpinner());
    } else if (library.guideKeyFor(widget.channel) == null) {
      scheduleBody = Center(
        child: DsEmptyState(icon: const DsIcon(DsIcons.calendarDays), title: Text(t.iptv.noGuide)),
      );
    } else if (schedule.isEmpty) {
      scheduleBody = Center(
        child: DsEmptyState(icon: const DsIcon(DsIcons.calendarDays), title: Text(t.iptv.guideEmpty)),
      );
    } else {
      // Both hosts lazy-build: docked panels pin to the surface's bottom
      // edge, dialog panels take the sheet's share — a day can hold
      // hundreds of rows and eager-building them stalls the open. On phones
      // the gesture bar would cover the last rows, so the list keeps the
      // inset clear.
      scheduleBody = ListView.builder(
        padding: EdgeInsets.only(bottom: math.max(DsSpace.s12, MediaQuery.paddingOf(context).bottom)),
        itemCount: schedule.length,
        itemBuilder: (context, index) => IptvGuideRow(
          channel: widget.channel,
          programme: schedule[index],
          now: now,
          catchup: widget.catchup,
          onCatchup: _play,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s4, vertical: DsSpace.s3),
          decoration: DsBoxDecoration(
            color: colors.control,
            borderRadius: BorderRadius.circular(theme.radii.control(theme.sizes.md)),
          ),
          child: Row(
            spacing: DsSpace.s4,
            children: [
              DsTooltip(
                // The button already speaks its own label; the tip is for
                // the pointer, not a second thing to hear.
                excludeFromSemantics: true,
                message: t.iptv.previousDay,
                child: DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: controlSize,
                  semanticLabel: t.iptv.previousDay,
                  onPressed: () => setState(() => _day = DateTime(_day.year, _day.month, _day.day - 1)),
                  icon: DsIcon(DsIcons.chevronLeft, size: glyphSize),
                ),
              ),
              Expanded(
                child: Text(
                  iptvDayLabel(t, _day, now),
                  textAlign: TextAlign.center,
                  style: theme.typography.bodyStrong.copyWith(color: colors.text),
                ),
              ),
              DsTooltip(
                // The button already speaks its own label; the tip is for
                // the pointer, not a second thing to hear.
                excludeFromSemantics: true,
                message: t.iptv.nextDay,
                child: DsButton.icon(
                  variant: DsButtonVariant.ghost,
                  size: controlSize,
                  semanticLabel: t.iptv.nextDay,
                  onPressed: () => setState(() => _day = nextDay),
                  icon: DsIcon(DsIcons.chevronRight, size: glyphSize),
                ),
              ),
            ],
          ),
        ),
        if (widget.catchup != null)
          DsButton(
            variant: DsButtonVariant.secondary,
            leading: const DsIcon(DsIcons.radio, size: 16),
            onPressed: () => unawaited(_backToLive()),
            child: Text(t.iptv.backToLive),
          ),
        Expanded(child: scheduleBody),
      ],
    );
  }

  Future<void> _play(EpgProgramme programme) async {
    if (!widget.docked) Navigator.of(context).pop();
    await widget.onCatchup(programme);
  }

  Future<void> _backToLive() async {
    if (!widget.docked) Navigator.of(context).pop();
    await widget.onBackToLive();
  }
}

/// A programme's two clocks, one above the other: when it starts and when it
/// ends. The guide page's rows and the player's 换台 panel both read the same
/// day's schedule, so they state each of its times in this one place — the
/// EPG's own record is `start` / `end` / `title`, three fields, and a row that
/// writes the start twice is the row inventing the duplication.
final class IptvProgrammeTimes extends StatelessWidget {
  const IptvProgrammeTimes({required this.start, required this.stop, this.live = false, super.key});

  /// When the programme begins.
  final DateTime start;

  /// When it ends.
  final DateTime stop;

  /// Whether it is on now: the live row's start takes the accent, as its own
  /// title does.
  final bool live;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 42),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DsSpace.s3,
        children: [
          Text(
            iptvClockLabel(start),
            style: theme.typography.numeric(
              theme.typography.caption.copyWith(
                color: live ? colors.accent : colors.textMuted,
                fontWeight: live ? FontWeight.w600 : null,
              ),
            ),
          ),
          Text(
            iptvClockLabel(stop),
            style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textSubtle)),
          ),
        ],
      ),
    );
  }
}

/// One programme: its clock, its name (and subtitle), the on-air progress,
/// and the action its phase offers — the replay button where the provider
/// allows one, the reminder toggle for one that has not started yet.
///
/// The guide is where a reminder is set, which is also how the reference does
/// it; the button says which way it stands (预约 / 取消预约) so the row answers
/// 「have I already booked this」 without the viewer having to open the 换台
/// panel over the picture to find out.
final class IptvGuideRow extends ConsumerWidget {
  const IptvGuideRow({
    required this.channel,
    required this.programme,
    required this.now,
    required this.catchup,
    required this.onCatchup,
    super.key,
  });

  final IptvChannel channel;
  final EpgProgramme programme;
  final DateTime now;
  final EpgProgramme? catchup;
  final Future<void> Function(EpgProgramme programme) onCatchup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    // The row's verb grows with the panel's stepper on a TV.
    final actionSize = ref.watch(adaptiveDeviceProvider.select((device) => device.isTv)) ? DsSize.md : DsSize.sm;
    final phase = classifyIptvProgramme(start: programme.start, stop: programme.stop, now: now);
    final live = phase == IptvProgrammePhase.live;
    final replaying = catchup != null && catchup!.start == programme.start && catchup!.stop == programme.stop;
    final available = phase == IptvProgrammePhase.catchup && catchupUrlOf(channel, programme) != null;
    final booked =
        phase == IptvProgrammePhase.scheduled &&
        ref.watch(iptvRemindersProvider).any((reminder) => reminder.isFor(channel.id, programme.start));
    final subtitle = programme.subtitle?.trim() ?? '';
    final total = programme.stop.difference(programme.start);
    final progress = live && total > Duration.zero
        ? (now.difference(programme.start).inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0)
        : null;
    // The on-air row wears a quiet accent ground — the module's mark for
    // "this one is playing right now", shared with the channel list's tally.
    final marked = live || replaying;
    final details = Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s4,
        children: [
          Text(
            programme.title.isEmpty ? '—' : programme.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.body.copyWith(
              color: live || replaying ? colors.text : colors.textMuted,
              fontWeight: live || replaying ? FontWeight.w600 : null,
            ),
          ),
          if (subtitle.isNotEmpty)
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(color: colors.textSubtle),
            ),
          if (live) ...[
            if (progress case final value?) DsProgressBar(value: value, semanticLabel: t.iptv.onAir),
            Text(t.iptv.onAir, style: theme.typography.caption.copyWith(color: colors.accent)),
          ] else if (replaying)
            Text(t.iptv.playingCatchup, style: theme.typography.caption.copyWith(color: colors.accent))
          else if (phase == IptvProgrammePhase.scheduled)
            Text(t.iptv.upNext, style: theme.typography.caption.copyWith(color: colors.textSubtle)),
        ],
      ),
    );
    final Widget? action;
    if (available) {
      action = DsButton(
        variant: DsButtonVariant.secondary,
        size: actionSize,
        onPressed: () => unawaited(onCatchup(programme)),
        child: Text(t.iptv.catchup),
      );
    } else if (phase == IptvProgrammePhase.scheduled) {
      action = DsButton(
        // The same press that books the reminder clears it, and the
        // button's own fill says which of the two it is about to do.
        variant: booked ? DsButtonVariant.primary : DsButtonVariant.secondary,
        size: actionSize,
        onPressed: () => unawaited(toggleIptvReminder(context, ref, channel, programme)),
        child: Text(booked ? t.iptv.reminderCancelAction : t.iptv.reminderAction),
      );
    } else if (phase == IptvProgrammePhase.catchup) {
      action = Text(t.iptv.catchupUnavailable, style: theme.typography.caption.copyWith(color: colors.textSubtle));
    } else {
      action = null;
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow =
            constraints.maxWidth < LiveWindow.sheet || AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;
        final clock = IptvProgrammeTimes(start: programme.start, stop: programme.stop, live: live);
        return AnimatedContainer(
          duration: PlMotion.of(context).tone,
          curve: PlMotion.of(context).toneCurve,
          margin: const EdgeInsets.fromLTRB(DsSpace.s4, DsSpace.s3, DsSpace.s4, DsSpace.s3),
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s8),
          decoration: DsBoxDecoration(
            color: marked ? colors.accentTint : null,
            borderRadius: BorderRadius.circular(10),
            shadows: marked ? [DsShadow.innerRing(colors.accent.withValues(alpha: 0.35))] : const [],
          ),
          child: narrow
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: DsSpace.s8,
                  children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: DsSpace.s12, children: [clock, details]),
                    if (action != null) Align(alignment: AlignmentDirectional.centerEnd, child: action),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s12,
                  children: [clock, details, ?action],
                ),
        );
      },
    );
  }
}

/// Books or clears the reminder for [programme], then says which happened. The
/// day's row and the 换台 panel's programme column are the module's two places
/// that offer this one action, so both go through here and answer in the same
/// words.
Future<void> toggleIptvReminder(
  BuildContext context,
  WidgetRef ref,
  IptvChannel channel,
  EpgProgramme programme,
) async {
  final t = context.t;
  final result = await ref
      .read(iptvRemindersProvider.notifier)
      .toggle(
        IptvReminder(channelId: channel.id, title: programme.title, start: programme.start, stop: programme.stop),
      );
  if (!context.mounted) return;
  final (title, status) = switch (result) {
    IptvReminderToggle.set => (t.iptv.reminderSet(title: programme.title), DsStatus.success),
    IptvReminderToggle.cleared => (t.iptv.reminderRemoved, DsStatus.neutral),
    IptvReminderToggle.refused => (t.iptv.reminderAlreadyStarted, DsStatus.warning),
    IptvReminderToggle.capped => (t.iptv.reminderCapReached, DsStatus.warning),
  };
  showDsToast(context: context, title: title, status: status);
}

/// The instant [time]'s day begins, in the device's own calendar.
DateTime iptvStartOfDay(DateTime time) => DateTime(time.year, time.month, time.day);

/// A day's name in the guide's own words: 今天, 昨天, then the month and day.
String iptvDayLabel(Translations t, DateTime day, DateTime now) {
  String two(int value) => value.toString().padLeft(2, '0');
  final today = iptvStartOfDay(now);
  if (day == today) return t.iptv.today;
  if (day == DateTime(today.year, today.month, today.day - 1)) return t.iptv.yesterday;
  return '${two(day.month)}-${two(day.day)}';
}

/// A programme's clock, `HH:mm` in the viewer's time.
String iptvClockLabel(DateTime time) {
  final local = time.toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(local.hour)}:${two(local.minute)}';
}
