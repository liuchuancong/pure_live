import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart' show GoRouterHelper;
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/huya/controller/huya_material.dart';
import 'package:pure_live/modules/huya/widgets/huya_widgets.dart';
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/shared.dart';

/// The station's 素材库, read over the library's own server-rendered pages
/// instead of an embedded web view: the landing week's picks, one stand at a
/// time, and the library's own search, all as rows of the same grid the
/// station's other pages open their videos with. A clip's `vid` is the video
/// site's own, so opening one rides the player unchanged.
///
/// The library renders each shelf as one whole page and walks no pages — that
/// is how the station ships it — so the page asks once per shelf and the rows
/// it answers are the pool there is.
final class HuyaMaterialPage extends ConsumerStatefulWidget {
  /// The material library.
  const HuyaMaterialPage({super.key});

  @override
  ConsumerState<HuyaMaterialPage> createState() => _HuyaMaterialPageState();
}

final class _HuyaMaterialPageState extends ConsumerState<HuyaMaterialPage> {
  /// The field's cap, the search page's own: one search-field measure in
  /// the module.
  static const double _kMaterialSearchMaxWidth = 960;

  final TextEditingController _field = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(ref.read(huyaMaterialProvider.notifier).open());
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _run(String word) => unawaited(ref.read(huyaMaterialProvider.notifier).search(word));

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
    final state = ref.watch(huyaMaterialProvider);
    final controller = ref.read(huyaMaterialProvider.notifier);
    final searching = state.word.isNotEmpty;
    return PageSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The field keeps the search page's own measure — centred under a
          // 960 cap, not stretched edge to edge; the module's two search
          // fields used to read as two different controls.
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _kMaterialSearchMaxWidth),
              child: Padding(
                padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s8),
                // The search page's own TV shape: on a TV build the field
                // reads as text until OK, since a live search field would
                // eat the remote's arrows for caret moves.
                child: ref.watch(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv
                    ? TvInputField(
                        controller: _field,
                        placeholder: t.huya.materialSearchHint,
                        semanticLabel: t.huya.materialSearchHint,
                        onSubmitted: _run,
                      )
                    : DsSearchField(
                        controller: _field,
                        placeholder: t.huya.materialSearchHint,
                        semanticLabel: t.huya.materialSearchHint,
                        onSubmitted: _run,
                      ),
              ),
            ),
          ),
          // The stands ride the same chip strip the station's listings walk;
          // 精选 leads, the landing page the library itself opens with. A
          // search keeps the strip visible, so leaving the answer is one tap
          // back onto the stand it began at.
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: inset),
              child: Row(
                children: [
                  for (var index = 0; index < state.channels.length + 1; index++) ...[
                    if (index > 0) const SizedBox(width: DsSpace.s8),
                    Builder(
                      builder: (context) {
                        final hot = index == 0;
                        final channel = hot ? null : state.channels[index - 1];
                        final id = hot ? '' : channel!.id;
                        final selected = !searching && state.channelId == id;
                        return DsChip(
                          label: Text(hot ? t.huya.materialHot : channel!.label),
                          selected: selected,
                          onChanged: (on) {
                            if (!on) return;
                            _field.clear();
                            unawaited(hot ? controller.backToHot() : controller.select(channel!));
                          },
                        );
                      },
                    ),
                  ],
                  // The stands' first read can fail quietly (the page keeps
                  // its shelf): while no stand ever landed, a way back rides
                  // the strip's tail — an empty strip alone reads as the
                  // library having no stands at all.
                  if (state.channels.isEmpty) ...[
                    const SizedBox(width: DsSpace.s8),
                    DsTooltip(
                      message: t.common.retry,
                      excludeFromSemantics: true,
                      child: DsButton.icon(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        semanticLabel: t.common.retry,
                        onPressed: () => unawaited(controller.open()),
                        icon: const DsIcon(DsIcons.refreshCw, size: 15),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          // The count line reads as an answer, so it waits for one: a word
          // mid-flight has an emptied shelf behind it, and "found 0" there
          // says the index came back empty before it did. A failed read is
          // no answer either — the grid below already carries the failure
          // and its retry.
          if (searching && !state.loading && state.error == null)
            Padding(
              padding: EdgeInsets.fromLTRB(inset, 0, inset, DsSpace.s8),
              child: Text(
                t.huya.searchResults(count: state.videos.length, word: state.word),
                style: theme.typography.caption.copyWith(color: colors.textMuted),
              ),
            ),
          Expanded(
            child: HuyaVideoGrid(
              // A stand or a search word is a new feed: the grid starts over.
              storageKey: 'huya-material-${state.word.isEmpty ? 'hot-${state.channelId}' : 'search-${state.word}'}',
              videos: state.videos,
              loading: state.loading,
              hasMore: false,
              onLoadMore: () async {},
              onOpen: _open,
              // The shelf re-reads whole; the pull is the grid's own way to
              // re-ask it (the retry button and this ride one path).
              onRefresh: controller.retry,
              error: vodFailureText(state.error),
              onRetry: () => unawaited(controller.retry()),
              emptyTitle: searching ? t.huya.searchEmpty : t.huya.materialEmpty,
              emptyDescription: searching ? t.huya.searchEmptyDescription : t.huya.emptyDescription,
            ),
          ),
        ],
      ),
    );
  }
}
