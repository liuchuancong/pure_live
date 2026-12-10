import 'dart:async' show Timer, unawaited;
import 'dart:io' show Platform;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:live_sites/live_sites.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/live/areas/areas.dart' show areaLayoutProvider;
import 'package:pure_live/modules/live/popular/popular.dart';
import 'package:pure_live/modules/live/search/scope/search_scope.dart';
import 'package:pure_live/modules/live/search/search/search_capability.dart';
import 'package:pure_live/modules/live/search/search/search_controller.dart';
import 'package:pure_live/modules/live/search/web/web_search_page.dart' show WebSearchRequest;
import 'package:pure_live/modules/live/search/web/web_search_urls.dart' show hasWebSearch, webSearchUrl;
import 'package:pure_live/modules/live/toolbox/toolbox.dart';
import 'package:pure_live/shared/shared.dart';
import 'package:url_launcher/url_launcher.dart' show LaunchMode, launchUrl;
import 'package:webview_all/webview_all.dart' show WebViewPlatform;

/// How many completions the panel shows at most: a handful keeps the field's
/// reach honest while bounding the panel's height in a short window.
const int _maxSuggestionsShown = 5;

/// The order the room/anchor results show in. [smart] re-ranks the merged
/// hits by audience, then followers, then the platforms' own order (live
/// first under every mode); the others sort the received pages locally, so
/// paging keeps asking the same server pages.
enum _SearchSort { smart, platform, audience, followers }

/// The search page (the reference's `SearchPage`): a platform scope above
/// the field — every platform at once, or one — the committed query's
/// target switching on the segments, the rooms paging in as a card grid
/// and the streamers and areas as list cards, and the viewer's last
/// queries waiting under the empty field as tappable history.
final class SearchPage extends ConsumerStatefulWidget {
  /// The live search page.
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

final class _SearchPageState extends ConsumerState<SearchPage> {
  final TextEditingController _field = TextEditingController();
  Timer? _suggestDebounce;

  /// The field's current text — the draft the completions follow, distinct
  /// from the committed query the results answer to.
  String _draft = '';

  /// The link in the draft whose platforms have been asked; the banner waits
  /// for an answer, so an ordinary address does not claim to be a room.
  String? _checkedLink;

  /// The room that ask found, kept here rather than re-read from the shared
  /// link tool at submit time: another surface's resolve (the web view's
  /// room detection) can overwrite the tool while this page sits idle, and
  /// its room must not stand in for this draft's link.
  ResolvedRoom? _resolvedLinkRoom;

  /// The video page the draft's link names in its own address (bilibili's
  /// video or season, a hongguo series, a huya video): no walk to run, the
  /// banner offers it the moment the typing rests.
  VideoParseTarget? _resolvedVideoTarget;

  /// The viewer's local filters over the received results.
  _SearchSort _sort = _SearchSort.smart;
  bool _includeOffline = true;

  /// The failed-platform set whose notice the viewer closed; the same
  /// failure stays closed, a changed set (another search, a retry that
  /// loses or gains a platform) speaks again.
  String? _dismissedFailures;

  /// The submits' order: only the newest one's late answers (a room a
  /// resolve just found, its failure words) may reach the viewer.
  int _submitSeq = 0;

  @override
  void initState() {
    super.initState();
    // A word handed from outside (the toolbar): taken once on arrival,
    // searched as though typed here.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Re-entering the page shows the last search's results; the field then
      // names the words they answer to, instead of sitting empty under a
      // full screen of answers.
      final query = ref.read(searchProvider).query;
      if (query.isEmpty) return;
      // The field echoes programmatic text back through onChanged: seed the
      // draft first, so the echo reads as no change and doesn't fire a
      // suggest ask for a word that is already searched.
      _draft = query;
      _field.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    });
  }

  @override
  void dispose() {
    _suggestDebounce?.cancel();
    _field.dispose();
    super.dispose();
  }

  /// Asks before the whole wall goes: a full clear cannot be undone.
  Future<void> _clearHistory() async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.common.clearSearchHistoryTitle,
      description: t.common.clearSearchHistoryBody,
      confirmLabel: t.search.clearHistory,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    unawaited(ref.read(searchHistoryProvider.notifier).clear());
  }

  /// Asks for completions once the typing has rested: a change in the
  /// trimmed draft restarts the wait, so only the last stroke asks.
  void _onDraftChanged(String draft) {
    final word = draft.trim();
    if (word == _draft) return;
    if (_linkIn(word) == null) {
      _checkedLink = null;
      _resolvedLinkRoom = null;
      _resolvedVideoTarget = null;
    }
    setState(() => _draft = word);
    _suggestDebounce?.cancel();
    _suggestDebounce = Timer(const Duration(milliseconds: 300), () {
      unawaited(ref.read(searchProvider.notifier).suggest(draft));
      final link = _linkIn(draft);
      if (link != null && link != _checkedLink) {
        _checkedLink = link;
        _resolvedLinkRoom = null;
        _resolvedVideoTarget = null;
        // A video page names itself in the address: classified at once, no
        // walk to run, and the banner offers it without waiting.
        final target = ParseTarget.classify(link);
        if (target is VideoParseTarget) {
          ref.read(linkToolProvider.notifier).reset();
          setState(() => _resolvedVideoTarget = target);
          return;
        }
        setState(() => _resolvedVideoTarget = null);
        // The previous room's answer must not stand in for this link while
        // the platforms are still being asked.
        ref.read(linkToolProvider.notifier).reset();
        unawaited(
          ref.read(linkToolProvider.notifier).resolve(link).then((room) {
            // The run's own answer: a concurrent resolve from another
            // surface must not stand in for this link. The setState paints
            // the banner — the shared tool's state change no longer does,
            // now that the gate reads the run's own answer.
            if (!mounted || link != _checkedLink) return;
            setState(() => _resolvedLinkRoom = room);
          }),
        );
      }
    });
  }

  /// Runs the draft: a link the platforms recognise opens its room; a
  /// keyword is recorded and searched. A link that resolves to nothing falls
  /// through to the keyword search, as the reference does.
  void _onSubmitted(String draft) {
    _suggestDebounce?.cancel();
    setState(() => _draft = draft.trim());
    final seq = ++_submitSeq;
    unawaited(_submit(draft, seq));
  }

  Future<void> _submit(String draft, int seq) async {
    final word = draft.trim();
    if (word.isEmpty) {
      showDsToast(context: context, title: context.t.search.inputRequired);
      return;
    }
    final link = _linkIn(word);
    // The ask already ran while the word was being typed: submit opens the
    // room it found instead of walking every platform a second time.
    if (link != null && link == _checkedLink) {
      final video = _resolvedVideoTarget;
      if (video != null) {
        // A newer submit owns the page now: a slow answer from this one
        // must not open its video over the newer word's search.
        if (seq != _submitSeq) return;
        await context.push(video.location);
        return;
      }
      final room = _resolvedLinkRoom;
      if (room != null) {
        // A newer submit owns the page now: a slow resolve from this one
        // must not open its room over the newer word's search.
        if (seq != _submitSeq) return;
        await openRoom(context, platform: room.platform, roomId: room.roomId);
        return;
      }
    }
    // The typing ask already settled a "not a room" verdict for this very
    // link (the walk finished without a room, and the verdict names the
    // link, not the network): submit falls through to the keyword search
    // instead of walking every resolver again — the second walk costs up
    // to the parse budget before the word's own results start. An ask
    // still running, or a transient verdict that may turn around next
    // time, keeps the re-ask below. A blank shared state (a reset from
    // another surface, a run superseded mid-walk) is no verdict at all —
    // only the walk's own unsupported answer counts, or a transient ask
    // would be skipped and the address filed into the history unheard.
    final tool = ref.read(linkToolProvider);
    final settledNoRoom =
        link != null &&
        link == _checkedLink &&
        !tool.resolving &&
        _resolvedLinkRoom == null &&
        tool.failure == LinkToolFailure.unsupported;
    if (!settledNoRoom && link != null && await _openLink(link, seq)) return;
    if (!mounted || seq != _submitSeq) return;
    // A link whose ask failed (timeout, network trouble — the tools could
    // not read it) stops here: committing the address as a keyword would
    // file it into the history and send every platform hunting for a
    // literal URL. A resolution that answered "no platform owns this link"
    // falls through to the keyword search, as the reference does.
    if (link != null) {
      final failure = ref.read(linkToolProvider).failure;
      if (failure != null && failure.isTransient) return;
    }
    unawaited(ref.read(searchHistoryProvider.notifier).commit(word));
    // A fresh word speaks again about the platforms it loses, even when the
    // failure set matches one the viewer closed earlier.
    _dismissedFailures = null;
    unawaited(ref.read(searchProvider.notifier).search(word));
  }

  /// A phone asks for the result's conditions in a panel; a wider window
  /// keeps them in the field row's popover. The target's layout switch is
  /// the panel's one segmented row — the head no longer carries a second
  /// verb for it.
  void _openFilterPanel() {
    final target = ref.read(searchProvider).target;
    unawaited(
      showAppPanel<void>(
        context: context,
        builder: (context) => AppPanel(
          title: Text(context.t.search.filterTitle),
          minChildHeight: 0,
          child: _SearchFilterPanel(
            target: target,
            layoutRow: _searchLayoutRow(target),
            sort: _sort,
            options: [
              for (final sort in _SearchSort.values) DsSelectOption(value: sort, label: _sortLabel(context, sort)),
            ],
            includeOffline: _includeOffline,
            onSortChanged: (sort) => setState(() => _sort = sort),
            onIncludeOfflineChanged: (value) => setState(() => _includeOffline = value),
            onReset: () => setState(() {
              _sort = _SearchSort.smart;
              _includeOffline = true;
            }),
          ),
        ),
      ),
    );
  }

  /// Takes a completion: it becomes the field's text and the query at once.
  void _onSuggestionPicked(String word) {
    _field.value = TextEditingValue(
      text: word,
      selection: TextSelection.collapsed(offset: word.length),
    );
    _onSubmitted(word);
  }

  @override
  Widget build(BuildContext context) {
    final search = ref.watch(searchProvider);
    final scope = ref.watch(searchSiteIdProvider);
    final targets = ref.watch(searchProvider.notifier).supportedTargetsOf(scope);
    // The platform-display choice is a browse-wide choice: a switched-off
    // platform is not offered as a search scope either.
    ref.watch(sitesDisplayProvider);
    final visible = ref.read(sitesDisplayProvider.notifier).visibleIds();
    final nativeTls = ref.watch(nativeTlsPlatformsProvider);
    final allPlatformIds = [
      for (final site in ref.watch(sitesProvider).all)
        if (visible.contains(site.manifest.id) &&
            !SiteFacts.isRetired(site.manifest.id) &&
            (!SiteFacts.requiresNativeTls.contains(site.manifest.id) || nativeTls.contains(site.manifest.id)))
          site.manifest.id,
    ];
    final word = _draft.trim().isEmpty ? search.query.trim() : _draft.trim();
    // A platform with a web-search page keeps the button usable even before
    // the field has a word; pressing it says what is missing instead of
    // offering a dead control. "All" offers the platform picker.
    final canWebSearch = scope == kSearchAllPlatforms ? allPlatformIds.any(hasWebSearch) : hasWebSearch(scope);
    final link = _linkIn(word);
    // Only a link this page's own ask resolved is offered; an ordinary URL
    // in the field is just text until the search runs — and another
    // surface's answer sitting in the shared tool must not vouch for this
    // link. A video page names itself in the address, so the same ask
    // offers it without waiting.
    final video = link != null && link == _checkedLink ? _resolvedVideoTarget : null;
    final showLink = link != null && link == _checkedLink && (_resolvedLinkRoom != null || video != null);
    final failed = ref.watch(searchFailuresProvider);
    final failureNames = [for (final id in failed) _platformName(id)].join(localeListJoiner);
    final failureKey = ([...failed]..sort()).join('|');
    final excluded = ref.watch(searchExcludedProvider);
    // The audience lens joins the build's watches: the room cards' figures
    // refresh live with it, and the order ranking by it must follow suit.
    final metric = ref.watch(audienceMetricProvider);
    final policy = ref.watch(audiencePolicyProvider);
    final view = _viewOf(search, metric: metric, policy: policy);
    final inset = PageLayoutScope.insetOf(context);
    final platforms = [kSearchAllPlatforms, ...allPlatformIds];
    void chooseScope(String id) {
      if (id == scope) return;
      // A scope move re-runs the word — another search, so the platforms it
      // loses speak again about their failures (the submit rule).
      setState(() => _dismissedFailures = null);
      // The reference re-runs the field's text on the new scope instead of
      // discarding what the viewer typed.
      final word = _draft.trim().isEmpty ? search.query.trim() : _draft.trim();
      ref.read(searchSiteIdProvider.notifier).select(id);
      if (word.isEmpty) {
        unawaited(ref.read(searchProvider.notifier).search(''));
        return;
      }
      // Synchronous like the empty branch above: the read re-initializes
      // the controller on the new scope and the ask lands before the next
      // frame — a post-frame turn would paint one frame of the fresh
      // scope's idle empty state ahead of the skeleton.
      unawaited(ref.read(searchProvider.notifier).search(word));
    }

    void switchTarget(LiveSearchTarget target) {
      if (target == search.target) return;
      // A target move re-runs the word too: the same speaking-again rule.
      setState(() => _dismissedFailures = null);
      unawaited(ref.read(searchProvider.notifier).switchTarget(target));
    }

    void managePlatforms() => openSettingsSectionStandalone(context, ref, SettingsSection.sitesDisplay);
    // The shell's one width decision, never a local measure — one narrow
    // answer shared by the head row and the results' target row, so a large
    // text scale cannot leave the switch rendered by neither.
    final narrow = PageLayoutScope.isNarrow(context) || AdaptiveLayoutScope.textScalerOf(context).scale(14) > 21;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
          // A small screen keeps the scope tabs alone; the layout and the
          // platform wall move behind the page's more icon.
          child: Builder(
            builder: (context) {
              final tabs = PlatformTabRow(
                platforms: platforms,
                current: scope,
                nameOf: _platformName,
                semanticLabel: context.t.search.targetsLabel,
                // The wall rides the row at every width: the narrow head no
                // longer repeats the platform switch with a second icon.
                showLayoutToggle: false,
                // The panel's way to the hide/reorder setting.
                onManagePlatforms: managePlatforms,
                onChanged: chooseScope,
              );
              // The target switch leads the head row at its start — the
              // areas page's own head: its view switch opens the 44 px row
              // and the platform tabs follow.
              final targetSwitch = targets.length >= 2
                  ? _TargetSegments(targets: targets, selected: search.target, onChanged: switchTarget)
                  : null;
              if (narrow) {
                // The narrow row keeps the tabs alone: the platform wall
                // rides their end, and the field row's filter button already
                // carries the result conditions and the layout switch.
                return ConstrainedBox(constraints: const BoxConstraints(minHeight: 44), child: tabs);
              }
              return ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  spacing: DsSpace.s12,
                  children: [
                    ?targetSwitch,
                    Expanded(child: tabs),
                  ],
                ),
              );
            },
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              Expanded(
                // A TV build reads the field as text until OK: a live search
                // field would eat the remote's arrows for caret moves. The
                // other form factors keep the search field's own shape (its
                // clear button and search glyph).
                child: ref.watch(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv
                    ? TvInputField(
                        controller: _field,
                        autofocus: true,
                        placeholder: context.t.common.searchHint,
                        semanticLabel: context.t.common.searchHint,
                        onChanged: _onDraftChanged,
                        onSubmitted: _onSubmitted,
                      )
                    : DsSearchField(
                        controller: _field,
                        autofocus: true,
                        placeholder: context.t.common.searchHint,
                        onChanged: _onDraftChanged,
                        onSubmitted: _onSubmitted,
                      ),
              ),
              // The result's own conditions sit behind one button, the kit's
              // filter-button pattern, so the field row stays two controls.
              if (_showFilters(search))
                if (narrow)
                  DsTooltip(
                    excludeFromSemantics: true,
                    message: context.t.search.filterTitle,
                    child: DsButton.icon(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      semanticLabel: context.t.search.filterTitle,
                      onPressed: _openFilterPanel,
                      icon: const DsIcon(DsIcons.slidersHorizontal, size: 16),
                    ),
                  )
                else
                  DsPopover(
                    align: DsAlign.end,
                    semanticLabel: context.t.search.filterTitle,
                    style: const DsPopoverStyle(width: 264),
                    contentBuilder: (context) => _SearchFilterPanel(
                      target: search.target,
                      layoutRow: _searchLayoutRow(search.target),
                      sort: _sort,
                      options: [
                        for (final sort in _SearchSort.values)
                          DsSelectOption(value: sort, label: _sortLabel(context, sort)),
                      ],
                      includeOffline: _includeOffline,
                      onSortChanged: (sort) => setState(() => _sort = sort),
                      onIncludeOfflineChanged: (value) => setState(() => _includeOffline = value),
                      onReset: () => setState(() {
                        _sort = _SearchSort.smart;
                        _includeOffline = true;
                      }),
                    ),
                    builder: (context, controller, _) {
                      final active = (_sort == _SearchSort.smart ? 0 : 1) + (_includeOffline ? 0 : 1);
                      // The popover only opens where the toolbar is one line
                      // — the window then clears the compact class by a wide
                      // margin — so the button always carries its label.
                      return DsButton(
                        variant: active == 0 ? DsButtonVariant.secondary : DsButtonVariant.tinted,
                        size: DsSize.sm,
                        leading: const DsIcon(DsIcons.slidersHorizontal, size: 16),
                        trailing: active == 0 ? null : DsCount(active),
                        semanticLabel: active == 0
                            ? context.t.search.filterTitle
                            : '${context.t.search.filterTitle}, $active',
                        onPressed: controller.toggle,
                        child: Text(context.t.search.filterTitle),
                      );
                    },
                  ),
              if (scope == kSearchAllPlatforms)
                DsTooltip(
                  excludeFromSemantics: true,
                  message: context.t.search.scopeTitle,
                  child: DsButton.icon(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    semanticLabel: context.t.search.scopeTitle,
                    onPressed: () => unawaited(_openScope()),
                    icon: const DsIcon(DsIcons.listChecks, size: 16),
                  ),
                ),
              DsTooltip(
                excludeFromSemantics: true,
                message: context.t.search.webSearch,
                child: DsButton.icon(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  semanticLabel: context.t.search.webSearch,
                  onPressed: canWebSearch ? () => unawaited(_openWebSearch()) : null,
                  icon: const DsIcon(DsIcons.globe, size: 16),
                ),
              ),
            ],
          ),
        ),
        if (_showHistory(search))
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            // Twenty saved words cannot sit unbounded above the results: the
            // section scrolls inside a cap instead of squeezing the page's
            // rest out of a short window.
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.45),
              child: SingleChildScrollView(
                child: _SearchHistory(onPicked: _onSuggestionPicked, onCleared: () => unawaited(_clearHistory())),
              ),
            ),
          ),
        // The narrow page keeps the target switch beside the results: its
        // head row is the scope tabs alone, the areas head's own answer.
        if (narrow && targets.length >= 2)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s8),
            child: _TargetSegments(targets: targets, selected: search.target, onChanged: switchTarget),
          ),
        if (scope != kSearchAllPlatforms && targets.isNotEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            child: Text(
              searchCoverageText(context.t, SearchCapabilities.of(scope), _platformName(scope)),
              style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted),
            ),
          ),
        // The banner rides above the empty state too: a zero-hit answer with
        // platforms still unanswered is exactly the one that would misread
        // as the full answer. A whole ask that failed keeps one surface:
        // the results' error state speaks for it, and the "partial" wording
        // would lie for a scope where nothing succeeded.
        if (search.query.isNotEmpty && search.error == null && failed.isNotEmpty && _dismissedFailures != failureKey)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            child: LayoutBuilder(
              builder: (context, constraints) => DsAlert(
                title: Text(context.t.search.partialFailureTitle),
                description: Text(
                  context.t.search.partialFailureDescription(platforms: failureNames),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                action: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.5),
                  child: Wrap(
                    spacing: DsSpace.s4,
                    runSpacing: DsSpace.s4,
                    children: [
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: () => unawaited(ref.read(searchProvider.notifier).retry()),
                        child: Text(context.t.search.partialFailureRetry),
                      ),
                      if (scope == kSearchAllPlatforms)
                        DsButton(
                          variant: DsButtonVariant.ghost,
                          size: DsSize.sm,
                          onPressed: () => unawaited(_openScope()),
                          child: Text(context.t.search.partialFailureScope),
                        ),
                      DsTooltip(
                        excludeFromSemantics: true,
                        message: context.t.common.close,
                        child: DsButton.icon(
                          variant: DsButtonVariant.ghost,
                          size: DsSize.sm,
                          semanticLabel: context.t.common.close,
                          onPressed: () => setState(() => _dismissedFailures = failureKey),
                          icon: const DsIcon(DsIcons.x, size: 16),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (showLink)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
            child: DsAlert(
              title: Text(context.t.search.linkDetected),
              description: Text(link, maxLines: 1, overflow: TextOverflow.ellipsis),
              action: DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                // The room is already resolved: the button opens it, it
                // does not walk the platforms a second time.
                onPressed: () {
                  final video = _resolvedVideoTarget;
                  final room = _resolvedLinkRoom;
                  if (video != null) {
                    unawaited(context.push(video.location));
                    return;
                  }
                  if (room == null) return;
                  unawaited(openRoom(context, platform: room.platform, roomId: room.roomId));
                },
                child: Text(context.t.search.linkOpen),
              ),
            ),
          ),
        if (_showSuggestions(search))
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s8),
            // The completions' cap is the history's: five rows plus the
            // header still squeeze the page's rest out of a short window,
            // so the section scrolls inside the same height bound.
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.45),
              child: SingleChildScrollView(
                child: DsListSection(
                  header: Text(context.t.search.suggestionsTitle),
                  children: [
                    for (final word in search.suggestions.take(_maxSuggestionsShown))
                      DsListRow(
                        leading: const DsIcon(DsIcons.search),
                        title: Text(word),
                        onPressed: () => _onSuggestionPicked(word),
                      ),
                  ],
                ),
              ),
            ),
          ),
        // The scope's sentence (the reference's scope line): "all" counts the
        // platforms it asks — in the anchors' target, the ones that can
        // answer it. A single platform's own line already sits under the
        // target segments. It opens the scope panel, where the excluded
        // platforms and every platform's words live.
        if (scope == kSearchAllPlatforms)
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s4, inset, DsSpace.s4),
            child: DsPressable(
              onPressed: () => unawaited(_openScope()),
              // The label carries the sentence itself: a DsPressable label
              // replaces the row's text for the reader, and this line's
              // whole point is the words it holds — how many platforms
              // still answer, who stays out.
              semanticLabel: _scopeSentence(
                context,
                search,
                scope: scope,
                platformIds: allPlatformIds,
                excluded: excluded,
              ),
              builder: (context, states, _) {
                final colors = DsTheme.colorsOf(context);
                final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                return Row(
                  children: [
                    DsIcon(DsIcons.info, size: 14, color: colors.accent),
                    const SizedBox(width: DsSpace.s3),
                    Expanded(
                      child: Text(
                        _scopeSentence(context, search, scope: scope, platformIds: allPlatformIds, excluded: excluded),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: DsTheme.of(context).typography.caption
                            .copyWith(color: lit ? colors.text : colors.textMuted),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        Expanded(
          child: _SearchResults(
            search: view,
            targets: targets,
            sort: _sort,
            includeOffline: _includeOffline,
            submitSeq: _submitSeq,
            unsupportedCoverage: scope == kSearchAllPlatforms
                ? null
                : searchCoverageText(context.t, SearchCapabilities.of(scope), _platformName(scope)),
            hasHiddenOffline:
                !_includeOffline &&
                ((view.target == LiveSearchTarget.rooms && search.rooms.isNotEmpty) ||
                    (view.target == LiveSearchTarget.anchors && search.anchors.isNotEmpty)),
            onShowOffline: () => setState(() => _includeOffline = true),
          ),
        ),
      ],
    );
  }

  /// Opens the chosen platform's own search page in the app's web view.
  Future<void> _openWebSearch() async {
    final t = context.t;
    final word = (_draft.trim().isEmpty ? ref.read(searchProvider).query : _draft).trim();
    if (word.isEmpty) {
      showDsToast(context: context, title: t.search.inputRequired);
      return;
    }
    var scope = ref.read(searchSiteIdProvider);
    if (scope == kSearchAllPlatforms) {
      final picked = await _pickWebSearchPlatform();
      if (picked == null || !mounted) return;
      scope = picked;
    }
    final uri = webSearchUrl(scope, word);
    if (uri == null) {
      showDsToast(context: context, title: t.search.webSearchUnavailable);
      return;
    }
    if (!mounted) return;
    // A Windows without WebView2 asks before leaving the app: cancel, the
    // runtime's download page, or the system browser (the reference's c15).
    if (Platform.isWindows && WebViewPlatform.instance == null) {
      final proceed = await _askWithoutWebView2();
      if (!proceed || !mounted) return;
    }
    await context.push(
      RouteNames.webSearch,
      extra: WebSearchRequest(uri: uri, platform: scope, keyword: word),
    );
  }

  /// The platforms "all" may open a web search for: visible, not retired,
  /// reachable by this host and carrying a search page.
  List<LiveSite> _webSearchSites() {
    final visible = ref.read(sitesDisplayProvider.notifier).visibleIds();
    final nativeTls = ref.read(nativeTlsPlatformsProvider);
    return [
      for (final site in ref.read(sitesProvider).all)
        if (visible.contains(site.manifest.id) &&
            !SiteFacts.isRetired(site.manifest.id) &&
            (!SiteFacts.requiresNativeTls.contains(site.manifest.id) || nativeTls.contains(site.manifest.id)) &&
            hasWebSearch(site.manifest.id))
          site,
    ];
  }

  /// Asks which platform's web search "all" should open.
  Future<String?> _pickWebSearchPlatform() {
    final sites = _webSearchSites();
    if (sites.isEmpty) {
      showDsToast(context: context, title: context.t.search.webSearchUnavailable);
      return Future<String?>.value();
    }
    return showAppPanel<String>(
      context: context,
      builder: (context) => AppPanel(
        title: Text(context.t.search.webSearchTitle),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s4,
            children: [
              for (final site in sites)
                DsListRow(
                  leading: localizedSiteIcon(site, size: 24),
                  title: Text(localizedSiteName(site)),
                  onPressed: () => Navigator.of(context).pop(site.manifest.id),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Asks what to do without WebView2: the system browser continues the
  /// search, the download action leaves for Microsoft's page, cancel stops.
  Future<bool> _askWithoutWebView2() async {
    final choice = await showAppDialog<String>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(context.t.search.webView2MissingTitle),
        description: Text(context.t.search.webView2MissingBody),
        actions: [
          DsButton(
            variant: DsButtonVariant.ghost,
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.t.common.cancel),
          ),
          DsButton(
            variant: DsButtonVariant.ghost,
            onPressed: () => Navigator.of(context).pop('download'),
            child: Text(context.t.search.webView2Download),
          ),
          DsButton(
            variant: DsButtonVariant.primary,
            onPressed: () => Navigator.of(context).pop('browser'),
            child: Text(context.t.search.webSearchOpenExternal),
          ),
        ],
      ),
    );
    if (choice == 'download') {
      // A platform with no handler throws instead of answering false (the
      // profile-hop's rule): the throw lands in the same honest toast.
      var opened = false;
      try {
        opened = await launchUrl(
          Uri.parse('https://developer.microsoft.com/microsoft-edge/webview2/'),
          mode: LaunchMode.externalApplication,
        );
      } on Object {
        opened = false;
      }
      // The web search page's own open says when the system browser did not
      // take the address; this branch stays just as honest.
      if (!opened && mounted) {
        showDsToast(context: context, title: context.t.search.webSearchExternalFailed, status: DsStatus.danger);
      }
      return false;
    }
    return choice == 'browser';
  }

  /// Whether the result's conditions are offered: a committed search whose
  /// results can be sorted or thinned (the areas list cannot).
  bool _showFilters(SearchState search) => search.query.isNotEmpty;

  /// Whether the completions panel shows: only while a draft that is not the
  /// committed query has completions to offer.
  bool _showSuggestions(SearchState search) {
    final word = _draft.trim();
    return word.isNotEmpty && word != search.query && search.suggestions.isNotEmpty;
  }

  /// Whether the history panel shows: the field is empty and nothing has
  /// been searched yet — an empty page over a committed search keeps its
  /// own empty state instead of the history jumping back in. The field's
  /// own text decides, not the trimmed draft: a whitespace-only field is
  /// not empty, and its history would cover typed-over content.
  bool _showHistory(SearchState search) {
    return _field.text.trim().isEmpty && search.query.isEmpty;
  }

  /// The drawn view and the inputs it answers to: a rebuild that changed
  /// none of them — every keystroke's, while the field narrows the
  /// suggestion wall — reuses it instead of re-filtering and re-sorting
  /// the whole result.
  SearchState? _viewCache;
  SearchState? _viewCacheInput;
  _SearchSort? _viewCacheSort;
  bool? _viewCacheOffline;
  AudienceMetricChoice? _viewCacheMetric;
  AudiencePolicy? _viewCachePolicy;
  List<String>? _viewCacheOrder;

  /// The filtered/ordered copy of [search] the page draws: the controller
  /// keeps the raw platform pages, so a new sort or the offline toggle is
  /// instant and never re-asks the servers.
  ///
  /// "Offline" means not playable now, so hiding it keeps replays (the
  /// reference's `isPlayableNow` rule); the order puts live first, then
  /// replay, then the rest under every sort mode.
  ///
  /// The audience lens comes in watched from the build — a card's figure
  /// refreshes with the setting live, so the order it ranks by must too.
  SearchState _viewOf(SearchState search, {required AudienceMetricChoice metric, required AudiencePolicy policy}) {
    if (search.target == LiveSearchTarget.areas) return search;
    // The sorts rank by the platform display order too: a reorder or
    // show/hide in the settings must not leave the cached view in the old
    // order until the next search state change repaints it.
    final order = ref.read(sitesDisplayProvider.notifier).visibleIds();
    final cached = _viewCache;
    if (cached != null &&
        search == _viewCacheInput &&
        _viewCacheSort == _sort &&
        _viewCacheOffline == _includeOffline &&
        _viewCacheMetric == metric &&
        _viewCachePolicy == policy &&
        listEquals(_viewCacheOrder, order)) {
      return cached;
    }
    final rooms = [
      for (final room in search.rooms)
        if (_includeOffline || room.broadcast.isPlayableNow) room,
    ];
    final anchors = [
      for (final anchor in search.anchors)
        if (_includeOffline || anchor.liveStatus == LiveStatus.live) anchor,
    ];
    final view = (
      query: search.query,
      target: search.target,
      rooms: _sortRooms(rooms, metric: metric, policy: policy),
      anchors: _sortAnchors(anchors),
      areas: search.areas,
      nextPage: search.nextPage,
      hasMore: search.hasMore,
      loading: search.loading,
      error: search.error,
      suggestions: search.suggestions,
    );
    _viewCacheInput = search;
    _viewCacheSort = _sort;
    _viewCacheOffline = _includeOffline;
    _viewCacheMetric = metric;
    _viewCachePolicy = policy;
    _viewCacheOrder = order;
    _viewCache = view;
    return view;
  }

  List<LiveRoom> _sortRooms(
    List<LiveRoom> rooms, {
    required AudienceMetricChoice metric,
    required AudiencePolicy policy,
  }) {
    final order = ref.read(sitesDisplayProvider.notifier).visibleIds();
    final ranks = {for (var i = 0; i < order.length; i++) order[i].trim().toLowerCase(): i};
    int audience(LiveRoom room) => audienceFigureOf(room, metric, policy: policy) ?? -1;
    // Platforms count audiences on different scales: the audience steps rank
    // in tiers (real viewers before a platform's heat) rather than by the
    // bare figure, so a multi-million heat never outranks a real audience.
    int byAudience(LiveRoom a, LiveRoom b) =>
        audienceRankOf(b, metric, policy: policy).compareTo(audienceRankOf(a, metric, policy: policy));
    int followers(LiveRoom room) {
      final explicit = room.anchor?.followerCount ?? 0;
      if (explicit > 0) return explicit;
      // A platform whose audience number is followers publishes it there,
      // not on the anchor (the reference's follower fallback).
      if (room.audience.primaryMetric == LiveAudienceMetricType.followers) return audience(room);
      return 0;
    }

    int platform(LiveRoom room) => ranks[room.ref.platform] ?? ranks.length;
    int state(LiveRoom room) => room.broadcast.isLiveNow ? 2 : (room.broadcast.isPlayableNow ? 1 : 0);
    final sorted = [...rooms]
      ..sort((a, b) {
        final byState = state(b).compareTo(state(a));
        if (byState != 0) return byState;
        final comparisons = switch (_sort) {
          _SearchSort.smart => <int Function()>[
            () => byAudience(a, b),
            () => followers(b).compareTo(followers(a)),
            () => platform(a).compareTo(platform(b)),
          ],
          _SearchSort.platform => <int Function()>[
            () => platform(a).compareTo(platform(b)),
            () => byAudience(a, b),
            () => followers(b).compareTo(followers(a)),
          ],
          _SearchSort.audience => <int Function()>[
            () => byAudience(a, b),
            () => platform(a).compareTo(platform(b)),
            () => followers(b).compareTo(followers(a)),
          ],
          _SearchSort.followers => <int Function()>[
            () => followers(b).compareTo(followers(a)),
            () => byAudience(a, b),
            () => platform(a).compareTo(platform(b)),
          ],
        };
        for (final compare in comparisons) {
          final result = compare();
          if (result != 0) return result;
        }
        final title = a.content.title.toLowerCase().compareTo(b.content.title.toLowerCase());
        if (title != 0) return title;
        return a.identityKey.compareTo(b.identityKey);
      });
    return sorted;
  }

  List<LiveAnchor> _sortAnchors(List<LiveAnchor> anchors) {
    final order = ref.read(sitesDisplayProvider.notifier).visibleIds();
    final ranks = {for (var i = 0; i < order.length; i++) order[i].trim().toLowerCase(): i};
    int platform(LiveAnchor anchor) => ranks[anchor.platform] ?? ranks.length;
    int followers(LiveAnchor anchor) => anchor.followerCount ?? 0;
    int state(LiveAnchor anchor) => anchor.liveStatus == LiveStatus.live ? 1 : 0;
    final sorted = [...anchors]
      ..sort((a, b) {
        // Live first under every sort (the view's own promise, the rooms'
        // order): the modes rank inside each state, never across — an
        // offline giant does not bury an on-air newcomer.
        final byState = state(b).compareTo(state(a));
        if (byState != 0) return byState;
        final comparisons = switch (_sort) {
          _SearchSort.smart => <int Function()>[
            () => followers(b).compareTo(followers(a)),
            () => platform(a).compareTo(platform(b)),
          ],
          _SearchSort.platform => <int Function()>[
            () => platform(a).compareTo(platform(b)),
            () => followers(b).compareTo(followers(a)),
          ],
          _SearchSort.audience || _SearchSort.followers => <int Function()>[
            () => followers(b).compareTo(followers(a)),
            () => platform(a).compareTo(platform(b)),
          ],
        };
        for (final compare in comparisons) {
          final result = compare();
          if (result != 0) return result;
        }
        final name = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        return name != 0 ? name : a.anchorId.compareTo(b.anchorId);
      });
    return sorted;
  }

  static String? _linkIn(String text) => RegExp(r'https?://[^\s，。；;“”‘’<>]+').firstMatch(text)?.group(0);

  /// The scope's sentence (the reference's scope line): a single platform
  /// names what it finds, "all" counts the platforms it asks — in the
  /// anchors' target, the platforms that can answer it at all.
  String _scopeSentence(
    BuildContext context,
    SearchState search, {
    required String scope,
    required List<String> platformIds,
    required Set<String> excluded,
  }) {
    final t = context.t;
    if (scope != kSearchAllPlatforms) {
      final capability = SearchCapabilities.of(scope);
      if (search.target == LiveSearchTarget.anchors && !capability.anchors) {
        return t.search.anchorUnsupported(site: _platformName(scope));
      }
      return searchCoverageText(t, capability, _platformName(scope));
    }
    if (search.target == LiveSearchTarget.anchors) {
      final names = [
        for (final id in platformIds)
          if (!excluded.contains(id) && SearchCapabilities.of(id).anchors) _platformName(id),
      ];
      // Every platform that could answer the anchors target is hidden or
      // excluded: the named sentence would carry an empty list ("anchors:
      // ."), so the count summary stands in — it reads true at zero.
      if (names.isEmpty) return t.search.scopeSummary(count: '0');
      return t.search.anchorPlatforms(sites: names.join(localeListJoiner));
    }
    // The sentence's world is the platforms that can answer this target at
    // all, as the anchors' line above already reads: a platform the adapter
    // cannot carry is not "excluded" — that word names the viewer's own
    // choice, and counting unsupported platforms into it would claim
    // exclusions the scope panel never had.
    final capable = [
      for (final id in platformIds)
        if (search.target == LiveSearchTarget.anchors
            ? SearchCapabilities.of(id).anchors
            : ref.read(searchProvider.notifier).supportedTargetsOf(id).contains(search.target))
          id,
    ];
    final chosen = [
      for (final id in capable)
        if (!excluded.contains(id)) id,
    ];
    final left = capable.length - chosen.length;
    return left > 0
        ? t.search.scopeSummaryExcluded(count: '${chosen.length}', total: '${capable.length}', excluded: '$left')
        : t.search.scopeSummary(count: '${chosen.length}');
  }

  String _sortLabel(BuildContext context, _SearchSort sort) => switch (sort) {
    _SearchSort.smart => context.t.search.sortSmart,
    _SearchSort.platform => context.t.search.sortPlatform,
    _SearchSort.audience => context.t.search.sortAudience,
    _SearchSort.followers => context.t.search.sortFollowers,
  };

  /// Opens the "all" scope panel: which platforms the combined search asks.
  /// A saved choice re-runs the field's text, as the reference does.
  Future<void> _openScope() async {
    final visible = ref.read(sitesDisplayProvider.notifier).visibleIds();
    final nativeTls = ref.read(nativeTlsPlatformsProvider);
    final sites = [
      for (final id in visible)
        if (ref.read(sitesProvider).getById(id) case final site?
            when !SiteFacts.isRetired(id) && (!SiteFacts.requiresNativeTls.contains(id) || nativeTls.contains(id)))
          site,
    ];
    final before = ref.read(searchExcludedProvider);
    final next = await showSearchScopePanel(context, sites: sites, excluded: before);
    if (!mounted) return;
    // A panel closed without a change (the cancel, or a toggle undone)
    // writes nothing and re-asks nothing: the same word searched again only
    // shuffles the merged wall.
    final unchanged = before.length == next.length && before.containsAll(next);
    if (unchanged) return;
    await ref.read(searchExcludedProvider.notifier).save(next);
    // The save is real IO: a page left while it ran stops here, like the
    // link tool's resolve below does.
    if (!mounted) return;
    final word = _draft.trim().isEmpty ? ref.read(searchProvider).query.trim() : _draft.trim();
    if (word.isNotEmpty) {
      // A changed scope speaks again about the platforms it loses, even
      // when the failure set matches one the viewer closed earlier.
      _dismissedFailures = null;
      unawaited(ref.read(searchProvider.notifier).search(word));
    }
  }

  Future<bool> _openLink(String text, int seq) async {
    // The failure toast's retry action outlives the page (the toast is the
    // root overlay's): a tap after the search page left must not touch a
    // disposed State's ref.
    if (!mounted) return false;
    await ref.read(linkToolProvider.notifier).resolve(text);
    // A newer submit owns the page: this run's answer (room or failure
    // words) is not the viewer's business any more.
    if (!mounted || seq != _submitSeq) return false;
    final link = ref.read(linkToolProvider);
    if (link.resolved case final room?) {
      await openRoom(context, platform: room.platform, roomId: room.roomId);
      return true;
    }
    final failure = link.failure;
    // An answered "not a room" is not an ask failure: the keyword search
    // this submit falls through to is the answer, so no failure toast may
    // contradict it — only a transient ask (timeout, network) speaks.
    if (failure == null || !failure.isTransient) return false;
    showDsToast(
      context: context,
      title: context.t.search.linkFailed,
      status: DsStatus.danger,
      actionLabel: context.t.common.retry,
      // The retry asks under the live submit seq: a seq captured here would
      // run a real resolve and then drop the answer at the gate below — a
      // tap with no visible effect.
      onAction: () => unawaited(_openLink(text, _submitSeq)),
    );
    return false;
  }

  String _platformName(String id) {
    if (id == kSearchAllPlatforms) return context.t.search.scopeAll;
    final site = ref.read(sitesProvider).getById(id);
    return site == null ? id : localizedSiteName(site);
  }
}

/// The search history: the last committed queries as rows, each opening the
/// search again, an x dropping one, the header's button dropping all.
final class _SearchHistory extends ConsumerWidget {
  const _SearchHistory({required this.onPicked, required this.onCleared});

  /// Runs the picked word as the field's text and query.
  final ValueChanged<String> onPicked;

  /// Drops every entry.
  final VoidCallback onCleared;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(searchHistoryProvider);
    if (history.isEmpty) return const SizedBox.shrink();
    final colors = DsTheme.colorsOf(context);
    return DsListSection(
      header: Row(
        children: [
          Expanded(child: Text(context.t.search.historyTitle)),
          DsPressable(
            semanticLabel: context.t.search.clearHistory,
            onPressed: onCleared,
            builder: (context, states, _) => Text(
              context.t.search.clearHistory,
              style: DsTheme.of(context).typography.caption.copyWith(
                color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                    ? colors.text
                    : colors.textMuted,
              ),
            ),
          ),
        ],
      ),
      children: [
        for (final word in history)
          DsListRow(
            leading: const DsIcon(DsIcons.history),
            title: Text(word),
            onPressed: () => onPicked(word),
            trailing: DsTooltip(
              // Hover-reveal: the semantic label alone never reaches a
              // pointer.
              excludeFromSemantics: true,
              message: context.t.history.remove,
              child: DsPressable(
                // The row's own ✕ removes this one word; the header's link is
                // the one that clears everything.
                semanticLabel: context.t.history.remove,
                onPressed: () => unawaited(ref.read(searchHistoryProvider.notifier).remove(word)),
                builder: (context, states, _) => DsIcon(
                  DsIcons.x,
                  size: 14,
                  color: states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
                      ? colors.text
                      : colors.textSubtle,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The result's conditions behind the filter button: the sort order and
/// whether offline hits stay, applied at once, with the way back. The panel
/// keeps its own copy, like the kit's filter popovers, so a change paints
/// here even though the page behind it rebuilds apart from the overlay.
final class _SearchFilterPanel extends StatefulWidget {
  const _SearchFilterPanel({
    required this.target,
    required this.sort,
    required this.options,
    required this.includeOffline,
    required this.onSortChanged,
    required this.onIncludeOfflineChanged,
    required this.onReset,
    this.layoutRow,
  });

  /// The target whose conditions the panel speaks for: the areas results
  /// carry the layout switch alone, the others the sort and the offline cut.
  final LiveSearchTarget target;

  /// The target's layout switch as a row; null when the target has none.
  final Widget? layoutRow;

  /// The order in force.
  final _SearchSort sort;

  /// The order's choices, labelled by the page.
  final List<DsSelectOption<_SearchSort>> options;

  /// Whether offline hits stay shown.
  final bool includeOffline;

  /// Receives a newly chosen order.
  final ValueChanged<_SearchSort> onSortChanged;

  /// Receives the offline switch.
  final ValueChanged<bool> onIncludeOfflineChanged;

  /// Puts both conditions back to their defaults.
  final VoidCallback onReset;

  @override
  State<_SearchFilterPanel> createState() => _SearchFilterPanelState();
}

final class _SearchFilterPanelState extends State<_SearchFilterPanel> {
  late _SearchSort _sort = widget.sort;
  late bool _includeOffline = widget.includeOffline;

  void _reset() {
    setState(() {
      _sort = _SearchSort.smart;
      _includeOffline = true;
    });
    widget.onReset();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final active = _sort != _SearchSort.smart || !_includeOffline;
    // The areas results have one condition — the shape of their cards — and
    // no sort or offline cut; every other target shows the conditions and,
    // when it has one, its layout row at the panel's foot.
    final conditions = widget.target != LiveSearchTarget.areas;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        if (conditions) ...[
          DsField(
            label: Text(t.search.sort),
            child: AdaptiveChoiceField<_SearchSort>(
              value: _sort,
              title: t.search.sort,
              semanticLabel: t.search.sort,
              onChanged: (sort) {
                setState(() => _sort = sort);
                widget.onSortChanged(sort);
              },
              options: widget.options,
            ),
          ),
          DsSwitch(
            value: _includeOffline,
            label: Text(t.search.includeOffline),
            onChanged: (value) {
              setState(() => _includeOffline = value);
              widget.onIncludeOfflineChanged(value);
            },
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: DsButton(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              onPressed: active ? _reset : null,
              child: Text(t.search.filterReset),
            ),
          ),
        ],
        ?widget.layoutRow,
      ],
    );
  }
}

/// The search's target switch: one segment per target the site actually
/// searches, each with its own icon; the selection rides the radio group.
final class _TargetSegments extends StatelessWidget {
  const _TargetSegments({required this.targets, required this.selected, required this.onChanged});

  /// The targets the site searches, in canonical order.
  final List<LiveSearchTarget> targets;

  /// The target the current search runs on.
  final LiveSearchTarget selected;

  /// Receives a newly chosen target.
  final ValueChanged<LiveSearchTarget> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return DsSegmentedControl<LiveSearchTarget>(
      value: selected,
      onChanged: onChanged,
      semanticLabel: t.search.targetsLabel,
      segments: [
        for (final target in targets)
          DsSegment(
            value: target,
            icon: DsIcon(switch (target) {
              LiveSearchTarget.rooms => DsIcons.tv,
              LiveSearchTarget.anchors => DsIcons.users,
              LiveSearchTarget.areas => DsIcons.grid2x2,
            }),
            label: Text(switch (target) {
              LiveSearchTarget.rooms => t.search.tabRooms,
              LiveSearchTarget.anchors => t.search.tabAnchors,
              LiveSearchTarget.areas => t.search.tabAreas,
            }),
          ),
      ],
    );
  }
}

/// The results for the current search: the room grid, the streamer and area
/// lists, or an honest skeleton, empty state or error in their place.
final class _SearchResults extends ConsumerWidget {
  const _SearchResults({
    required this.search,
    required this.targets,
    required this.sort,
    required this.includeOffline,
    required this.submitSeq,
    required this.hasHiddenOffline,
    required this.onShowOffline,
    this.unsupportedCoverage,
  });

  /// The search being shown.
  final SearchState search;

  /// The targets the site searches; empty when it cannot search at all.
  final List<LiveSearchTarget> targets;

  /// The sort the results are re-ranked by (part of the storage slot: it
  /// reorders the same answers, so a change lays a fresh slot instead of
  /// holding an offset into a list that now reads differently).
  final _SearchSort sort;

  /// Whether offline hits stay in the list (part of the storage slot with
  /// [sort] for the same reason — turning it off shrinks the answers).
  final bool includeOffline;

  /// The page's submit counter (part of the storage slot with [sort]):
  /// asking the same word again — a re-Enter, a history tap, a failure
  /// retry — replaces the wall with a refetch, and a viewer parked deep in
  /// the old answers never stays there over page 1 (the popular page's
  /// ruling).
  final int submitSeq;

  /// What the chosen platform finds, said in its own words; the generic
  /// sentence when null (the "all" scope cannot be unsupported).
  final String? unsupportedCoverage;

  /// Whether the only hits were offline rooms or anchors the filter hid.
  final bool hasHiddenOffline;

  /// Shows the hidden offline rooms or anchors.
  final VoidCallback onShowOffline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final anchorRooms = ref.watch(anchorRoomsProvider);
    // The grids file their page numbers under this slot: target, scope,
    // word, sort, offline filter, submit and re-rank lens together — any of
    // them laying a fresh reading of the same answers lays a fresh slot, so
    // a view returned to never inherits another result set's page (the vod
    // search's slot rule). A keyless grid stays anonymous.
    final scope = ref.watch(searchSiteIdProvider);
    // The audience lens and the platform display order join the slot too:
    // both re-rank the same answers — the lens sits in every sort mode's
    // comparisons and the display order is the platform tiebreak, and the
    // view cache above keys on exactly these — so a settings change lays a
    // fresh slot instead of holding an offset into a list that now reads
    // differently (the sort's own slot rule).
    final metric = ref.watch(audienceMetricProvider);
    final policy = ref.watch(audiencePolicyProvider);
    final display = ref.watch(sitesDisplayProvider);
    final order = ref.watch(sitesOrderProvider).order;
    final lens =
        '${metric.name}-${policy.preferRealOnline ? 1 : 0}-'
        '${(policy.platforms.toList()..sort()).join('.')}-${order.join('.')}-'
        '${(display.toList()..sort()).join('.')}';
    final empty = search.rooms.isEmpty && search.anchors.isEmpty && search.areas.isEmpty;
    if (search.query.isEmpty) {
      if (targets.isEmpty) {
        return Center(
          child: DsEmptyState(
            icon: const DsIcon(DsIcons.searchX),
            title: Text(t.search.unsupportedTitle),
            description: Text(unsupportedCoverage ?? t.search.unsupportedDescription),
          ),
        );
      }
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.search),
          title: Text(t.search.idleTitle),
          description: Text(t.search.idleDescription),
        ),
      );
    }
    if (empty && search.loading) {
      return switch (search.target) {
        LiveSearchTarget.rooms => const _RoomSkeletonGrid(),
        LiveSearchTarget.anchors => const _ListSkeleton(),
        LiveSearchTarget.areas => const _AreaSkeleton(),
      };
    }
    if (empty && search.error != null) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.cloudOff),
          // A failure names itself; the empty title here used to say "nothing
          // yet" over a cloud-off icon and a retry button. The app's own
          // verdicts read as sentences (the shared mapping), the platforms'
          // answers stay as they came.
          title: Text(t.search.searchFailed),
          description: Text(searchFailureText(t, search.error) ?? ''),
          // An unsupported verdict is deterministic — the platform (or the
          // whole visible set) simply cannot answer this target, so a retry
          // re-runs the ask into the same sentence. The idle branch above
          // gives the same verdict no action either.
          actions: search.error is LiveSiteUnsupported
              ? const []
              : [DsButton(onPressed: ref.read(searchProvider.notifier).retry, child: Text(t.common.retry))],
        ),
      );
    }
    if (empty && hasHiddenOffline) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.searchX),
          title: Text(t.search.noLiveResultsTitle),
          description: Text(t.search.noLiveResultsDescription),
          actions: [DsButton(onPressed: onShowOffline, child: Text(t.search.includeOffline))],
        ),
      );
    }
    if (empty) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.searchX),
          title: Text(t.search.noResultsTitle),
          description: Text(t.search.noResultsDescription),
        ),
      );
    }
    return switch (search.target) {
      LiveSearchTarget.rooms => _RoomResults(
        search: search,
        storageKey: PageStorageKey('search-rooms-$scope-${search.query}-${sort.name}-$includeOffline-$submitSeq-$lens'),
      ),
      LiveSearchTarget.anchors => _ListResults(
        storageKey: PageStorageKey(
          'search-anchors-$scope-${search.query}-${sort.name}-$includeOffline-$submitSeq-$lens',
        ),
        items: search.anchors,
        itemBuilder: (context, item) {
          final anchor = item as LiveAnchor;
          final roomId = (anchorRooms[searchAnchorKey(anchor)] ?? '').trim();
          final platform = anchor.platform.trim();
          final profile = (anchor.profileUrl ?? '').trim();
          final openRoomById = roomId.isEmpty || platform.isEmpty
              ? null
              : () => unawaited(openRoom(context, platform: platform, roomId: roomId));
          return _AnchorCard(
            anchor: anchor,
            onOpen: openRoomById ?? (profile.isEmpty ? null : () => unawaited(_openAnchorProfile(context, profile))),
          );
        },
        hasMore: search.hasMore,
        loading: search.loading,
        refreshError: search.anchors.isEmpty ? null : searchFailureText(context.t, search.error),
        // The streamer row is the room card's small row, so it keeps the
        // room row's own height and slices into the rooms list's columns.
        listMainAxisExtent: kRoomCardListDesignHeight,
      ),
      LiveSearchTarget.areas => _AreaResults(
        search: search,
        storageKey: PageStorageKey('search-areas-$scope-${search.query}-${sort.name}-$includeOffline-$submitSeq-$lens'),
      ),
    };
  }
}

/// The anchor row's profile hop leaves the app. The URL comes from the
/// platform adapter free-form, so a malformed string can throw out of
/// `Uri.parse` and a platform with no handler throws too — the tap must say
/// so (the web search page's external-open rule), not fail silently.
Future<void> _openAnchorProfile(BuildContext context, String profile) async {
  final uri = Uri.tryParse(profile);
  if (uri == null) {
    if (context.mounted) {
      showDsToast(context: context, title: context.t.search.webSearchExternalFailed, status: DsStatus.danger);
    }
    return;
  }
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Object {
    opened = false;
  }
  if (!opened && context.mounted) {
    showDsToast(context: context, title: context.t.search.webSearchExternalFailed, status: DsStatus.danger);
  }
}

/// The rooms target's grid: the home feed's own cards in the same masonry,
/// paging in as the view nears its end.
final class _RoomResults extends ConsumerWidget {
  const _RoomResults({required this.search, required this.storageKey});

  /// The search whose rooms are shown.
  final SearchState search;

  /// The page-number slot the grid files under (the results switch builds
  /// it from target, scope and word).
  final PageStorageKey<Object> storageKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(searchProvider.notifier);
    Widget cardFor(BuildContext context, LiveRoom room, {bool listRow = false}) {
      void open() =>
          openRoom(context, platform: room.ref.platform, roomId: room.ref.roomId, room: room, playlist: search.rooms);
      return RoomCardMenu(
        room: room,
        onOpen: open,
        child: RoomCard(room: room, listRow: listRow, onOpen: open, livePreview: true),
      );
    }

    final browse = ref.watch(browseSettingsProvider);
    return PagedCardGrid<LiveRoom>(
      key: storageKey,
      items: search.rooms,
      layout: ref.watch(browseLayoutProvider),
      crossSpacing: browse.crossSpacing,
      mainSpacing: browse.mainSpacing,
      listMatchesGridWidth: true,
      listMainAxisExtent: kRoomCardListDesignHeight,
      listItemBuilder: (context, room) => cardFor(context, room, listRow: true),
      isLoading: search.loading,
      hasMore: search.hasMore,
      onLoadMore: controller.loadMore,
      onRefresh: controller.retry,
      // A page that failed over kept rooms explains itself at the grid —
      // the failure sets hasMore false, so without these words the list
      // reads as its own end (the inline search's grid runs the same bar).
      refreshError: search.rooms.isEmpty ? null : searchFailureText(context.t, search.error),
      itemBuilder: cardFor,
    );
  }
}

/// The areas target's grid: the areas page's own cards in the page's tile
/// or row preference, paging in like the rooms grid — the catalogue's own
/// measure, so a hit reads exactly as it does on the areas page.
final class _AreaResults extends ConsumerWidget {
  const _AreaResults({required this.search, required this.storageKey});

  /// The search whose areas are shown.
  final SearchState search;

  /// The page-number slot the grid files under (the results switch builds
  /// it from target, scope and word).
  final PageStorageKey<Object> storageKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(searchProvider.notifier);
    final browse = ref.watch(browseSettingsProvider);
    final tileLayout = ref.watch(areaLayoutProvider);
    return PagedCardGrid<LiveArea>(
      key: storageKey,
      items: search.areas,
      crossSpacing: browse.crossSpacing,
      mainSpacing: browse.mainSpacing,
      aspectRatio: areaCardAspectRatio(tileLayout),
      cardExtent: tileLayout == AreaCardLayout.tile ? kAreaTileDesignWidth : null,
      oneColumnWhenCompact: tileLayout == AreaCardLayout.row,
      compactMainAxisExtent: tileLayout == AreaCardLayout.row ? kAreaRowDesignHeight : null,
      isLoading: search.loading,
      hasMore: search.hasMore,
      onLoadMore: controller.loadMore,
      onRefresh: controller.retry,
      // The rooms grid's rule: a failed page over kept areas speaks.
      refreshError: search.areas.isEmpty ? null : searchFailureText(context.t, search.error),
      itemBuilder: (context, area) {
        final openable = area.platform.trim().isNotEmpty && area.areaId.trim().isNotEmpty;
        return AreaCard(
          area: area,
          layout: tileLayout,
          onPressed: openable
              ? () => unawaited(
                  context.push(
                    AreaRoomsRoute(platform: area.platform, areaId: area.areaId).location,
                    extra: area,
                  ),
                )
              : null,
        );
      },
    );
  }
}

/// The anchors target's list: the room card's small rows, slicing into the
/// same columns the rooms' list does and paging in exactly like the grid.
final class _ListResults extends ConsumerWidget {
  const _ListResults({
    required this.storageKey,
    required this.items,
    required this.itemBuilder,
    required this.hasMore,
    required this.loading,
    this.refreshError,
    this.listMainAxisExtent,
  });

  /// The page-number slot the grid files under (the results switch builds
  /// it from target, scope and word).
  final PageStorageKey<Object> storageKey;

  /// The hits shown, in order.
  final List<Object> items;

  /// Builds the card at each index.
  final Widget Function(BuildContext context, Object item) itemBuilder;

  /// Whether another page can be loaded.
  final bool hasMore;

  /// Whether a page is loading now.
  final bool loading;

  /// The failure words for a page that died over these kept rows; null
  /// leaves the list silent, the way an empty list's own error pane speaks
  /// instead.
  final String? refreshError;

  /// The rows' fixed height; null lets a row measure itself.
  final double? listMainAxisExtent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(searchProvider.notifier);
    final browse = ref.watch(browseSettingsProvider);
    // The rows page like the rooms grid: a wide window slices them into
    // columns under the pager, a narrow one appends.
    return PagedCardGrid<Object>(
      key: storageKey,
      items: items,
      layout: CardLayout.list,
      crossSpacing: browse.crossSpacing,
      mainSpacing: browse.mainSpacing,
      // The streamer rows wear the rooms' list measure: a wide window
      // slices them into the same small columns, a narrow one appends.
      listMatchesGridWidth: true,
      listMainAxisExtent: listMainAxisExtent,
      listItemBuilder: itemBuilder,
      hasMore: hasMore,
      isLoading: loading,
      onLoadMore: controller.loadMore,
      onRefresh: controller.retry,
      refreshError: refreshError,
      itemBuilder: itemBuilder,
    );
  }
}

/// One streamer hit in the room card's small list-row shape: the avatar
/// leads, the name carries its verified mark, the self description fills
/// the second line and the meta line names the live state — a live pill,
/// a muted offline word — beside the follower count. The row opens the
/// streamer's room when the result carries one, else the platform profile;
/// without either it stays inert rather than pretending a page exists.
final class _AnchorCard extends StatelessWidget {
  const _AnchorCard({required this.anchor, this.onOpen});

  /// The streamer shown.
  final LiveAnchor anchor;

  /// Opens the streamer's room or profile; null leaves the row inert.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    final live = anchor.liveStatus == LiveStatus.live;
    final followers = AudienceFormat.format(anchor.followerCount);
    final introduction = (anchor.introduction ?? '').trim();
    final caption = theme.typography.caption.copyWith(color: colors.textSubtle);
    // The card's label is the row read whole — name, live state,
    // introduction, followers: a card-level label replaces the children's
    // semantics (DsCard's label channel excludes the subtree), so anything
    // the row shows must ride in the label, joined by the locale's list
    // separator like the failure banner above does.
    final label = [
      anchor.name,
      if (live) context.t.search.liveBadge else context.t.search.offlineBadge,
      if (introduction.isNotEmpty) introduction,
      if (followers.isNotEmpty) followers,
    ].join(localeListJoiner);
    return DsCard(
      onPressed: onOpen,
      semanticLabel: label,
      style: const DsCardStyle(padding: EdgeInsets.zero),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s16, vertical: DsSpace.s8),
          child: Row(
            spacing: DsSpace.s12,
            children: [
              DsAvatar(
                initials: avatarInitials(anchor.name),
                image: anchor.avatarUrl == null || anchor.avatarUrl!.isEmpty
                    ? null
                    : cachedImage(anchor.avatarUrl!, policy: ImageCachePolicies.avatar),
                size: DsSize.lg,
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DsSpace.s4,
                  children: [
                    Row(
                      spacing: DsSpace.s3,
                      children: [
                        Flexible(
                          child: Text(
                            anchor.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.bodyStrong.copyWith(color: colors.text),
                          ),
                        ),
                        if (anchor.isVerified ?? false)
                          DsIcon(DsIcons.badgeCheck, size: theme.sizes.iconXs, color: colors.accentText),
                      ],
                    ),
                    if (introduction.isNotEmpty)
                      Text(
                        introduction,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.caption.copyWith(color: colors.textMuted),
                      ),
                    Row(
                      spacing: DsSpace.s6,
                      children: [
                        // Both states flex the same way: a wide localized
                        // word at huge text cannot push the follower count
                        // off the row's edge (the room card's meta row keeps
                        // its flex the same way).
                        if (live)
                          Flexible(
                            child: DsBadge(
                              status: DsStatus.danger,
                              label: Text(context.t.search.liveBadge, maxLines: 1, overflow: TextOverflow.ellipsis),
                              // The offline word beside it wears the caption, so
                              // the two states read at one size; the badge's own
                              // height is a minimum and grows with large text.
                              style: DsBadgeStyle(
                                height: 18,
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                textStyle: theme.typography.caption.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                          )
                        else
                          Flexible(
                            child: Text(
                              context.t.search.offlineBadge,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: caption,
                            ),
                          ),
                        // The words yield before the narrow column does — the
                        // room card's meta row keeps its flex the same way.
                        if (followers.isNotEmpty) ...[
                          DsIcon(DsIcons.users, size: 12, color: colors.textSubtle),
                          Flexible(
                            child: Text(
                              followers,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.numeric(caption),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The rooms target's first-page placeholder: the home feed's own skeleton
/// cards in the same masonry shape, no content.
final class _RoomSkeletonGrid extends ConsumerWidget {
  const _RoomSkeletonGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CardGrid<LiveRoom>(
      items: const [],
      layout: ref.watch(browseLayoutProvider),
      listMatchesGridWidth: true,
      listMainAxisExtent: kRoomCardListDesignHeight,
      isLoading: true,
      itemBuilder: (context, room) => const SizedBox.shrink(),
    );
  }
}

/// The target's layout switch as the filter panel's row: the feeds' pair
/// for rooms, the areas page's own tile and row choice for areas, and
/// nothing for the streamers — their small row is the only shape the card
/// has.
Widget? _searchLayoutRow(LiveSearchTarget target) => switch (target) {
  LiveSearchTarget.rooms => const LayoutFilterRow(),
  LiveSearchTarget.areas => const _SearchAreaLayoutFilterRow(),
  LiveSearchTarget.anchors => null,
};

/// The areas results' layout row: the areas page's own tile/row pair, bound
/// to the same preference, so flipping it in search shows in the areas page.
final class _SearchAreaLayoutFilterRow extends ConsumerWidget {
  const _SearchAreaLayoutFilterRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final layout = ref.watch(areaLayoutProvider);
    return DsListRow(
      leading: DsIcon(layout == AreaCardLayout.tile ? DsIcons.layoutGrid : DsIcons.layoutList),
      title: Text(t.common.layoutName),
      trailing: DsSegmentedControl<AreaCardLayout>(
        value: layout,
        onChanged: (value) => unawaited(ref.read(areaLayoutProvider.notifier).set(value)),
        semanticLabel: t.common.layout,
        segments: [
          DsSegment(
            value: AreaCardLayout.tile,
            icon: const DsIcon(DsIcons.layoutGrid, size: 16),
            semanticLabel: t.areas.iconTop,
          ),
          DsSegment(
            value: AreaCardLayout.row,
            icon: const DsIcon(DsIcons.layoutList, size: 16),
            semanticLabel: t.areas.iconLeft,
          ),
        ],
      ),
    );
  }
}

/// The areas target's first-page placeholder: the catalogue's own grid in
/// the page's tile or row preference, no content.
final class _AreaSkeleton extends ConsumerWidget {
  const _AreaSkeleton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final browse = ref.watch(browseSettingsProvider);
    final tileLayout = ref.watch(areaLayoutProvider);
    return CardGrid<LiveArea>(
      items: const [],
      crossSpacing: browse.crossSpacing,
      mainSpacing: browse.mainSpacing,
      aspectRatio: areaCardAspectRatio(tileLayout),
      cardExtent: tileLayout == AreaCardLayout.tile ? kAreaTileDesignWidth : null,
      oneColumnWhenCompact: tileLayout == AreaCardLayout.row,
      compactMainAxisExtent: tileLayout == AreaCardLayout.row ? kAreaRowDesignHeight : null,
      isLoading: true,
      itemBuilder: (_, _) => const SizedBox.shrink(),
    );
  }
}

/// The anchors and areas targets' first-page placeholder: the list card's
/// own shape — a round tile and two text lines — no content.
final class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton();

  @override
  Widget build(BuildContext context) {
    return CardList<Object>(items: const [], isLoading: true, skeletonBuilder: (context) => const _ListCardSkeleton());
  }
}

/// One list card's placeholder while its page loads: the same shape, no
/// content.
final class _ListCardSkeleton extends StatelessWidget {
  const _ListCardSkeleton();

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    return Padding(
      padding: const EdgeInsets.all(DsSpace.s12),
      child: Row(
        spacing: DsSpace.s12,
        children: [
          DsSkeleton.circle(size: theme.sizes.md),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DsSpace.s4,
              children: [
                DsSkeleton(width: DsSpace.s64, height: DsSpace.s12),
                DsSkeleton(width: DsSpace.s40, height: DsSpace.s8),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
