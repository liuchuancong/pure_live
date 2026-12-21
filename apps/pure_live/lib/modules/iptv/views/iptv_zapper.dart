import 'dart:async' show StreamSubscription, Timer, unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_iptv/live_iptv.dart';
import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/iptv/browse/iptv_browse_settings.dart';
import 'package:pure_live/modules/iptv/library/iptv_controller.dart' show iptvLibraryProvider;
import 'package:pure_live/modules/iptv/reminders/iptv_reminders.dart' show iptvRemindersProvider;
import 'package:pure_live/modules/iptv/views/iptv_group_rail.dart' show iptvGroupsListed;
import 'package:pure_live/modules/iptv/views/iptv_guide_panel.dart'
    show IptvProgrammeTimes, catchupAvailabilityOf, iptvStartOfDay, toggleIptvReminder;
import 'package:pure_live/modules/iptv/views/iptv_panels.dart' show IptvChannelLogo;
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart';
import 'package:pure_live/shared/shared.dart' show OnVideoColors, PlMotion, PlOnAirEqualizer, PlayerBarButton;

/// The width of the panel's group column, and of its channel column; the
/// day's list takes whatever the panel has left.
const double _kGroupColumnWidth = 132;
const double _kChannelColumnWidth = 212;

/// The narrowest panel that can still show the three levels side by side:
/// the two fixed columns, the gaps between them, and a day list wide enough
/// for a programme row — the time and title on one line, the 回看/提醒 verb at
/// its end. Narrower, the two fixed columns alone already outrun the panel.
const double _kThreeColumnMinWidth = _kGroupColumnWidth + _kChannelColumnWidth + DsSpace.s8 * 2 + 220;

/// The narrowest panel that can still show the channels and the day's
/// programmes side by side once the groups ride the channel level's head:
/// the channel column, the gap, and a day list wide enough for a programme
/// row. Below it one level shows at a time.
const double _kTwoColumnMinWidth = _kChannelColumnWidth + DsSpace.s8 + 220;

/// A group in the panel's first column: a real group of the library, or the
/// synthetic favourites entry the reference puts at the top.
typedef _Group = ({bool favourites, String? name});

/// The webtv reference's channel panel, drawn over the picture it changes:
/// groups, the open group's channels, and the selected channel's day.
///
/// The first column is where the viewer starts (their favourites first, then
/// the library's groups); the second is the same zapping order the remote
/// walks, so the panel and the up/down keys never disagree; the third is the
/// programme guide, where a past programme replays and a future one can be
/// set as a reminder. Choosing a channel switches the picture, choosing a
/// programme replays or reminds, and the panel closes first so the picture
/// is never covered by the list it was chosen from.
///
/// The three levels are a phone's two forms of the same list: side by side
/// while the panel is wide enough, and one level at a time below it — the
/// keys' left and right, or the segments above the list, still move between
/// them.
final class IptvZapper extends ConsumerStatefulWidget {
  /// The panel for [channel], the one playing now.
  const IptvZapper({
    required this.channel,
    required this.onPlayChannel,
    required this.onCatchup,
    required this.onClose,
    super.key,
  });

  /// The channel on screen when the panel opens.
  final IptvChannel channel;

  /// Plays live on [channel] — the same channel or another one.
  final void Function(IptvChannel channel) onPlayChannel;

  /// Replays a past programme on [channel].
  final Future<void> Function(IptvChannel channel, EpgProgramme programme) onCatchup;

  /// Closes the panel without changing anything.
  final VoidCallback onClose;

  @override
  ConsumerState<IptvZapper> createState() => _IptvZapperState();
}

final class _IptvZapperState extends ConsumerState<IptvZapper> {
  double get _rowHeight => 48 * (AdaptiveLayoutScope.textScalerOf(context).scale(14) / 14).clamp(1.0, double.infinity);

  double get _programmeRowHeight =>
      60 * (AdaptiveLayoutScope.textScalerOf(context).scale(14) / 14).clamp(1.0, double.infinity);

  /// The minute clock the guide panel and the compact bar keep: the
  /// on-air / catch-up / reminder split and the day's schedule are judged
  /// against now, and a panel parked open across a programme boundary
  /// would keep calling the old programme 回看 and the new one 预约 until a
  /// D-pad move happened to rebuild it.
  Timer? _minuteTick;

  final FocusNode _focus = FocusNode(debugLabel: 'iptv-zapper');
  final ScrollController _groupScroll = ScrollController();
  final ScrollController _channelScroll = ScrollController();
  final ScrollController _programmeScroll = ScrollController();

  /// One key per chip of the phone's group line, so a D-pad walk can bring
  /// the group it lands on into view — the same reveal the three-column
  /// rows get from their scroll controllers.
  final Map<int, GlobalKey> _chipKeys = <int, GlobalKey>{};

  /// Which column the keys move in: 0 groups, 1 channels, 2 programmes.
  int _column = 1;
  int _groupIndex = 0;
  int _channelIndex = 0;
  int _programmeIndex = 0;

  /// The panel's columns, cached against the library instance: a D-pad move
  /// rebuilds this widget, and re-sorting the groups and the open group's
  /// channels — re-reading the day's schedule with them — is work a move
  /// between two rows never needed. The library mutates in place, so its own
  /// changes stream is what drops the cache; the next build re-sorts.
  IptvLibrary? _memoLibrary;
  List<_Group>? _groupsCache;
  final Map<String, List<IptvChannel>> _channelsCache = <String, List<IptvChannel>>{};
  final Map<String, List<EpgProgramme>> _scheduleCache = <String, List<EpgProgramme>>{};
  StreamSubscription<void>? _changes;

  /// Binds the caches to [library], clearing them when the instance turns
  /// over and on every write through it.
  void _bindLibrary(IptvLibrary library) {
    if (identical(_memoLibrary, library)) return;
    _memoLibrary = library;
    _groupsCache = null;
    _channelsCache.clear();
    _scheduleCache.clear();
    unawaited(_changes?.cancel() ?? Future<void>.value());
    _changes = library.changes.listen(
      (_) {
        _groupsCache = null;
        _channelsCache.clear();
        _scheduleCache.clear();
      },
      onError: (Object _) {
        // A changes stream that dies leaves the columns on their last
        // sort; the next panel open re-binds and re-arms (the mirrors'
        // rule — an unhandled error would also cancel the subscription
        // for good, freezing the caches over the video).
      },
    );
  }

  /// The open library's groups, favourites entry first.
  List<_Group> _groupsOf(IptvLibrary library) {
    _bindLibrary(library);
    return _groupsCache ??= [
      if (library.zapSequence(favouritesOnly: true).channels.isNotEmpty) (favourites: true, name: null),
      // Listed by the module's one rule, so the panel's first column puts the
      // ungrouped bucket where the channel page's column and the guide's picker
      // do — the same three panes should not order the same groups three ways.
      for (final name in iptvGroupsListed(library.groupNames))
        if (!library.isGroupHidden(name)) (favourites: false, name: name),
    ];
  }

  /// The group's channels, in the order the remote walks.
  List<IptvChannel> _channelsOf(IptvLibrary library, _Group? group) {
    if (group == null) return const [];
    _bindLibrary(library);
    final key = group.favourites ? 'favourites' : 'group:${group.name ?? ''}';
    return _channelsCache[key] ??= library.zapSequence(group: group.name, favouritesOnly: group.favourites).channels;
  }

  /// The day's schedule for [channel], replayed from the cache while the
  /// panel moves between its rows.
  List<EpgProgramme> _dayScheduleOf(IptvLibrary library, IptvChannel channel, DateTime day) {
    _bindLibrary(library);
    final key = '${channel.id}@${day.millisecondsSinceEpoch}';
    return _scheduleCache[key] ??= library.schedule(channel, from: day, span: const Duration(days: 1));
  }

  @override
  void initState() {
    super.initState();
    _open();
    _minuteTick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
    // `_open` picks the rows but the lists are not in the tree yet, so the
    // scroll to them waits one frame — the same beat `_showColumn` keeps —
    // and the panel opens where the picture already is instead of at every
    // column's first row.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _reveal(_groupScroll, _groupIndex);
      _reveal(_channelScroll, _channelIndex);
      _reveal(_programmeScroll, _programmeIndex, height: _programmeRowHeight);
    });
  }

  @override
  void dispose() {
    _minuteTick?.cancel();
    unawaited(_changes?.cancel() ?? Future<void>.value());
    _focus.dispose();
    _groupScroll.dispose();
    _channelScroll.dispose();
    _programmeScroll.dispose();
    super.dispose();
  }

  /// Selects the playing channel's own group, channel and programme, so the
  /// panel opens where the picture already is.
  void _open() {
    final library = ref.read(iptvLibraryProvider).value;
    if (library == null) return;
    final now = DateTime.now();
    final groups = _groupsOf(library);
    if (groups.isEmpty) return;
    final key = iptvGroupKeyOf(widget.channel);
    final group = groups.indexWhere((entry) => !entry.favourites && entry.name == key);
    _groupIndex = group < 0 ? 0 : group;
    final channels = _channelsOf(library, groups[_groupIndex]);
    final channel = channels.indexWhere((entry) => entry.id == widget.channel.id);
    _channelIndex = channel < 0 ? 0 : channel;
    // The programme highlight pairs with the highlighted channel row: the
    // fallback above can land on a stand-in (this channel's own group is
    // hidden, so the first group stands in), and an index taken from this
    // channel's schedule would light the wrong row of the stand-in's
    // column — the pairing _syncGroup keeps for every later move.
    _programmeIndex = _liveProgramme(library, channels.isEmpty ? widget.channel : channels[_channelIndex], now);
  }

  /// The index of the programme on air at [now], or the first upcoming one
  /// when the guide is between programmes.
  int _liveProgramme(IptvLibrary library, IptvChannel channel, DateTime now) {
    final schedule = _dayScheduleOf(library, channel, iptvStartOfDay(now));
    final live = schedule.indexWhere((programme) => !programme.start.isAfter(now) && !programme.stop.isBefore(now));
    if (live >= 0) return live;
    final next = schedule.indexWhere((programme) => programme.start.isAfter(now));
    // Past the day's last programme the picture sits on that last one, not
    // back at the morning's first row.
    return next < 0 ? schedule.length - 1 : next;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    final library = ref.watch(iptvLibraryProvider).value;
    final reminders = ref.watch(iptvRemindersProvider);
    final browse = ref.watch(iptvBrowseSettingsProvider);
    if (library == null) {
      // A still-opening library is a wait, not a blank sheet: the panel's
      // own empties speak the loaded-and-empty cases (the guide panel's
      // gate); a deep-link zap landing here would otherwise read dead.
      return const Center(child: DsSpinner());
    }
    final now = DateTime.now();
    final groups = _groupsOf(library);
    final groupIndex = groups.isEmpty ? 0 : _groupIndex.clamp(0, groups.length - 1);
    final group = groups.isEmpty ? null : groups[groupIndex];
    final channels = _channelsOf(library, group);
    final channelIndex = channels.isEmpty ? 0 : _channelIndex.clamp(0, channels.length - 1);
    final channel = channels.isEmpty ? null : channels[channelIndex];
    final schedule = channel == null ? const <EpgProgramme>[] : _dayScheduleOf(library, channel, iptvStartOfDay(now));
    final programmeIndex = schedule.isEmpty ? 0 : _programmeIndex.clamp(0, schedule.length - 1);
    String groupLabel(_Group entry) => entry.favourites
        ? t.iptv.favouritesTitle
        : (entry.name ?? '').isEmpty
        ? t.iptv.ungrouped
        : entry.name!;
    String actionLabel(EpgProgramme programme) {
      final phase = classifyIptvProgramme(start: programme.start, stop: programme.stop, now: now);
      if (phase == IptvProgrammePhase.live) return t.iptv.onAir;
      if (phase == IptvProgrammePhase.catchup) {
        return channel != null &&
                catchupAvailabilityOf(channel, programme, now: now) == IptvCatchupAvailability.available
            ? t.iptv.catchup
            : t.iptv.catchupUnavailable;
      }
      return reminders.any((reminder) => reminder.isFor(channel?.id ?? '', programme.start))
          ? t.iptv.reminderCancelAction
          : t.iptv.reminderAction;
    }

    return CallbackShortcuts(
      bindings: <SingleActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(-1),
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(1),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _moveColumn(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _moveColumn(1),
        const SingleActivator(LogicalKeyboardKey.enter): _activate,
        const SingleActivator(LogicalKeyboardKey.select): _activate,
        const SingleActivator(LogicalKeyboardKey.space): _activate,
        const SingleActivator(LogicalKeyboardKey.escape): widget.onClose,
      },
      child: Focus(
        focusNode: _focus,
        autofocus: true,
        child: DsTheme(
          // The plate is always-dark chrome, but the widgets inside read the
          // ambient theme's ink — a light skin's dark ink on a near-black
          // surface: the zapper's clocks and empties were unreadable. The
          // stage's own dark scope is the pattern.
          data: theme.copyWith(brightness: Brightness.dark),
          child: DsSurface(
            decoration: DsBoxDecoration(
              color: OnVideoColors.menuPlate,
              borderRadius: BorderRadius.circular(theme.radii.card),
              // The kit's overlay stack carries a white hairline ring and an
              // inset top highlight — on a picture they read as a white edge
              // along the panel's top. A plain dark drop keeps the depth.
              shadows: [
                DsShadow(
                  color: const Color(0xFF000000).withValues(alpha: 0.45),
                  offset: const Offset(0, 10),
                  blur: 28,
                  spread: -10,
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(DsSpace.s12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: DsSpace.s8,
                children: [
                  Row(
                    spacing: DsSpace.s8,
                    children: [
                      Expanded(
                        child: Text(
                          t.iptv.zapperTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.title.copyWith(color: OnVideoColors.foreground),
                        ),
                      ),
                      PlayerBarButton(label: t.common.close, icon: DsIcons.x, onPressed: widget.onClose),
                    ],
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final groupsColumn = ListView.builder(
                          controller: _groupScroll,
                          itemExtent: _rowHeight,
                          itemCount: groups.length,
                          itemBuilder: (context, index) => _ZapperRow(
                            height: _rowHeight,
                            title: Text(
                              groupLabel(groups[index]),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.body.copyWith(color: OnVideoColors.foreground),
                            ),
                            selected: index == groupIndex,
                            onPressed: () => _chooseGroup(index),
                          ),
                        );
                        final channelsColumn = channels.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(DsSpace.s8),
                                child: Center(
                                  child: DsEmptyState(
                                    icon: const DsIcon(DsIcons.tv),
                                    title: Text(t.iptv.zapperEmptyGroup),
                                  ),
                                ),
                              )
                            : ListView.builder(
                                controller: _channelScroll,
                                itemExtent: _rowHeight,
                                itemCount: channels.length,
                                itemBuilder: (context, index) {
                                  final entry = channels[index];
                                  // The channel on air keeps its tally whatever
                                  // row the keys rest on: the selected fill
                                  // follows the focus, the tally stays with
                                  // what is playing, so the two never read as
                                  // one state.
                                  final onAir = entry.id == widget.channel.id;
                                  return _ZapperRow(
                                    height: _rowHeight,
                                    // The row's own title already speaks the
                                    // channel's name; the logo's label beside it
                                    // would read the same word twice.
                                    leading: ExcludeSemantics(
                                      child: IptvChannelLogo(channel: entry, size: DsSize.xs),
                                    ),
                                    title: Text(
                                      // The same switch every other channel row
                                      // answers to; this rail used to print the
                                      // number whatever the viewer had set.
                                      [
                                        if (browse.showChannelNumber && entry.number != null) '${entry.number}',
                                        entry.entry.name,
                                      ].join('  '),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.typography.body.copyWith(
                                        color: onAir ? OnVideoColors.signal : OnVideoColors.foreground,
                                      ),
                                    ),
                                    detail: onAir
                                        ? Padding(
                                            padding: const EdgeInsetsDirectional.only(end: DsSpace.s4),
                                            child: Semantics(
                                              label: t.iptv.onAir,
                                              child: const PlOnAirEqualizer(size: 14, color: OnVideoColors.signal),
                                            ),
                                          )
                                        : null,
                                    selected: index == channelIndex,
                                    trailing: PlayerBarButton(
                                      label: entry.favorite ? t.iptv.unfavouriteAction : t.iptv.favouriteAction,
                                      icon: entry.favorite ? DsIcons.heart : DsIcons.heartPlus,
                                      selected: entry.favorite,
                                      selectedColor: OnVideoColors.signal,
                                      selectedFill: entry.favorite,
                                      onPressed: () => unawaited(_toggleFavourite(entry)),
                                    ),
                                    onPressed: () => _chooseChannel(index),
                                  );
                                },
                              );
                        final programmesColumn = schedule.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(DsSpace.s8),
                                child: Center(
                                  child: DsEmptyState(icon: const DsIcon(DsIcons.list), title: Text(t.iptv.guideEmpty)),
                                ),
                              )
                            : ListView.builder(
                                controller: _programmeScroll,
                                itemExtent: _programmeRowHeight,
                                itemCount: schedule.length,
                                itemBuilder: (context, index) {
                                  final programme = schedule[index];
                                  final live =
                                      classifyIptvProgramme(start: programme.start, stop: programme.stop, now: now) ==
                                      IptvProgrammePhase.live;
                                  final subtitle = (programme.subtitle ?? '').trim();
                                  return _ZapperRow(
                                    height: _programmeRowHeight,
                                    // The two clocks live in the guide page's own
                                    // column: this list is the same day's schedule
                                    // that page draws, and the row used to name
                                    // the start twice — once in front of the
                                    // title, once as the range under it — which
                                    // cost the programme name half of a 220px
                                    // column for a fact already printed.
                                    leading: IptvProgrammeTimes(
                                      start: programme.start,
                                      stop: programme.stop,
                                      live: live,
                                    ),
                                    title: Text(
                                      programme.title.isEmpty ? '—' : programme.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.typography.body.copyWith(
                                        color: live ? OnVideoColors.foreground : OnVideoColors.inkMuted,
                                        fontWeight: live ? FontWeight.w600 : null,
                                      ),
                                    ),
                                    description: subtitle.isEmpty
                                        ? null
                                        : Text(
                                            subtitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.typography.caption.copyWith(color: OnVideoColors.inkSubtle),
                                          ),
                                    detail: Flexible(
                                      child: Text(
                                        actionLabel(programme),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.typography.caption.copyWith(
                                          color: live ? colors.accent : OnVideoColors.inkMuted,
                                        ),
                                      ),
                                    ),
                                    selected: index == programmeIndex,
                                    onPressed: channel == null ? null : () => unawaited(_act(channel, programme)),
                                  );
                                },
                              );
                        // Three forms of the same three levels. Wide, they
                        // stand side by side and the keys walk across them.
                        // Below the three-column floor the groups leave their
                        // column and ride the channel level's head — a
                        // selector line over the list while two levels still
                        // stand side by side, the library's groups as one
                        // scroll of chips under the segments on a phone — and
                        // the keys keep all three levels: up and down move the
                        // group the head names, left and right step on to the
                        // channels and the day's programmes.
                        final groupChoices = [
                          for (var index = 0; index < groups.length; index++)
                            (index: index, label: groupLabel(groups[index])),
                        ];
                        if (constraints.maxWidth >= _kThreeColumnMinWidth) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: DsSpace.s8,
                            children: [
                              SizedBox(
                                width: _kGroupColumnWidth,
                                child: _Column(active: _column == 0, header: t.iptv.zapperGroups, child: groupsColumn),
                              ),
                              SizedBox(
                                width: _kChannelColumnWidth,
                                child: _Column(
                                  active: _column == 1,
                                  header: t.iptv.zapperChannels,
                                  child: channelsColumn,
                                ),
                              ),
                              Expanded(
                                child: _Column(
                                  active: _column == 2,
                                  header: t.iptv.zapperProgrammes,
                                  child: programmesColumn,
                                ),
                              ),
                            ],
                          );
                        }
                        if (constraints.maxWidth >= _kTwoColumnMinWidth) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: DsSpace.s8,
                            children: [
                              SizedBox(
                                width: _kChannelColumnWidth,
                                child: _Column(
                                  active: _column == 1,
                                  header: t.iptv.zapperChannels,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    spacing: DsSpace.s4,
                                    children: [
                                      _GroupSelectorRow(
                                        label: group == null ? t.iptv.zapperGroups : groupLabel(group),
                                        active: _column == 0,
                                        selected: groupIndex,
                                        groups: groupChoices,
                                        onSelected: _pickGroup,
                                      ),
                                      Expanded(child: channelsColumn),
                                    ],
                                  ),
                                ),
                              ),
                              Expanded(
                                child: _Column(
                                  active: _column == 2,
                                  header: t.iptv.zapperProgrammes,
                                  child: programmesColumn,
                                ),
                              ),
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: DsSpace.s8,
                          children: [
                            DsSegmentedControl<int>(
                              value: _column <= 1 ? 1 : _column,
                              onChanged: _showColumn,
                              semanticLabel: t.iptv.zapperTitle,
                              segments: [
                                DsSegment(value: 1, icon: const DsIcon(DsIcons.tv), label: Text(t.iptv.zapperChannels)),
                                DsSegment(
                                  value: 2,
                                  icon: const DsIcon(DsIcons.list),
                                  label: Text(t.iptv.zapperProgrammes),
                                ),
                              ],
                            ),
                            Expanded(
                              child: _column == 2
                                  ? programmesColumn
                                  : Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      spacing: DsSpace.s4,
                                      children: [
                                        _GroupChips(
                                          groups: groupChoices,
                                          selected: groupIndex,
                                          keys: _chipKeys,
                                          onSelected: _pickGroup,
                                        ),
                                        Expanded(child: channelsColumn),
                                      ],
                                    ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Moves the selection in the active column by [delta].
  void _move(int delta) {
    switch (_column) {
      case 0:
        final library = ref.read(iptvLibraryProvider).value;
        if (library == null) return;
        final groups = _groupsOf(library);
        if (groups.isEmpty) return;
        _groupIndex = _step(_groupIndex, delta, groups.length);
        _reveal(_groupScroll, _groupIndex);
        final chip = _chipKeys[_groupIndex]?.currentContext;
        if (chip != null) {
          final motion = PlMotion.of(context);
          Scrollable.ensureVisible(
            chip,
            duration: motion.move,
            curve: motion.moveCurve,
            alignment: 0.5,
          );
        }
        _syncGroup(library, groups[_groupIndex]);
        // The neighbour columns follow the group's lead in the wide layout:
        // moving the group moves the channel (and its live programme) too,
        // and a highlight left off-screen until the keys enter that column
        // reads as the list having lost its place. Narrow, the column is not
        // in the tree and _reveal no-ops on an unattached controller.
        _reveal(_channelScroll, _channelIndex);
        _reveal(_programmeScroll, _programmeIndex, height: _programmeRowHeight);
        setState(() {});
      case 1:
        final library = ref.read(iptvLibraryProvider).value;
        if (library == null) return;
        final groups = _groupsOf(library);
        if (groups.isEmpty) return;
        final channels = _channelsOf(library, groups[_groupIndex.clamp(0, groups.length - 1)]);
        if (channels.isEmpty) return;
        _channelIndex = _step(_channelIndex, delta, channels.length);
        _programmeIndex = _liveProgramme(library, channels[_channelIndex], DateTime.now());
        _reveal(_channelScroll, _channelIndex);
        // The programme column rides the channel: its highlight follows the
        // now-selected channel's own row, the way the group step above moves
        // both of its neighbours.
        _reveal(_programmeScroll, _programmeIndex, height: _programmeRowHeight);
        setState(() {});
      case 2:
        final channel = _selectedChannel();
        final schedule = _scheduleOf(channel);
        if (schedule.isEmpty) return;
        _programmeIndex = _step(_programmeIndex, delta, schedule.length);
        _reveal(_programmeScroll, _programmeIndex, height: _programmeRowHeight);
        setState(() {});
    }
  }

  /// Moves between the three columns, stopping at the ends.
  void _moveColumn(int delta) => _showColumn((_column + delta).clamp(0, 2));

  /// Puts the keys in the level at [column].
  ///
  /// Narrow, that level's list is only in the tree from the next frame, so
  /// the scroll to the selected row waits for it — the level opens where the
  /// picture is, not at its first row.
  void _showColumn(int column) {
    setState(() => _column = column);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _column != column) return;
      switch (column) {
        case 0:
          _reveal(_groupScroll, _groupIndex);
        case 1:
          _reveal(_channelScroll, _channelIndex);
        default:
          _reveal(_programmeScroll, _programmeIndex, height: _programmeRowHeight);
      }
    });
  }

  static int _step(int value, int delta, int length) => length == 0 ? 0 : (value + delta) % length;

  /// Keeps the channel column and the programme column with the group the
  /// keys just moved to: the playing channel when it is in that group, the
  /// group's first one otherwise.
  void _syncGroup(IptvLibrary library, _Group group) {
    final channels = _channelsOf(library, group);
    if (channels.isEmpty) {
      _channelIndex = 0;
      _programmeIndex = 0;
      return;
    }
    final playing = channels.indexWhere((entry) => entry.id == widget.channel.id);
    _channelIndex = playing < 0 ? 0 : playing;
    _programmeIndex = _liveProgramme(library, channels[_channelIndex], DateTime.now());
  }

  void _chooseGroup(int index) {
    final library = ref.read(iptvLibraryProvider).value;
    if (library == null) return;
    final groups = _groupsOf(library);
    if (index < 0 || index >= groups.length) return;
    _groupIndex = index;
    _syncGroup(library, groups[index]);
    _showColumn(1);
  }

  /// Names [index]'s group from the header's selector or the phone's chips:
  /// the channel list follows, the viewer stays on the level they are on —
  /// unlike [_chooseGroup], the three-column rows' way in, which lands on
  /// the channels.
  void _pickGroup(int index) {
    final library = ref.read(iptvLibraryProvider).value;
    if (library == null) return;
    final groups = _groupsOf(library);
    if (index < 0 || index >= groups.length) return;
    _groupIndex = index;
    _syncGroup(library, groups[index]);
    setState(() {});
  }

  void _chooseChannel(int index) {
    final channel = _at(index);
    if (channel == null) return;
    _channelIndex = index;
    setState(() {});
    widget.onPlayChannel(channel);
  }

  /// The confirm key: group → channels, channel → play, programme → replay,
  /// remind or back to live.
  void _activate() {
    switch (_column) {
      case 0:
        _moveColumn(1);
      case 1:
        final channel = _selectedChannel();
        if (channel != null) widget.onPlayChannel(channel);
      case 2:
        final channel = _selectedChannel();
        final programme = _selectedProgramme();
        if (channel != null && programme != null) unawaited(_act(channel, programme));
    }
  }

  IptvChannel? _selectedChannel() {
    final library = ref.read(iptvLibraryProvider).value;
    if (library == null) return null;
    final groups = _groupsOf(library);
    if (groups.isEmpty) return null;
    return _at(_channelIndex);
  }

  IptvChannel? _at(int index) {
    final library = ref.read(iptvLibraryProvider).value;
    if (library == null) return null;
    final groups = _groupsOf(library);
    if (groups.isEmpty) return null;
    final channels = _channelsOf(library, groups[_groupIndex.clamp(0, groups.length - 1)]);
    return index >= 0 && index < channels.length ? channels[index] : null;
  }

  List<EpgProgramme> _scheduleOf(IptvChannel? channel) {
    final library = ref.read(iptvLibraryProvider).value;
    if (library == null || channel == null) return const [];
    return _dayScheduleOf(library, channel, iptvStartOfDay(DateTime.now()));
  }

  EpgProgramme? _selectedProgramme() {
    final schedule = _scheduleOf(_selectedChannel());
    if (schedule.isEmpty) return null;
    return schedule[_programmeIndex.clamp(0, schedule.length - 1)];
  }

  /// A programme's action: live switches to the channel, a past programme
  /// replays where the playlist allows it, a future one toggles its reminder.
  Future<void> _act(IptvChannel channel, EpgProgramme programme) async {
    final now = DateTime.now();
    switch (classifyIptvProgramme(start: programme.start, stop: programme.stop, now: now)) {
      case IptvProgrammePhase.live:
        widget.onPlayChannel(channel);
      case IptvProgrammePhase.catchup:
        if (catchupAvailabilityOf(channel, programme, now: now) != IptvCatchupAvailability.available) return;
        await widget.onCatchup(channel, programme);
      case IptvProgrammePhase.scheduled:
        await toggleIptvReminder(context, ref, channel, programme);
    }
  }

  Future<void> _toggleFavourite(IptvChannel channel) async {
    final library = ref.read(iptvLibraryProvider).value;
    if (library == null) return;
    try {
      await library.toggleFavorite(channel.id);
    } on Object catch (error) {
      // A store write failing is rare; the heart stays as it was rather
      // than throwing through the gesture — but the failure is logged, the
      // way the controller's own toggle path is.
      appLog
          .forCategory('iptv.library')
          .warning('zapper favourite toggle failed', fields: {'channel': channel.id, 'error': '$error'});
      return;
    }
    if (mounted) setState(() {});
  }

  /// Scrolls the row at [index] into the middle of its column.
  void _reveal(ScrollController controller, int index, {double? height}) {
    final rowHeight = height ?? _rowHeight;
    if (!controller.hasClients) return;
    final position = controller.position;
    final target = (index * rowHeight - position.viewportDimension / 2 + rowHeight / 2)
        .clamp(0.0, math.max(0.0, position.maxScrollExtent))
        .toDouble();
    final motion = PlMotion.of(context);
    controller.animateTo(target, duration: motion.move, curve: motion.moveCurve);
  }
}

/// One of the panel's three columns: a caption that lights up while the keys
/// move in it, and the list below.
final class _Column extends StatelessWidget {
  const _Column({required this.active, required this.header, required this.child});

  final bool active;
  final String header;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s4,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8),
          child: Text(
            header,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.caption.copyWith(
              color: active ? colors.accent : OnVideoColors.inkSubtle,
              fontWeight: active ? FontWeight.w600 : null,
            ),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

/// One row of the zapper's three columns, drawn in the picture's own ink:
/// the hover line, the selected fill and the white glyphs the bars use —
/// the theme's list row carried the app surface's colours onto a panel
/// that stands over video, and the two never quite agreed.
final class _ZapperRow extends StatelessWidget {
  const _ZapperRow({
    required this.height,
    required this.title,
    required this.selected,
    required this.onPressed,
    this.leading,
    this.description,
    this.detail,
    this.trailing,
  });

  final double height;
  final Widget title;
  final bool selected;
  final VoidCallback? onPressed;
  final Widget? leading;
  final Widget? description;
  final Widget? detail;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return DsPressable(
      onPressed: onPressed,
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Container(
          constraints: BoxConstraints(minHeight: height),
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8),
          decoration: DsBoxDecoration(
            color: selected
                ? OnVideoColors.inkPressed
                : lit
                ? OnVideoColors.inkHover
                : null,
            borderRadius: BorderRadius.circular(theme.radii.control(height)),
          ),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              ?leading,
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [title, ?description],
                ),
              ),
              ?detail,
              ?trailing,
            ],
          ),
        );
      },
    );
  }
}

/// The narrow window's group line — the groups column folded into the
/// channel level's head: the folder glyph, the group the keys or the last
/// choice name, the chevron, and the library's groups in a menu under it.
/// The keys' own level lights the line while they walk the groups.
final class _GroupSelectorRow extends StatelessWidget {
  const _GroupSelectorRow({
    required this.label,
    required this.active,
    required this.selected,
    required this.groups,
    required this.onSelected,
  });

  final String label;
  final bool active;
  final int selected;
  final List<({int index, String label})> groups;
  final void Function(int index) onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return DsMenuAnchor(
      semanticLabel: label,
      items: [
        for (final entry in groups)
          DsMenuItem(
            checked: entry.index == selected,
            label: Text(entry.label, maxLines: 1, overflow: TextOverflow.ellipsis),
            onPressed: () => onSelected(entry.index),
          ),
      ],
      builder: (context, controller, _) => _ZapperRow(
        height: 32 * (AdaptiveLayoutScope.textScalerOf(context).scale(14) / 14).clamp(1.0, double.infinity),
        leading: const DsIcon(DsIcons.folder, size: 14, color: OnVideoColors.inkMuted),
        title: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.typography.body.copyWith(color: OnVideoColors.foreground),
        ),
        selected: active,
        trailing: const DsIcon(DsIcons.chevronDown, size: 14, color: OnVideoColors.inkMuted),
        onPressed: controller.toggle,
      ),
    );
  }
}

/// The phone's group line: the library's groups as one scroll of chips, the
/// open one filled — the same surface the three-column rows give the group
/// column, compressed to a line a narrow panel can spare.
final class _GroupChips extends StatelessWidget {
  const _GroupChips({required this.groups, required this.selected, required this.keys, required this.onSelected});

  final List<({int index, String label})> groups;
  final int selected;
  final Map<int, GlobalKey> keys;
  final void Function(int index) onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: DsSpace.s6,
        children: [
          for (final entry in groups)
            DsPressable(
              key: keys.putIfAbsent(entry.index, GlobalKey.new),
              semanticLabel: entry.label,
              onPressed: () => onSelected(entry.index),
              builder: (context, states, _) {
                final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                final on = entry.index == selected;
                return Container(
                  constraints: BoxConstraints(
                    minHeight:
                        28 * (AdaptiveLayoutScope.textScalerOf(context).scale(14) / 14).clamp(1.0, double.infinity),
                  ),
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s8),
                  alignment: AlignmentDirectional.center,
                  decoration: DsBoxDecoration(
                    color: on
                        ? OnVideoColors.inkPressed
                        : lit
                        ? OnVideoColors.inkHover
                        : null,
                    borderRadius: BorderRadius.circular(theme.radii.control(28)),
                  ),
                  child: Text(
                    entry.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(
                      color: on ? OnVideoColors.foreground : OnVideoColors.inkMuted,
                      fontWeight: on ? FontWeight.w600 : null,
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
