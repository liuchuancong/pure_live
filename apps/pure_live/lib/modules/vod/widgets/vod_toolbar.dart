import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_head_actions.dart';
import 'package:pure_live/layouts/page_layout_scope.dart';
import 'package:pure_live/shared/shared.dart' show CardLayout, LayoutToggle, NavigationItem, layoutHeadVerb;

/// The content tabs a feed page wears in [VodFeedToolbar]: the toolbar's row
/// is at least 44 tall, the bar starts at the page's own inset, and the
/// hairline would cut across only the tabs while the actions beside them sit
/// on none.
const DsTabsStyle kVodFeedTabsStyle = DsTabsStyle(
  height: 44,
  padding: EdgeInsets.zero,
  dividerColor: Color(0x00000000),
);

/// One head-end action a feed page offers beside the reload: the same icon
/// button at the head's end on a wide window, the same item in the more menu
/// on a narrow one — a page's action is one thing with two renderings.
final class VodFeedAction {
  /// The action, named by [label] and run by [onPressed].
  const VodFeedAction({required this.icon, required this.label, required this.onPressed});

  /// The action's glyph.
  final DsIconData icon;

  /// What the action is called, on the button's lip and in the menu.
  final String label;

  /// Runs the action.
  final VoidCallback onPressed;
}

/// The video station's feed toolbar: its tabs at the head's start, the feed's
/// own controls at its end — the card/list switch, the page's actions and a
/// reload while the window holds them. A narrow page keeps its tabs alone and
/// hands the verbs to the shell's head line (the live module's phone rule):
/// the reload rides there as itself, everything else — the layout, the page's
/// own actions — behind one labelled 更多 that opens a panel, never a glyph
/// drop-down.
final class VodFeedToolbar extends ConsumerWidget {
  /// The toolbar over [tabs]; [onRefresh] reloads the feed shown — a page
  /// with nothing of its own to reload (the search page's answers stand
  /// under their field) omits it, [showLayout] is false on a grid
  /// that has no second form, and [actions] are the page's own head-end
  /// actions — its condition entry, its cleanup — which sit before the reload.
  const VodFeedToolbar({
    required this.owner,
    required this.tabs,
    this.onRefresh,
    this.showLayout = true,
    this.actions = const <VodFeedAction>[],
    this.trailing = const <Widget>[],
    this.narrowTrailing = const <HeadVerb>[],
    this.localActions = false,
    super.key,
  });

  /// The menu entry this page is standing in for: the shell shows the head
  /// verbs only under the entry that published them.
  final NavigationItem owner;

  /// The page's tab row.
  final Widget tabs;

  /// Reloads the feed the page is showing; null leaves the reload out, so a
  /// page that has no query on the screen yet does not offer a dead button.
  final Future<void> Function()? onRefresh;

  /// Whether the feed switches between the card and the list layout.
  final bool showLayout;

  /// The page's own actions, in the order they stand at the head's end.
  final List<VodFeedAction> actions;

  /// The page's own widgets at the row's end, before the layout switch — a
  /// view's segmented switch, a filter entry. Wide only: a narrow row keeps
  /// its tabs alone.
  final List<Widget> trailing;

  /// The same controls as squares on a narrow window, handed up to the
  /// shell's head — one verb takes its direct slot, the rest fold into the
  /// ⋮ panel, the live module's phone rule.
  final List<HeadVerb> narrowTrailing;

  /// Draws narrow actions below this toolbar for a standalone route that has
  /// no shell header to host them.
  final bool localActions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final head = <VodFeedAction>[
      ...actions,
      if (onRefresh != null)
        VodFeedAction(icon: DsIcons.refreshCw, label: t.vod.refresh, onPressed: () => unawaited(onRefresh!())),
    ];
    final layouts = showLayout
        ? <(String, CardLayout)>[(t.common.layoutGrid, CardLayout.grid), (t.common.layoutList, CardLayout.list)]
        : const <(String, CardLayout)>[];
    final narrow = PageLayoutScope.isNarrow(context);
    final layoutAction = layouts.isEmpty ? null : layoutHeadVerb(context, ref);
    // A narrow head wears squares, not a strip of stretched buttons: every
    // verb hands up as a [HeadVerb], and the shell folds one into its direct
    // slot and the rest into the ⋮ panel (the live module's own rule).
    final narrowActions = <Widget>[
      ...narrowTrailing,
      for (final action in actions) HeadVerb(icon: action.icon, label: action.label, onPressed: action.onPressed),
      if (onRefresh != null)
        HeadVerb(icon: DsIcons.refreshCw, label: t.vod.refresh, onPressed: () => unawaited(onRefresh!())),
      ?layoutAction,
    ];
    final toolbar = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        children: [
          Expanded(child: tabs),
          if (!narrow) ...[
            for (final extra in trailing) ...[const SizedBox(width: DsSpace.s8), extra],
            if (layouts.isNotEmpty) ...[const SizedBox(width: DsSpace.s8), const LayoutToggle()],
            for (final action in head) ...[
              const SizedBox(width: DsSpace.s8),
              // The head's verbs take the everyday bordered control — the
              // same edge the layout switch beside them wears — not the
              // borderless chrome glyph (the caption bar's own tile), which
              // read here as a dead spot in the row.
              DsTooltip(
                message: action.label,
                excludeFromSemantics: true,
                child: DsButton.icon(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.md,
                  semanticLabel: action.label,
                  onPressed: action.onPressed,
                  icon: DsIcon(action.icon, size: 16),
                ),
              ),
            ],
          ],
        ],
      ),
    );
    if (!narrow) return toolbar;
    final scoped = PageHeadActionsScope(owner: owner, actions: narrowActions, active: !localActions, child: toolbar);
    if (!localActions) return scoped;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        scoped,
        Padding(
          padding: const EdgeInsets.only(top: DsSpace.s8),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: PageHeadActionsOverflow(actions: narrowActions),
          ),
        ),
      ],
    );
  }
}
