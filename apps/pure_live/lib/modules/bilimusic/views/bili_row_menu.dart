import 'dart:async' show Future, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, immutable;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/widgets/app_panel.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'bili_row_menu.g.dart';

/// One context-menu entry as pure data, so a row's `⋮` dropdown, touch action
/// sheet, right-click menu and long-press menu all draw the exact same list.
@immutable
final class BiliRowMenuAction {
  const BiliRowMenuAction({
    required this.id,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.checked,
    this.destructive = false,
    this.description,
  });

  final String id;
  final DsIconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool? checked;
  final bool destructive;
  final String? description;
}

/// De-duplicates by [BiliRowMenuAction.id] and drops entries already rendered
/// inline on the row, preserving first-seen order.
List<BiliRowMenuAction> dedupeBiliMenuActions(Iterable<BiliRowMenuAction> actions, {Set<String> inlineIds = const {}}) {
  final seen = <String>{...inlineIds};
  final out = <BiliRowMenuAction>[];
  for (final action in actions) {
    if (seen.add(action.id)) out.add(action);
  }
  return out;
}

/// Whether this platform draws touch context panels (`DsListRow` sheets)
/// rather than desktop dropdown menus.
bool biliIsTouchPlatform() =>
    defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

/// The per-key busy set guarding async actions (`detail` expansion before
/// play / enqueue / favorite / add-to-playlist) against double taps. Rows and
/// cards watch it to paint a spinner over their cover.
@Riverpod(keepAlive: true, name: 'biliSongActionBusyProvider')
final class BiliSongActionBusyController extends _$BiliSongActionBusyController {
  @override
  Set<String> build() => const <String>{};

  bool acquire(String key) {
    if (key.isEmpty || state.contains(key)) return false;
    state = {...state, key};
    return true;
  }

  void release(String key) {
    if (!state.contains(key)) return;
    state = {
      for (final entry in state)
        if (entry != key) entry,
    };
  }
}

/// Runs [body] once per [key] at a time, releasing the busy flag on every
/// exit (including thrown errors, which callers catch inside [body]).
Future<void> biliWithBusy(WidgetRef ref, String key, Future<void> Function() body) async {
  final controller = ref.read(biliSongActionBusyProvider.notifier);
  if (!controller.acquire(key)) return;
  try {
    await body();
  } finally {
    controller.release(key);
  }
}

List<Widget> biliDsMenuItems(List<BiliRowMenuAction> actions) => [
  for (final action in actions)
    DsMenuItem(
      leading: DsIcon(action.icon, size: 16),
      label: Text(action.label),
      checked: action.checked,
      destructive: action.destructive,
      // DsMenuItem._choose runs onPressed BEFORE closing its overlay; defer
      // the verb one microtask so route pushes and new panels always open on
      // an already-closed menu (never underneath or mixed with it).
      onPressed: action.onPressed == null
          ? null
          : () {
              final verb = action.onPressed!;
              unawaited(Future<void>.microtask(verb));
            },
    ),
];

/// Opens the touch/panel form of [actions]: `DsListSection` of `DsListRow`s.
/// Popping the panel happens once, and the chosen verb runs on the next
/// microtask from its own captured page context (never a double pop).
Future<void> biliShowMenuPanel(
  BuildContext context, {
  required String title,
  required List<BiliRowMenuAction> actions,
  double bottomClearance = 0,
}) {
  if (actions.isEmpty) return Future<void>.value();
  return showAppPanel<void>(
    context: context,
    builder: (sheetContext) => AppPanel(
      title: Text(title),
      bottomClearance: bottomClearance,
      minChildHeight: 0,
      child: DsListSection(
        children: [
          for (final action in actions)
            DsListRow(
              leading: DsIcon(action.icon, size: 18),
              title: Text(action.label),
              description: action.description == null ? null : Text(action.description!),
              trailing: action.checked == true
                  ? DsIcon(DsIcons.check, size: 16, color: DsTheme.colorsOf(sheetContext).accentText)
                  : null,
              onPressed: action.onPressed == null
                  ? null
                  : () {
                      final verb = action.onPressed!;
                      Navigator.of(sheetContext).pop();
                      unawaited(Future<void>.microtask(verb));
                    },
            ),
        ],
      ),
    ),
  );
}

/// The one overflow button for row tails and compact toolbars: `DsMenuAnchor`
/// on desktop/TV, a `DsListRow` action sheet on touch. Callers pass the list
/// already filtered by [dedupeBiliMenuActions] so inline verbs never repeat.
Widget biliOverflowButton(
  BuildContext context, {
  required List<BiliRowMenuAction> actions,
  required String semanticLabel,
  double width = 40,
  double height = 40,
  bool forcePanel = false,
}) {
  if (actions.isEmpty) return SizedBox(width: width, height: height);
  if (forcePanel || biliIsTouchPlatform()) {
    return SizedBox(
      width: width,
      height: height,
      child: Center(
        child: DsButton.icon(
          variant: DsButtonVariant.ghost,
          size: DsSize.sm,
          semanticLabel: semanticLabel,
          onPressed: () => unawaited(biliShowMenuPanel(context, title: semanticLabel, actions: actions)),
          icon: const DsIcon(DsIcons.ellipsisVertical, size: 16),
        ),
      ),
    );
  }
  return SizedBox(
    width: width,
    height: height,
    child: Center(
      child: DsMenuAnchor(
        semanticLabel: semanticLabel,
        align: DsAlign.end,
        items: biliDsMenuItems(actions),
        builder: (context, menu, _) => DsTooltip(
          message: semanticLabel,
          excludeFromSemantics: true,
          child: DsButton.icon(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            semanticLabel: semanticLabel,
            onPressed: menu.toggle,
            icon: const DsIcon(DsIcons.ellipsisVertical, size: 16),
          ),
        ),
      ),
    ),
  );
}

/// Localized "更多" label convenience for callers without `t` at hand.
String biliMoreLabel(BuildContext context) => context.t.common.more;
