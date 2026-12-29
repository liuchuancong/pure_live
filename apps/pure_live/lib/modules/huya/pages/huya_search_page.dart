import 'dart:async' show Timer, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/module_route_chrome.dart' show ModuleRouteChrome;
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/huya/video/huya_video.dart';
import 'package:pure_live/modules/huya/widgets/huya_widgets.dart';
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/shared.dart';
import 'package:pure_live/shared/widgets/search_history_wall.dart' show SearchHistoryWall;

/// The station's search: its own field over the index, the result grid, and
/// the station's own completions — they follow the typing and stay on offer
/// for a word the index answered with nothing. Reached from the module's 搜索
/// entry and from the shell's toolbar, which hands a word in as the opening
/// query.
final class HuyaSearchPage extends ConsumerStatefulWidget {
  /// The search page; [initialWord] names the query a deep link arrived
  /// with, searched as though typed here.
  const HuyaSearchPage({this.initialWord, this.standalone = false, super.key});

  /// The query the route's `?q=` carried; null arrives from the menu.
  final String? initialWord;

  /// Whether this page is a pushed route hosting its own chrome bar, or a
  /// shell menu body drawn inside the shell's chrome.
  final bool standalone;

  @override
  ConsumerState<HuyaSearchPage> createState() => _HuyaSearchPageState();
}

final class _HuyaSearchPageState extends ConsumerState<HuyaSearchPage> {
  final TextEditingController _field = TextEditingController();
  String _word = '';

  /// The word the field holds ahead of its run: the completions follow it
  /// (a debounced ask per word, the hongguo shelf's live wall), so a half
  /// typed word already shows where the station's own words point.
  String _typing = '';
  Timer? _suggestTimer;

  @override
  void initState() {
    super.initState();
    // A deep link's word opens this page already searching — through the
    // same entry a typed word takes, so the trim and the history record
    // apply to it too (the vod search's own funnel).
    if (widget.initialWord case final word? when word.isNotEmpty) {
      _field.value = TextEditingValue(
        text: word,
        selection: TextSelection.collapsed(offset: word.length),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _run(word);
      });
    }
  }

  @override
  void didUpdateWidget(HuyaSearchPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The route can hand a new `?q=` to the page already on the screen:
    // initState ran once, so the new word reaches the field and the ask
    // here (the vod search's own override).
    final word = widget.initialWord;
    if (word == null || word == oldWidget.initialWord) return;
    _field.value = TextEditingValue(
      text: word,
      selection: TextSelection.collapsed(offset: word.length),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _run(word);
    });
  }

  @override
  void dispose() {
    _suggestTimer?.cancel();
    _field.dispose();
    super.dispose();
  }

  /// The typing's own ask: debounced past the keystrokes, one ask per word
  /// the field has settled on — every keystroke asking the completions
  /// would spend the station's patience on words nobody finished.
  void _onFieldChanged(String value) {
    _suggestTimer?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      if (_typing.isEmpty) return;
      setState(() => _typing = '');
      return;
    }
    _suggestTimer = Timer(const Duration(milliseconds: 250), () {
      if (!mounted || trimmed == _typing) return;
      setState(() => _typing = trimmed);
    });
  }

  void _run(String word) {
    final trimmed = word.trim();
    // An emptied field walks back to the history wall — the vod search's
    // own rule; leaving kept no way back short of leaving the page.
    if (trimmed.isEmpty) {
      if (_word.isEmpty) return;
      setState(() {
        _word = '';
        _typing = '';
      });
      return;
    }
    setState(() {
      _word = trimmed;
      _typing = '';
    });
    unawaited(ref.read(huyaSearchProvider.notifier).search(trimmed));
    unawaited(ref.read(huyaSearchHistoryProvider.notifier).record(trimmed));
  }

  void _open(String id) {
    if (id.isEmpty) return;
    unawaited(context.push('/huya/$id'));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final inset = PageLayoutScope.insetOf(context);
    final state = ref.watch(huyaSearchProvider);
    final controller = ref.read(huyaSearchProvider.notifier);
    final body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: LiveWindow.content),
                // A TV build reads the field as text until OK: a live search
                // field would eat the remote's arrows for caret moves. The
                // other form factors keep the search field's own shape.
                child: ref.watch(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv
                    ? TvInputField(
                        controller: _field,
                        autofocus: _word.isEmpty,
                        placeholder: t.huya.searchHint,
                        semanticLabel: t.huya.searchHint,
                        onChanged: _onFieldChanged,
                        onSubmitted: _run,
                      )
                    : DsSearchField(
                        controller: _field,
                        autofocus: _word.isEmpty,
                        placeholder: t.huya.searchHint,
                        semanticLabel: t.huya.searchHint,
                        onChanged: _onFieldChanged,
                        onSubmitted: _run,
                      ),
              ),
            ),
          ),
          // The idle wall owns the page until a word runs: typing the first
          // query lifts the completions over it instead of hiding them
          // behind a submit (the typed word is not on screen yet, so the
          // history stays below as the page's face).
          if (_word.isEmpty && _typing.isEmpty)
            Expanded(
              // The page's first face: the words this device searched, each
              // a chip that asks again — the other stations' 搜索历史 wall.
              // A device with no searches keeps the bare invitation.
              child: _HuyaSearchIdle(onPick: _run),
            )
          else ...[
            // The count line reads as an answer, so it waits for one: the
            // controller zeroes the answer while a query is out, and "0 个"
            // there says the index came back empty before it did. A failed
            // read is no answer either — the grid below carries the failure
            // and its retry (the material page's own guard).
            if (_word.isNotEmpty && !state.loading && state.error == null && state.query == _word)
              Padding(
                padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
                child: Text(
                  t.huya.searchResults(count: state.total, word: _word),
                  style: theme.typography.caption.copyWith(color: colors.textMuted),
                ),
              ),
            // The station's own completions: they follow the typing — a word
            // ahead of its run gets its own wall while the ask waits — and a
            // word the index answered with nothing keeps them on offer. Each
            // replaces the query and searches again.
            Builder(
              builder: (context) {
                final ahead = _typing.isNotEmpty && _typing != _word;
                final target = ahead ? _typing : _word;
                final words = target.isEmpty
                    ? const <String>[]
                    : ref.watch(huyaSearchSuggestProvider(target)).value ?? const <String>[];
                // Ahead of the run the wall follows the typing; once the run
                // is the word on screen it speaks only when the index came
                // back with nothing to read.
                final settledEmpty = !state.loading && state.error == null && state.videos.isEmpty;
                if (words.isEmpty || !(ahead || settledEmpty)) return const SizedBox.shrink();
                return Padding(
                  padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: DsSpace.s8,
                    children: [
                      Text(t.huya.suggestTitle, style: theme.typography.caption.copyWith(color: colors.textMuted)),
                      // One suggestion, one chip, but a long word cannot
                      // have the row: the history wall's leash, the chip's
                      // label folding before it — the wrap's cells get no
                      // bound of their own to answer with.
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final itemWidth = constraints.maxWidth.clamp(0.0, 320.0);
                          return Wrap(
                            spacing: DsSpace.s8,
                            runSpacing: DsSpace.s8,
                            children: [
                              for (final suggestion in words.take(8))
                                ConstrainedBox(
                                  constraints: BoxConstraints(maxWidth: itemWidth),
                                  child: DsChip(
                                    label: Text(suggestion, maxLines: 1, overflow: TextOverflow.ellipsis),
                                    selected: false,
                                    onChanged: (on) {
                                      _field.text = suggestion;
                                      _run(suggestion);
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
            if (_word.isNotEmpty)
              Expanded(
                child: HuyaVideoGrid(
                  // A word is a new feed: the grid starts over.
                  storageKey: 'huya-search-$_word',
                  videos: state.videos,
                  loading: state.loading,
                  hasMore: false,
                  onLoadMore: () async {},
                  onOpen: _open,
                  // The pull re-asks the word on screen (the controller's
                  // refresh path, past the same-word guard the typed search
                  // keeps).
                  onRefresh: controller.refresh,
                  error: vodFailureText(state.error),
                  onRetry: () => unawaited(controller.search(_word)),
                  emptyTitle: t.huya.searchEmpty,
                  emptyDescription: t.huya.searchEmptyDescription,
                ),
              )
            // Still typing the first ask: the history stays the page's face
            // under the completions, a run one tap away.
            else
              Expanded(child: _HuyaSearchIdle(onPick: _run)),
          ],
        ],
    );
    if (!widget.standalone) return body;
    return ModuleRouteChrome(
      module: AppModule.huya,
      navItem: NavigationItem.huyaSearch,
      title: t.huya.search,
      child: body,
    );
  }
}

/// The search page's first face: the words this device searched, each one a
/// chip that asks again, with the wall's own way out beside it — the same
/// 搜索历史 wall the other stations keep.
final class _HuyaSearchIdle extends ConsumerWidget {
  const _HuyaSearchIdle({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final inset = PageLayoutScope.insetOf(context);
    final history = ref.watch(huyaSearchHistoryProvider);
    if (history.isEmpty) {
      return Center(
        child: DsEmptyState(
          icon: const DsIcon(DsIcons.search),
          title: Text(t.huya.searchHistoryEmpty),
          description: Text(t.huya.searchHistoryEmptyDesc),
        ),
      );
    }
    return ListView(
      // The results grid beside this view keeps its own bucket, so the idle
      // wall keeps one too: picking a word unmounts this list, and clearing
      // the field remounts it — without a key the wall always reopens at the
      // top (the hongguo search head's own bucket keeps the same shape).
      key: const PageStorageKey('huya-search-idle'),
      padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
      children: [
        Center(
          child: SearchHistoryWall(
            title: t.huya.searchHistory,
            clearLabel: t.huya.searchHistoryClear,
            removeLabel: (word) => t.huya.searchHistoryRemove(word: word),
            words: history,
            maxWidth: LiveWindow.content,
            onPick: onPick,
            onRemove: (word) => ref.read(huyaSearchHistoryProvider.notifier).remove(word),
            onClear: () => ref.read(huyaSearchHistoryProvider.notifier).clear(),
          ),
        ),
      ],
    );
  }
}
