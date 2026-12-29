import 'dart:async' show Timer, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:live_vod/live_vod.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/module_route_chrome.dart' show ModuleRouteChrome;
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/vod/browse/vod_controller.dart';
import 'package:pure_live/modules/vod/browse/vod_hot_words.dart' show vodDefaultSearchWordProvider, vodHotWordsProvider;
import 'package:pure_live/modules/vod/widgets/vod_feed_wall.dart';
import 'package:pure_live/modules/vod/widgets/vod_hot_search.dart' show VodHotSearch;
import 'package:pure_live/modules/vod/widgets/vod_partition_picker.dart' show showVodPartitionPicker, vodPartitionLabel;
import 'package:pure_live/modules/vod/widgets/vod_toolbar.dart' show VodFeedToolbar, kVodFeedTabsStyle;
import 'package:pure_live/modules/vod/widgets/vod_widgets.dart'
    show
        VodSeasonCard,
        VodStatePane,
        VodUserRow,
        VodVideoCard,
        kVodCardInfoExtent,
        kVodCardListDesignHeight,
        kVodSeasonCardInfoExtent,
        kVodSeasonListDesignHeight,
        kVodSeasonTileAspect,
        vodPosterExtentForWidth,
        vodUserRowExtent;
import 'package:pure_live/shared/shared.dart';
import 'package:pure_live/shared/widgets/search_condition_menu.dart' show SearchConditionMenu;
import 'package:pure_live/shared/widgets/search_history_wall.dart' show SearchHistoryWall;

/// The kind's tab words, the four search kinds this module carries.
String vodSearchKindLabel(Translations t, VodSearchKind kind) => switch (kind) {
  VodSearchKind.video => t.vod.searchKindVideo,
  VodSearchKind.bangumi => t.vod.searchKindBangumi,
  VodSearchKind.cinema => t.vod.searchKindCinema,
  VodSearchKind.user => t.vod.searchKindUser,
};

/// The archive tab's sorts, in the station's own order.
const List<String> kVodSearchSorts = ['totalrank', 'click', 'pubdate', 'dm', 'stow'];

/// The archive tab's length bands, the station's own zero for any length.
const List<int> kVodSearchDurations = [0, 1, 2, 3, 4];

/// The user tab's who-counts filters: the station's own numbers — all,
/// uploaders, plain members, verified accounts.
const List<int> kVodSearchUserTypes = [0, 1, 2, 3];

/// The user tab's orders as the menu carries them: the station's key with
/// its direction, the default sort first.
const List<String> kVodSearchUserOrders = ['0', 'fans-desc', 'fans-asc', 'level-desc', 'level-asc'];

/// One who-counts filter's words.
String vodSearchUserTypeLabel(Translations t, int type) => switch (type) {
  1 => t.vod.userTypeUploader,
  2 => t.vod.userTypeMember,
  3 => t.vod.userTypeVerified,
  _ => t.vod.userTypeAny,
};

/// One user order's words.
String vodSearchUserOrderLabel(Translations t, String order) => switch (order) {
  'fans-desc' => t.vod.userOrderFansDesc,
  'fans-asc' => t.vod.userOrderFansAsc,
  'level-desc' => t.vod.userOrderLevelDesc,
  'level-asc' => t.vod.userOrderLevelAsc,
  _ => t.vod.userOrderDefault,
};

/// The station's key a user order menu value stands for.
String vodSearchUserOrderKey(String order) => order.split('-').first;

/// Whether a user order menu value runs ascending.
bool vodSearchUserOrderAscending(String order) => order.endsWith('-asc');

/// The menu value for the station's [key] running [ascending].
String vodSearchUserOrderValue(String key, bool ascending) => key == '0' ? '0' : '$key-${ascending ? 'asc' : 'desc'}';

/// One sort id's words.
String vodSearchSortLabel(Translations t, String sort) => switch (sort) {
  'click' => t.vod.sortClick,
  'pubdate' => t.vod.sortPubdate,
  'dm' => t.vod.sortDm,
  'stow' => t.vod.sortStow,
  _ => t.vod.sortTotalrank,
};

/// One length band's words.
String vodSearchDurationLabel(Translations t, int duration) => switch (duration) {
  1 => t.vod.durationUnder10,
  2 => t.vod.duration10to30,
  3 => t.vod.duration30to60,
  4 => t.vod.durationOver60,
  _ => t.vod.durationAny,
};

/// The search head's column: a wide window reads a field and its verbs in
/// one line, the settings page's own measure — not a field stretched
/// across the window.
const double _kSearchHeadMaxWidth = 960;

/// The completions' leash: eight words cover the typing's likely aims
/// without walling the results away (the huya completions' own cap).
const int _kSuggestMax = 8;

/// The station's search page: two head rows over the results — the
/// reference's search screen. The first row is the field, its search verb
/// and the archive tab's condition entries (the dropdowns behind them carry
/// the sort and the length); the second is the four result kinds. The
/// results share the browse feeds' card grid, so the viewer's spacing, the
/// wide pager and the narrow append all work here as they do on the feeds.
final class VodSearchPage extends ConsumerStatefulWidget {
  /// The search page; [initialWord] names the query a deep link arrived
  /// with, searched as though typed here.
  const VodSearchPage({this.initialWord, this.standalone = false, super.key});

  /// The query the route's `?q=` carried; null arrives from the menu.
  final String? initialWord;

  /// Whether this page is a pushed route hosting its own [ModuleRouteChrome]
  /// bar, or a shell menu body drawn inside the shell's chrome.
  final bool standalone;

  @override
  ConsumerState<VodSearchPage> createState() => _VodSearchPageState();
}

final class _VodSearchPageState extends ConsumerState<VodSearchPage> {
  final TextEditingController _search = TextEditingController();

  /// The results walls' scroll: the toolbar's reload jumps it back over the
  /// replaced first page (the popular head verb's own wiring).
  final ScrollController _results = ScrollController();

  /// The typing's own ask: debounced past the keystrokes, one ask per word
  /// the field has settled on — the huya search's completions walk, so the
  /// station's patience is not spent on words nobody finished.
  Timer? _suggestTimer;

  /// The conditions popover's own switch: the sheet's partition row closes
  /// it before the taxonomy's panel opens over it.
  final DsOverlayController _conditionPopover = DsOverlayController();

  /// The word the completions answer to: the field's settled text while it
  /// still runs ahead of the committed query, '' when the field is bare.
  String _typing = '';
  late VodSearchKind _kind;
  late String _order;
  late int _duration;

  /// The video tab's partition (0 = any) and the user tab's who-counts and
  /// order — the station's own filters, kept the way the sort and the
  /// length are.
  late int _partition;
  late int _userType;
  late String _userOrder;
  late bool _autofocus;

  @override
  void initState() {
    super.initState();
    final controller = ref.read(vodProvider.notifier);
    _kind = ref.read(vodProvider).kind;
    _order = controller.order();
    _duration = controller.duration();
    _partition = controller.partition();
    _userType = controller.userType();
    _userOrder = controller.userOrder();
    // Only a blank visit lets the field take the first focus: a re-entry
    // opens onto the last search's results and the deep link's word, and
    // the popped-up keyboard would cover them (the huya search's rule).
    _autofocus = ref.read(vodProvider).query.isEmpty && !(widget.initialWord?.isNotEmpty ?? false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Re-entering the page shows the last search's results; the field then
      // names the words they answer to, instead of sitting empty under a
      // full screen of answers.
      if (!mounted || _search.text.isNotEmpty) return;
      final query = ref.read(vodProvider).query;
      if (query.isEmpty) return;
      _search.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    });
    // The deep link's word outranks the last visit's: the field reads it and
    // the search answers it, the take-handoff path's own two steps. The ask
    // waits out the first frame like every sibling page's opening read —
    // a provider state written mid-build dirties the tree behind it.
    if (widget.initialWord case final word? when word.isNotEmpty) {
      _search.value = TextEditingValue(
        text: word,
        selection: TextSelection.collapsed(offset: word.length),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _run();
      });
    }
  }

  @override
  void didUpdateWidget(VodSearchPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final word = widget.initialWord;
    if (word == null || word == oldWidget.initialWord) return;
    _search.value = TextEditingValue(
      text: word,
      selection: TextSelection.collapsed(offset: word.length),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _run();
    });
  }

  @override
  void dispose() {
    _suggestTimer?.cancel();
    _conditionPopover.dispose();
    _search.dispose();
    _results.dispose();
    super.dispose();
  }

  void _run() {
    final word = _search.text.trim();
    _suggestTimer?.cancel();
    if (_typing.isNotEmpty) setState(() => _typing = '');
    if (word.isEmpty) {
      unawaited(ref.read(vodProvider.notifier).search('', kind: _kind, order: _order, duration: _duration));
      return;
    }
    // The words join the history wall before the search answers: a re-ask
    // of the front word is the record's own no-op.
    unawaited(ref.read(vodSearchHistoryProvider.notifier).record(word));
    unawaited(
      ref
          .read(vodProvider.notifier)
          .search(word, kind: _kind, order: _order, duration: _duration, partition: _partition),
    );
  }

  /// The field's typing: an emptied field re-asks at once (the cleared word
  /// owes no answers), a settled word gets the completions' debounced ask —
  /// the huya field's own walk.
  void _onQueryChanged(String value) {
    _suggestTimer?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      if (_typing.isEmpty) return;
      setState(() => _typing = '');
      if (ref.read(vodProvider).query.isNotEmpty) _run();
      return;
    }
    _suggestTimer = Timer(const Duration(milliseconds: 250), () {
      if (!mounted || trimmed == _typing) return;
      setState(() => _typing = trimmed);
    });
  }

  /// Puts a history word back in the field and asks it again — the chip's
  /// own path, the same one a typed submit walks.
  void _pickHistory(String word) {
    _search.value = TextEditingValue(
      text: word,
      selection: TextSelection.collapsed(offset: word.length),
    );
    _run();
  }

  void _selectKind(VodSearchKind kind) {
    if (kind == _kind) return;
    setState(() => _kind = kind);
    // The same committed words, the other result kind — the query on screen
    // is the one re-asked, not the field: the field may hold nothing (an
    // empty ask would wipe the results this switch sits above) or a draft
    // the viewer never submitted.
    final query = ref.read(vodProvider).query;
    if (query.isEmpty) return;
    unawaited(
      ref
          .read(vodProvider.notifier)
          .search(query, kind: kind, order: _order, duration: _duration, partition: _partition),
    );
  }

  /// Asks the station the query on the screen again, with the conditions the
  /// page carries now; the toolbar's reload runs the same path. A landed
  /// re-ask replaces the wall's reading, so the scroll goes with it — a
  /// refused or failed ask moves nothing (the popular head verb's own
  /// wait-and-jump).
  Future<void> _rerun() async {
    final query = ref.read(vodProvider).query;
    if (query.isEmpty) return;
    final landed = await _ask(query);
    if (!landed || !mounted) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || !_results.hasClients) return;
    _results.jumpTo(0);
  }

  /// Asks the station [query] under every condition the page carries —
  /// the one ask all the entries run.
  Future<bool> _ask(String query) => ref
      .read(vodProvider.notifier)
      .search(
        query,
        kind: _kind,
        order: _order,
        duration: _duration,
        partition: _partition,
        userType: _userType,
        userOrder: vodSearchUserOrderKey(_userOrder),
        userAscending: vodSearchUserOrderAscending(_userOrder),
      );

  /// The sort as its own dropdown: the station's five sorts inside, a pick
  /// asking the station again at once — the panel's waits-for-confirm flow
  /// is the narrow window's, where these entries do not stand.
  Widget _sortMenu() {
    final t = context.t;
    return SearchConditionMenu<String>(
      semanticLabel: t.vod.searchFilterTitle,
      options: [for (final sort in kVodSearchSorts) (sort, vodSearchSortLabel(t, sort))],
      value: _order,
      filtered: _order != kVodSearchSorts.first,
      onSelected: (sort) {
        setState(() => _order = sort);
        unawaited(_rerun());
      },
    );
  }

  /// Opens the taxonomy and takes the confirmed zone, when it is another
  /// one than the page carries.
  Future<void> _pickPartition() async {
    final picked = await showVodPartitionPicker(context, value: _partition);
    if (picked == null || picked == _partition || !mounted) return;
    setState(() => _partition = picked);
    await _rerun();
  }

  /// The partition as its own entry: the current zone's words on the
  /// trigger, the taxonomy inside a panel — a two-level list is no menu's
  /// business. A confirmed pick asks the station again at once.
  Widget _partitionMenu() {
    final t = context.t;
    final ink = _partition != 0 ? DsTheme.colorsOf(context).accentText : DsTheme.colorsOf(context).textMuted;
    return DsButton(
      variant: DsButtonVariant.secondary,
      size: DsSize.sm,
      semanticLabel: '${t.vod.partitionTitle}: ${vodPartitionLabel(context, _partition)}',
      trailing: DsIcon(DsIcons.chevronDown, size: 14, color: ink),
      onPressed: () => unawaited(_pickPartition()),
      child: Text(
        '${t.vod.partitionTitle}: ${vodPartitionLabel(context, _partition)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: ink),
      ),
    );
  }

  /// Who counts as a hit — all, uploaders, plain members, verified accounts
  /// — as its own dropdown.
  Widget _userTypeMenu() {
    final t = context.t;
    return SearchConditionMenu<int>(
      semanticLabel: t.vod.searchFilterTitle,
      options: [for (final type in kVodSearchUserTypes) (type, vodSearchUserTypeLabel(t, type))],
      value: _userType,
      filtered: _userType != 0,
      onSelected: (type) {
        setState(() => _userType = type);
        unawaited(_rerun());
      },
    );
  }

  /// The user hits' order — the default, or by fans or by level, each way
  /// — as its own dropdown.
  Widget _userOrderMenu() {
    final t = context.t;
    return SearchConditionMenu<String>(
      semanticLabel: t.vod.searchFilterTitle,
      options: [for (final order in kVodSearchUserOrders) (order, vodSearchUserOrderLabel(t, order))],
      value: _userOrder,
      filtered: _userOrder != kVodSearchUserOrders.first,
      onSelected: (order) {
        setState(() => _userOrder = order);
        unawaited(_rerun());
      },
    );
  }

  /// The tab's entries on the wide row: the archive tab's sort, length and
  /// partition, the user tab's who and order; the media tabs carry none.
  List<Widget> _entries() => switch (_kind) {
    VodSearchKind.video => [_sortMenu(), _durationMenu(), _partitionMenu()],
    VodSearchKind.user => [_userTypeMenu(), _userOrderMenu()],
    _ => const [],
  };

  /// The length band as its own dropdown, the sort's same shape.
  Widget _durationMenu() {
    final t = context.t;
    return SearchConditionMenu<int>(
      semanticLabel: t.vod.searchFilterTitle,
      options: [for (final duration in kVodSearchDurations) (duration, vodSearchDurationLabel(t, duration))],
      value: _duration,
      filtered: _duration != 0,
      onSelected: (duration) {
        setState(() => _duration = duration);
        unawaited(_rerun());
      },
    );
  }

  /// The wide window's condition sheet behind the filter button: the tab's
  /// scalar conditions as choice fields, the taxonomy behind its own
  /// picker, and the reset at the foot — the live search's filter panel,
  /// the station search's own conditions in the same shape. A pick asks
  /// the station again at once, the dropdowns' own answer.
  Widget _conditionSheet() {
    final t = context.t;
    final active = _activeConditions();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        ...switch (_kind) {
          VodSearchKind.video => [
            DsField(
              label: Text(t.vod.searchConditionSort),
              child: AdaptiveChoiceField<String>(
                value: _order,
                title: t.vod.searchConditionSort,
                options: [
                  for (final sort in kVodSearchSorts) DsSelectOption(value: sort, label: vodSearchSortLabel(t, sort)),
                ],
                onChanged: (sort) {
                  setState(() => _order = sort);
                  unawaited(_rerun());
                },
              ),
            ),
            DsField(
              label: Text(t.vod.searchConditionDuration),
              child: AdaptiveChoiceField<int>(
                value: _duration,
                title: t.vod.searchConditionDuration,
                options: [
                  for (final duration in kVodSearchDurations)
                    DsSelectOption(value: duration, label: vodSearchDurationLabel(t, duration)),
                ],
                onChanged: (duration) {
                  setState(() => _duration = duration);
                  unawaited(_rerun());
                },
              ),
            ),
            DsField(
              label: Text(t.vod.partitionTitle),
              child: DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                trailing: const DsIcon(DsIcons.chevronDown, size: 14),
                onPressed: () {
                  _conditionPopover.close();
                  unawaited(_pickPartition());
                },
                child: Text(vodPartitionLabel(context, _partition)),
              ),
            ),
          ],
          VodSearchKind.user => [
            DsField(
              label: Text(t.vod.searchConditionUser),
              child: AdaptiveChoiceField<int>(
                value: _userType,
                title: t.vod.searchConditionUser,
                options: [
                  for (final type in kVodSearchUserTypes)
                    DsSelectOption(value: type, label: vodSearchUserTypeLabel(t, type)),
                ],
                onChanged: (type) {
                  setState(() => _userType = type);
                  unawaited(_rerun());
                },
              ),
            ),
            DsField(
              label: Text(t.vod.searchConditionSort),
              child: AdaptiveChoiceField<String>(
                value: _userOrder,
                title: t.vod.searchConditionSort,
                options: [
                  for (final order in kVodSearchUserOrders)
                    DsSelectOption(value: order, label: vodSearchUserOrderLabel(t, order)),
                ],
                onChanged: (order) {
                  setState(() => _userOrder = order);
                  unawaited(_rerun());
                },
              ),
            ),
          ],
          _ => const <Widget>[],
        },
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: DsButton(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            onPressed: active > 0 ? _resetConditions : null,
            child: Text(t.vod.resetFilters),
          ),
        ),
      ],
    );
  }

  /// How many conditions stand away from their defaults: the badge count
  /// the filter button carries.
  int _activeConditions() => switch (_kind) {
    VodSearchKind.video =>
      (_order != kVodSearchSorts.first ? 1 : 0) + (_duration != 0 ? 1 : 0) + (_partition != 0 ? 1 : 0),
    VodSearchKind.user => (_userType != 0 ? 1 : 0) + (_userOrder != kVodSearchUserOrders.first ? 1 : 0),
    _ => 0,
  };

  /// Every condition back to its default, the station asked again once.
  void _resetConditions() {
    setState(() {
      _order = kVodSearchSorts.first;
      _duration = 0;
      _partition = 0;
      _userType = 0;
      _userOrder = kVodSearchUserOrders.first;
    });
    unawaited(_rerun());
  }

  void _openVideo(VodVideo video) {
    final bvid = video.bvid ?? video.id;
    if (bvid.isEmpty) return;
    unawaited(context.push('/vod/$bvid'));
  }

  void _openSeason(VodSeason season) =>
      unawaited(context.push(RouteNames.vodSeasonFor(season.seasonId, episodeId: season.episodeId)));

  void _openUser(VodUser user) {
    if (user.mid <= 0) return;
    unawaited(context.push('/vod/u/${user.mid}'));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final vod = ref.watch(vodProvider);
    final settings = ref.watch(browseSettingsProvider);
    // The archive and the user tabs take the station's conditions; the
    // media kinds answer with what they are.
    final searched = vod.query.isNotEmpty;
    final narrow = PageLayoutScope.isNarrow(context);
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The head's first row: the field alone at every width — Enter
        // submits, the field's own glyph and clear carry the rest.
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _kSearchHeadMaxWidth),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Row(
                    children: [
                      Expanded(
                        // A TV build reads the field as text until OK: a live
                        // search field would eat the remote's arrows for
                        // caret moves. The other form factors keep the search
                        // field's own shape (its clear button and search
                        // glyph). Enter submits — a button beside the field
                        // was one more door for the same verb.
                        child: ref.watch(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv
                            ? TvInputField(
                                controller: _search,
                                autofocus: _autofocus,
                                placeholder: t.vod.searchHint,
                                onChanged: _onQueryChanged,
                                onSubmitted: (_) => _run(),
                              )
                            : DsSearchField(
                                controller: _search,
                                autofocus: _autofocus,
                                // The station's own hint while the field is
                                // empty — the word its search box holds.
                                placeholder: ref.watch(vodDefaultSearchWordProvider).value?.trim() ?? t.vod.searchHint,
                                onChanged: _onQueryChanged,
                                onSubmitted: (_) => _run(),
                              ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        // The station's own completions: they follow the typing — a word
        // ahead of its run gets its own wall while the ask waits — and a
        // word the station answered with nothing keeps them on offer. Each
        // replaces the query and searches again. The block sits directly
        // under the field, the eye's own next stop, and folds away once
        // neither case holds it (the huya search's same face).
        Builder(
          builder: (context) {
            final theme = DsTheme.of(context);
            final colors = DsTheme.colorsOf(context);
            final ahead = _typing.isNotEmpty && _typing != vod.query;
            final target = ahead ? _typing : vod.query;
            final words = target.isEmpty
                ? const <String>[]
                : ref.watch(vodSearchSuggestProvider(target)).value ?? const <String>[];
            final hasHits = switch (_kind) {
              VodSearchKind.video => vod.videos.isNotEmpty,
              VodSearchKind.bangumi || VodSearchKind.cinema => vod.seasons.isNotEmpty,
              VodSearchKind.user => vod.users.isNotEmpty,
            };
            final settledEmpty = vod.query.isNotEmpty && !vod.loading && vod.error == null && !hasHits;
            if (words.isEmpty || !(ahead || settledEmpty)) return const SizedBox.shrink();
            return Padding(
              padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: DsSpace.s8,
                children: [
                  Text(t.vod.suggestTitle, style: theme.typography.caption.copyWith(color: colors.textMuted)),
                  // One suggestion, one chip, but a long word cannot have
                  // the row: the history wall's leash, the chip's label
                  // folding before it (the huya completions' own wrap).
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final itemWidth = constraints.maxWidth.clamp(0.0, 320.0);
                      return Wrap(
                        spacing: DsSpace.s8,
                        runSpacing: DsSpace.s8,
                        children: [
                          for (final suggestion in words.take(_kSuggestMax))
                            ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: itemWidth),
                              child: DsChip(
                                label: Text(suggestion, maxLines: 1, overflow: TextOverflow.ellipsis),
                                selected: false,
                                semanticLabel: suggestion,
                                onChanged: (on) {
                                  if (!on) return;
                                  _search.value = TextEditingValue(
                                    text: suggestion,
                                    selection: TextSelection.collapsed(offset: suggestion.length),
                                  );
                                  _run();
                                },
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            );
          },
        ),
        // The kinds row belongs to the results, not the page: with no query
        // on the screen yet the tabs and the conditions caption are dead
        // controls over an empty canvas, so the idle face keeps only the
        // search field and its history (the head's own breadth).
        if (searched)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            // The head's second row, the same 44 as the three browse pages:
            // the result kinds at its start, and on a wide window the
            // conditions the results stand under at its end — a narrow page
            // carries the same conditions on their own line below. The page
            // draws its verbs below this bar rather than publishing them to
            // the shell's head line: it also opens as a standalone route,
            // where no shell head exists to host them, and one rendering
            // keeps the two hosts
            // looking the same.
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s8,
              children: [
                VodFeedToolbar(
                  owner: NavigationItem.vodSearch,
                  tabs: Row(
                    children: [
                      // The kinds keep the larger share of the row; the
                      // entries share the rest between them.
                      Expanded(
                        flex: 3,
                        child: DsTabs<VodSearchKind>(
                          semanticLabel: t.vod.search,
                          value: _kind,
                          onChanged: _selectKind,
                          style: kVodFeedTabsStyle,
                          tabs: [
                            for (final kind in VodSearchKind.values)
                              DsTab(value: kind, label: Text(vodSearchKindLabel(t, kind))),
                          ],
                        ),
                      ),
                      // The conditions as their own dropdowns on a window
                      // that holds them beside the kinds: the pick asks the
                      // station again at once, the way the reference's two
                      // selectors answer — one entrance, no confirm panel
                      // behind it.
                      if (!narrow) ...[
                        const SizedBox(width: DsSpace.s8),
                        DsPopover(
                          align: DsAlign.end,
                          semanticLabel: t.vod.searchFilterTitle,
                          style: const DsPopoverStyle(width: 264),
                          contentBuilder: (context) => _conditionSheet(),
                          builder: (context, controller, _) {
                            final active = _activeConditions();
                            // The button carries the badge once a condition
                            // stands away from its default, the live
                            // search's own filter button.
                            return DsButton(
                              variant: active == 0 ? DsButtonVariant.secondary : DsButtonVariant.tinted,
                              size: DsSize.sm,
                              leading: const DsIcon(DsIcons.slidersHorizontal, size: 16),
                              trailing: active == 0 ? null : DsCount(active),
                              semanticLabel: active == 0
                                  ? t.vod.searchFilterTitle
                                  : '${t.vod.searchFilterTitle}, $active',
                              onPressed: controller.toggle,
                              child: Text(t.vod.searchFilterTitle),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                  localActions: true,
                ),
                // The narrow window's same two conditions on their own line:
                // the kinds row has no room for them there, and the panel
                // they used to hide behind is gone.
                if (narrow && _entries().isNotEmpty)
                  // Each condition keeps its own words and its own width —
                  // squeezed into equal thirds their labels ellipsized.
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: DsSpace.s8),
                    child: Wrap(spacing: DsSpace.s8, runSpacing: DsSpace.s8, children: _entries()),
                  ),
              ],
            ),
          ),
        Expanded(
          // No query on the screen yet: the history wall is the page's first
          // face, and the station's empty state stands in while it is bare.
          child: searched
              ? _SearchResults(
                  key: ValueKey((vod.query, vod.kind, _order, _duration, _partition, _userType, _userOrder)),
                  state: vod,
                  sort: _order,
                  duration: _duration,
                  filters: '$_partition-$_userType-$_userOrder',
                  controller: ref.read(vodProvider.notifier),
                  settings: settings,
                  scrollController: _results,
                  onRefresh: _rerun,
                  onVideo: _openVideo,
                  onSeason: _openSeason,
                  onUser: _openUser,
                )
              : _SearchIdleHistory(onPick: _pickHistory),
        ),
      ],
    );
    if (!widget.standalone) return body;
    return ModuleRouteChrome(
      module: AppModule.vod,
      navItem: NavigationItem.vodSearch,
      title: t.vod.search,
      child: body,
    );
  }
}

/// Every kind's results over the one shared feed: the browse wall's cards
/// (the videos' covers, the seasons' posters, the users' rows), with the
/// paging, the pull and the empty and failure states the grid owns.
final class _SearchResults extends StatelessWidget {
  const _SearchResults({
    required this.state,
    required this.controller,
    required this.settings,
    required this.sort,
    required this.duration,
    required this.filters,
    required this.scrollController,
    required this.onRefresh,
    required this.onVideo,
    required this.onSeason,
    required this.onUser,
    super.key,
  });

  final VodState state;
  final VodController controller;

  /// The page's own scroll for every kind's wall: the reload-to-top reads
  /// it, the walls only ride it (the browse feeds' same wiring).
  final ScrollController scrollController;
  final BrowseSettings settings;

  /// The sort and duration the results were asked under: both ride the
  /// grids' storage keys, so a changed ask lands on a fresh slot instead of
  /// restoring the old answer's scroll and page.
  final String sort;
  final int duration;

  /// The rest of the ask's conditions, as one word: they ride the key too.
  final String filters;

  /// Loads the first page again (the pull gesture).
  final Future<void> Function() onRefresh;

  final ValueChanged<VodVideo> onVideo;
  final ValueChanged<VodSeason> onSeason;
  final ValueChanged<VodUser> onUser;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    void retry() => unawaited(controller.retry());
    // The kind tabs swap the whole grid out, so its scroll and page ride a
    // PageStorageKey on the grid itself; every discriminator of the outer
    // ValueKey rides along, so a re-ask under a new query, kind or sort
    // lands on a fresh slot instead of the old answer's depth (the pgc
    // page's 'vod-pgc-$type' shape).
    final storage = 'vod-search-${state.kind.name}-${state.query}-$sort-$duration-$filters';
    // The page's usable width after the shared insets: the poster wall's
    // tiles and its rows both measure from it (the pgc feed's own rule).
    final content = PageLayoutScope.contentWidthOf(context);
    switch (state.kind) {
      case VodSearchKind.video:
        // The hits read the way the browse wall does — the 16:9 cover card,
        // the viewer's own spacing, the covers the answer always carried;
        // the list face is the rankings' row card.
        return VodFeedWall<VodVideo>(
          storageKey: storage,
          scrollController: scrollController,
          items: state.videos,
          listMainAxisExtent: kVodCardListDesignHeight,
          isLoading: state.loading,
          hasMore: state.hasMore,
          error: state.error,
          onLoadMore: controller.loadMore,
          onRetry: retry,
          onRefresh: onRefresh,
          infoExtent: kVodCardInfoExtent,
          itemBuilder: (context, video) => VodVideoCard(video: video, onOpen: () => onVideo(video), preview: true),
          listItemBuilder: (context, video) => VodVideoCard(video: video, onOpen: () => onVideo(video), listRow: true),
          emptyIcon: DsIcons.searchX,
          emptyTitle: t.vod.noResultsTitle,
          emptyHint: t.vod.noResultsDescription,
        );
      case VodSearchKind.bangumi:
      case VodSearchKind.cinema:
        // The poster shelf at the width the page's inset leaves (a bare
        // 16:9-width measure would stretch the 0.56 tiles half a screen
        // tall) — the 追番 wall's own shape, one form.
        return VodFeedWall<VodSeason>(
          storageKey: storage,
          scrollController: scrollController,
          items: state.seasons,
          isLoading: state.loading,
          hasMore: state.hasMore,
          error: state.error,
          onLoadMore: controller.loadMore,
          onRetry: retry,
          onRefresh: onRefresh,
          cardExtent: vodPosterExtentForWidth(content, spacing: settings.crossSpacing, pinned: settings.gridColumns),
          aspectRatio: kVodSeasonTileAspect,
          infoExtent: kVodSeasonCardInfoExtent,
          listMainAxisExtent: kVodSeasonListDesignHeight,
          itemBuilder: (context, season) =>
              VodSeasonCard(season: season, onOpen: () => onSeason(season), preview: true),
          listItemBuilder: (context, season) =>
              VodSeasonCard(season: season, onOpen: () => onSeason(season), listRow: true),
          emptyIcon: DsIcons.clapperboard,
          emptyTitle: t.vod.noResultsTitle,
          emptyHint: t.vod.noResultsDescription,
        );
      case VodSearchKind.user:
        return VodFeedWall<VodUser>(
          storageKey: storage,
          scrollController: scrollController,
          items: state.users,
          isLoading: state.loading,
          hasMore: state.hasMore,
          error: state.error,
          onLoadMore: controller.loadMore,
          onRetry: retry,
          onRefresh: onRefresh,
          // The users are rows, not cards: one list at every width.
          layout: CardLayout.list,
          listMainAxisExtent: vodUserRowExtent(context),
          itemBuilder: (context, user) => VodUserRow(user: user, onOpen: () => onUser(user), follow: true),
          listItemBuilder: (context, user) => VodUserRow(user: user, onOpen: () => onUser(user), follow: true),
          emptyIcon: DsIcons.user,
          emptyTitle: t.vod.noResultsTitle,
          emptyHint: t.vod.noResultsDescription,
        );
    }
  }
}

/// The search page's first face: the words this device searched, each
/// one a chip that asks again and carries its own way out inside —
/// the reference's 搜索历史, one wall, one verb.
final class _SearchIdleHistory extends ConsumerWidget {
  const _SearchIdleHistory({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final history = ref.watch(vodSearchHistoryProvider);
    final hot = ref.watch(vodHotWordsProvider).value ?? const <VodHotWord>[];
    if (history.isEmpty && hot.isEmpty) {
      return VodStatePane(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.search),
          title: Text(t.vod.idleTitle),
          description: Text(t.vod.idleDescription),
        ),
      );
    }
    return ListView(
      // The results grid beside this view keeps its own bucket, so the idle
      // wall keeps one too: picking a word unmounts this list, and clearing
      // the field remounts it — without a key the wall always reopens at the
      // top (the huya search idle wall keeps the same shape).
      key: const PageStorageKey('vod-search-history'),
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      children: [
        // The words this device searched stand first — the way back to what
        // the viewer was after — over the station's billboard, the words
        // everyone is searching now.
        if (history.isNotEmpty)
          Center(
            child: SearchHistoryWall(
              title: t.vod.searchHistory,
              clearLabel: t.vod.searchHistoryClear,
              removeLabel: (word) => t.vod.searchHistoryRemove(word: word),
              words: history,
              maxWidth: _kSearchHeadMaxWidth,
              onPick: onPick,
              onRemove: (word) => unawaited(ref.read(vodSearchHistoryProvider.notifier).remove(word)),
              onClear: () => unawaited(ref.read(vodSearchHistoryProvider.notifier).clear()),
            ),
          ),
        // The billboard follows, one gutter below the history's chips — the
        // wall reads as one column on a wide window, the clear verb beside
        // the words it clears, not at the window's far edge.
        if (hot.isNotEmpty)
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _kSearchHeadMaxWidth),
              child: Padding(
                padding: const EdgeInsetsDirectional.only(top: DsSpace.s20),
                child: VodHotSearch(onPick: onPick),
              ),
            ),
          ),
      ],
    );
  }
}
