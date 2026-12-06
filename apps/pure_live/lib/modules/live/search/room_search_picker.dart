import 'dart:async' show Timer, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/live/popular/room_card.dart' show RoomCard;
import 'package:pure_live/modules/live/search/search_controller.dart';
import 'package:pure_live/modules/live/search/search_scope.dart';
import 'package:pure_live/shared/shared.dart';

/// Opens the room search picker: the toolbar's word searched across every
/// platform (or the one the viewer picks in the tabs), the hits as the
/// feed's own room cards, and pressing a card hands the room to [onPick]
/// and closes the panel. The pages that act on a room rather than browse
/// it — the recorder adding a task, the multiview filling a cell — come
/// through here, so "search a room to add" is one shape wherever it is
/// offered.
///
/// The search runs on the shared search surface (the popular page's inline
/// search does the same), so the search page shows these results until its
/// next word.
Future<void> showRoomSearchPicker(
  BuildContext context, {
  required String query,
  required String title,
  required Future<void> Function(LiveRoom room) onPick,
}) {
  return showAppPanel<void>(
    context: context,
    detents: const [0.7, 1],
    builder: (context) => _RoomSearchPickerPanel(query: query, title: title, onPick: onPick),
  );
}

final class _RoomSearchPickerPanel extends ConsumerStatefulWidget {
  const _RoomSearchPickerPanel({required this.query, required this.title, required this.onPick});

  final String query;
  final String title;
  final Future<void> Function(LiveRoom room) onPick;

  @override
  ConsumerState<_RoomSearchPickerPanel> createState() => _RoomSearchPickerPanelState();
}

final class _RoomSearchPickerPanelState extends ConsumerState<_RoomSearchPickerPanel> {
  late final TextEditingController _field = TextEditingController(text: widget.query);
  final ScrollController _scroll = ScrollController();

  /// The scope writer the panel talks to; `ref` is refused by the time
  /// dispose runs, so the notifier is captured while the panel is alive —
  /// here, at open: the restore in dispose is this field's first and only
  /// reader, and a `late` initializer would wait for it.
  late final SearchSiteController _scopeNotifier;

  /// The word this panel has asked the shared search for, null until its
  /// own ask went out. The shared surface keeps the search page's last
  /// word until then, and the panel's first frame must not retell it as
  /// this panel's answer — stale hits, a stale failure banner, or a
  /// "no results" verdict over an ask that never ran.
  String? _asked;

  @override
  void initState() {
    super.initState();
    _scopeNotifier = ref.read(searchSiteIdProvider.notifier);
    // The search starts on arrival, every platform at once: a word handed
    // from the toolbar is a room to find, not a platform to browse.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Transient, per the panel's own rule: a picker passing by must not
      // write the viewer's persisted scope over.
      ref.read(searchSiteIdProvider.notifier).showTransient(kSearchAllPlatforms);
      // The panel shows room cards only, so the target is pinned like the
      // popular inline search's: the viewer's remembered tab on the search
      // page must not leave this panel searching anchors or areas — a feed
      // of rooms that can never fill.
      // An empty handoff (the recorder's "add rooms" button) has no ask to
      // send: `search('')` is the controller's clear-everything, which
      // would wipe the shared surface's hits and paint "no results" over
      // an ask that never ran (the submit's gate). The word stays unasked
      // — the skeleton holds until the viewer submits one.
      final word = widget.query.trim();
      _asked = word.isEmpty ? null : word;
      if (word.isNotEmpty) {
        unawaited(ref.read(searchProvider.notifier).search(widget.query, target: LiveSearchTarget.rooms));
      }
    });
  }

  @override
  void dispose() {
    // The restore moves provider state, refused during teardown; it runs
    // after the frame. It puts back the *persisted* choice transiently —
    // restoring the value another surface happened to be showing (the
    // popular page's inline search leaves transients too) would write that
    // transient through on exit, and this panel must not persist anything.
    Timer.run(() {
      final stored = _scopeNotifier.persisted;
      if (_scopeNotifier.selected != stored) _scopeNotifier.showTransient(stored);
    });
    _field.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _chooseScope(String id) {
    if (id == ref.read(searchSiteIdProvider)) return;
    // A cleared field has no word to re-ask: switching the scope alone
    // would run `search('')` — the controller's "clear everything" — and
    // judge "no results" over an ask that never ran (the submit's gate).
    if (_field.text.trim().isEmpty) {
      showDsToast(context: context, title: context.t.search.inputRequired);
      return;
    }
    // The picker's scope is this session's choice: transient, like the
    // forced "all" on arrival. The room pin rides along (the opening ask's
    // rule).
    ref.read(searchSiteIdProvider.notifier).showTransient(id);
    _asked = _field.text.trim();
    unawaited(ref.read(searchProvider.notifier).search(_field.text, target: LiveSearchTarget.rooms));
  }

  /// The field's submit: a blank word refuses here, not in the controller —
  /// `search('')` is the controller's "clear everything", so an OK on an
  /// empty field would wipe the live hits and paint "no results" over an
  /// ask that never ran (the search page's own submit runs the same gate).
  void _submit(String word) {
    if (word.trim().isEmpty) {
      showDsToast(context: context, title: context.t.search.inputRequired);
      return;
    }
    _asked = word.trim();
    unawaited(ref.read(searchProvider.notifier).search(word, target: LiveSearchTarget.rooms));
  }

  String _platformName(String id) {
    if (id == kSearchAllPlatforms) return context.t.search.scopeAll;
    final site = ref.read(sitesProvider).getById(id);
    return site == null ? id : localizedSiteName(site);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final search = ref.watch(searchProvider);
    final scope = ref.watch(searchSiteIdProvider);
    // The app's own verdicts read as sentences; the platforms' answers stay
    // as they came (the search page's empty state runs the same mapping).
    final failureText = searchFailureText(t, search.error);
    // The "all" ask's partially failed platforms speak here too: the search
    // page shows the same banner over its results, and a picker that
    // silently drops those platforms' hits reads as the full answer — the
    // banner rides above the empty state as well, since a zero-hit answer
    // with failures pending is exactly the one that misreads.
    final failed = ref.watch(searchFailuresProvider);
    // The truth below is this panel's answer only once the shared state
    // carries a word this panel asked: until then the grid keeps its
    // skeleton instead of the last word's hits or the idle empty state.
    final mine = _asked != null && search.query == _asked;
    final failureNames = [for (final id in failed) _platformName(id)].join(localeListJoiner);
    final settings = ref.watch(browseSettingsProvider);
    // The platform-display choice is a browse-wide choice: a switched-off
    // platform is not offered as a scope here either. The search page's own
    // scope row applies the same two further filters — a retired site and a
    // site without the native-TLS channel are not searchable, and offering
    // them here would start a search that cannot answer.
    ref.watch(sitesDisplayProvider);
    final visible = ref.read(sitesDisplayProvider.notifier).visibleIds();
    final nativeTls = ref.watch(nativeTlsPlatformsProvider);
    final platforms = [
      kSearchAllPlatforms,
      for (final site in ref.watch(sitesProvider).all)
        if (visible.contains(site.manifest.id) &&
            !SiteFacts.isRetired(site.manifest.id) &&
            (!SiteFacts.requiresNativeTls.contains(site.manifest.id) || nativeTls.contains(site.manifest.id)))
          site.manifest.id,
    ];
    Widget cardFor(BuildContext context, LiveRoom room, {bool listRow = false}) {
      Future<void> pick() async {
        Navigator.of(context).pop();
        await widget.onPick(room);
      }

      return RoomCard(room: room, listRow: listRow, onOpen: () => unawaited(pick()));
    }

    return AppPanel(
      title: Text(widget.title),
      // The grid scrolls itself; the panel hands it the room it has.
      scrollable: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s12,
        children: [
          // A TV build reads the field as text until OK: a live search field
          // would eat the remote's arrows for caret moves (the search page's
          // own field keeps the same split).
          if (ref.watch(adaptiveDeviceProvider).isTv)
            TvInputField(
              controller: _field,
              autofocus: true,
              placeholder: t.common.searchHint,
              semanticLabel: t.common.searchHint,
              onSubmitted: _submit,
            )
          else
            DsSearchField(controller: _field, autofocus: true, placeholder: t.common.searchHint, onSubmitted: _submit),
          PlatformTabRow(
            platforms: platforms,
            current: scope,
            nameOf: _platformName,
            semanticLabel: t.search.targetsLabel,
            showPlatformWall: false,
            showLayoutToggle: false,
            onChanged: _chooseScope,
          ),
          if (mine && failed.isNotEmpty)
            DsAlert(
              title: Text(t.search.partialFailureTitle),
              description: Text(
                t.search.partialFailureDescription(platforms: failureNames),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              action: DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: () => unawaited(ref.read(searchProvider.notifier).retry(target: LiveSearchTarget.rooms)),
                child: Text(t.search.partialFailureRetry),
              ),
            ),
          Expanded(
            child: PagedCardGrid<LiveRoom>(
              scrollController: _scroll,
              // Before this panel's own ask lands, the shared state's last
              // word must not show as the answer: an empty feed under
              // isLoading keeps the grid's skeleton.
              items: mine ? search.rooms : const [],
              hasMore: mine && search.hasMore,
              // Before this panel's own ask went out (`mine` false), the
              // skeleton must hold: an unloaded feed is not a "no results"
              // verdict — that verdict is the ask's to give.
              isLoading: search.loading || !mine,
              onLoadMore: ref.read(searchProvider.notifier).loadMore,
              // The panel is narrower than a page: the rows read as list
              // cards, one room a line.
              layout: CardLayout.list,
              listMatchesGridWidth: true,
              listMainAxisExtent: kRoomCardListDesignHeight,
              listItemBuilder: (context, room) => cardFor(context, room, listRow: true),
              crossSpacing: settings.crossSpacing,
              mainSpacing: settings.mainSpacing,
              padding: const EdgeInsets.fromLTRB(DsSpace.s4, DsSpace.s4, DsSpace.s4, DsSpace.s16),
              error: mine ? failureText : null,
              // An unsupported verdict is deterministic — nothing left
              // capable answers this scope — so a retry would just re-run
              // the ask into the same sentence (the search results' own
              // error card keeps the same rule).
              onRetry: search.error is LiveSiteUnsupported
                  ? null
                  : () => unawaited(ref.read(searchProvider.notifier).retry(target: LiveSearchTarget.rooms)),
              emptyIcon: DsIcons.searchX,
              emptyTitle: t.search.noResultsTitle,
              itemBuilder: cardFor,
            ),
          ),
        ],
      ),
    );
  }
}
