import 'dart:async' show unawaited;
import 'dart:io' show File;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_platform/live_platform.dart' show FormFactor;

import 'package:pure_live/app/app.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/shared/layout/window_breakpoints.dart' show LiveWindow;
import 'package:pure_live/shared/widgets/action_panel.dart';

/// Whether the file a finished download names is still on disk.
///
/// A queue row is a record, not the media: the viewer can move, rename or
/// delete the file from outside the app and the row keeps pointing at it, so
/// 打开文件 fails with no explanation and 删除文件 reports success over nothing.
/// One stat per row answers that — never a directory scan, and never for a row
/// still owed bytes: a queued or paused transfer has no finished file to look
/// for (its parts sit beside the target under their own name), so it is not
/// missing, it is unfinished.
bool downloadFilePresent(String path) {
  final file = path.trim();
  if (file.isEmpty) return false;
  try {
    return File(file).existsSync();
  } on Object {
    // An unreadable path (a drive that went away mid-read) reads as absent:
    // the row then says the file is not there, which is what the viewer can act on.
    return false;
  }
}

/// One verb of a download queue's page head: 打开文件夹, 全部暂停, 清除已完成.
///
/// A verb the queue cannot answer for right now is left out rather than greyed:
/// 全部暂停 over an idle queue is a button that only fails, and the head has no
/// room to spend on it.
final class DownloadQueueAction {
  /// The verb [label] with [icon], acting through [onPressed].
  const DownloadQueueAction({required this.label, required this.icon, this.onPressed, this.destructive = false});

  /// What the verb says, in the manager's own words.
  final String label;

  /// The verb's glyph, shared by its button and by its row in the overflow.
  final DsIconData icon;

  /// Runs the verb; null keeps it out of the head.
  final VoidCallback? onPressed;

  /// Whether the verb costs bytes, so its overflow row reads as one.
  final bool destructive;
}

/// The head every download manager's own page wears: what the queue holds and
/// where its files land, the search, one entry to its filters, and the verbs
/// that act on the whole queue.
///
/// The three managers each wrote this line themselves — the same summary, the
/// same four verbs, and a narrow window that simply ran out of room and
/// overflowed. Here the shape is fixed once: a wide head shows the search, the
/// filter entry and the verbs beside each other, a narrow one keeps the search
/// and folds the rest into 更多, as every other page in the app does. The
/// summary and the directory are what the manager can answer and this cannot
/// read, so the page hands them in; [actions] that have nothing to act on are
/// left out by the caller (see [DownloadQueueAction]).
final class DownloadQueueHeader extends StatefulWidget {
  /// The head for [summary], searching with [query] and acting through
  /// [actions]; [onSettings] hangs the manager's own settings page off the
  /// wide head's end or the narrow head's 更多 panel, the way the recording
  /// centre's head carries its own.
  const DownloadQueueHeader({
    required this.summary,
    required this.actions,
    this.searchHint,
    this.query,
    this.searchController,
    this.onQuery,
    this.settingsLabel,
    this.onSettings,
    super.key,
  });

  /// The queue's own count line: how many tasks, how many moving, how many
  /// bytes, at what speed.
  final String summary;

  /// The word for the manager's settings entry; null keeps the entry off.
  final String? settingsLabel;

  /// Opens the manager's settings page; null keeps the entry off.
  final VoidCallback? onSettings;

  /// The search box's own name; null keeps the search off — a page whose
  /// shell head already carries the word (the video station's queue) passes
  /// none, the word would live twice on the screen.
  final String? searchHint;

  /// What the search box holds; when the queue hands in no
  /// [searchController] the head follows this across rebuilds, so a
  /// queue-side reset clears the box along with the list.
  final String? query;

  /// The page-owned search controller when the queue can reset its query;
  /// null makes the head own one that tracks [query] instead of a seed that
  /// only lands on the first frame.
  final TextEditingController? searchController;

  /// Takes the typed search to the queue; null keeps the search off.
  final ValueChanged<String>? onQuery;

  /// The verbs that act on the whole queue.
  final List<DownloadQueueAction> actions;

  @override
  State<DownloadQueueHeader> createState() => _DownloadQueueHeaderState();
}

/// The head's search box: a queue that can reset its query hands in its own
/// controller (DownloadQueueHeader.searchController) and keeps it in step
/// itself; the rest get a head-owned controller that follows
/// [DownloadQueueHeader.query] across rebuilds — the one-shot seed used to
/// leave the box holding a stale word after 筛选重置 restored the full list.
final class _DownloadQueueHeaderState extends State<DownloadQueueHeader> {
  TextEditingController? _owned;

  @override
  void initState() {
    super.initState();
    if (widget.searchController == null) {
      _owned = TextEditingController(text: widget.query ?? '');
    }
  }

  // Typing lands here as an equal-text no-op (onChanged → the page's setState
  // → this compare), so the caret never jumps; only a queue-side reset or a
  // programmatic seed rewrites the box.
  @override
  void didUpdateWidget(covariant DownloadQueueHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchController != null) return;
    final word = widget.query ?? '';
    final owned = _owned;
    if (owned == null) {
      _owned = TextEditingController(text: word);
    } else if (owned.text != word) {
      owned
        ..text = word
        ..selection = TextSelection.collapsed(offset: word.length);
    }
  }

  @override
  void dispose() {
    _owned?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    final live = widget.actions.where((action) => action.onPressed != null);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < LiveWindow.toolbar;
        final hasSettings = widget.onSettings != null && widget.settingsLabel != null;
        // Never null: a queue that can't reset its query gets the head-owned
        // controller from initState, so the seed path of DsSearchField's
        // controller/initialValue pair never comes up here.
        final query = widget.onQuery;
        final hint = widget.searchHint;
        final search = query == null || hint == null
            ? null
            : SizedBox(
                width: compact ? 132 : 220,
                // A TV build reads the field as text until OK: a live search field
                // would eat the remote's arrows for caret moves. The other form
                // factors keep the search field's own shape.
                child: Consumer(
                  builder: (context, ref, _) {
                    final tv = ref.watch(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv;
                    final controller = widget.searchController ?? _owned!;
                    return tv
                        ? TvInputField(controller: controller, onChanged: query, placeholder: hint, semanticLabel: hint)
                        : DsSearchField(
                            controller: controller,
                            onChanged: query,
                            placeholder: hint,
                            semanticLabel: hint,
                          );
                  },
                ),
              );
        // The queue's whole-queue verbs, folded behind one glyph: a strip of
        // five labelled buttons read as a toolbar bolted onto the page, and the
        // recording centre's head keeps its batch verbs in one menu for the
        // same reason.
        final overflow = DsMenuAnchor(
          semanticLabel: t.common.more,
          align: DsAlign.end,
          items: [
            for (final action in live)
              DsMenuItem(
                leading: DsIcon(action.icon),
                label: Text(action.label),
                destructive: action.destructive,
                onPressed: action.onPressed,
              ),
          ],
          builder: (context, controller, _) => DsTooltip(
            excludeFromSemantics: true,
            message: t.common.more,
            child: DsButton.icon(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              semanticLabel: t.common.more,
              onPressed: live.isEmpty ? null : controller.toggle,
              icon: const DsIcon(DsIcons.ellipsisVertical),
            ),
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            Row(
              spacing: DsSpace.s8,
              children: [
                // The page's name belongs to the menu entry that opened it; what
                // only this page answers is how big the queue is. Where the
                // files land, the folder row in the menu answers.
                Expanded(
                  child: Text(
                    widget.summary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: colors.textMuted),
                  ),
                ),
                ?search,
                if (!compact && hasSettings)
                  DsTooltip(
                    excludeFromSemantics: true,
                    message: widget.settingsLabel!,
                    child: DsButton.icon(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      onPressed: widget.onSettings,
                      icon: const DsIcon(DsIcons.settings),
                      semanticLabel: widget.settingsLabel!,
                    ),
                  ),
                // Same rule the head declares and the narrow branch keeps: an
                // idle queue has no verb to answer, so the anchor stays out.
                if (!compact && live.isNotEmpty) overflow,
              ],
            ),
            if (compact && (live.isNotEmpty || hasSettings))
              // A narrow page's verbs are a 弹窗 behind a labelled button, not a
              // glyph drop-down — the rule the live module's pages follow.
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                semanticLabel: t.common.more,
                leading: const DsIcon(DsIcons.chevronDown, size: 14),
                child: Text(t.common.more),
                onPressed: () => unawaited(
                  showActionsPanel(
                    context,
                    title: t.common.more,
                    children: [
                      DsListSection(
                        children: [
                          for (final action in live)
                            DsListRow(
                              leading: DsIcon(action.icon, size: 16),
                              title: Text(action.label),
                              destructive: action.destructive,
                              onPressed: () {
                                // The panel rides the root navigator; the
                                // nearest stack from the page-side context
                                // is the page's, and popping that would
                                // leave a page under an open panel.
                                Navigator.of(context, rootNavigator: true).pop();
                                action.onPressed!();
                              },
                            ),
                          if (hasSettings)
                            DsListRow(
                              leading: const DsIcon(DsIcons.settings, size: 16),
                              title: Text(widget.settingsLabel!),
                              onPressed: () {
                                Navigator.of(context, rootNavigator: true).pop();
                                widget.onSettings!();
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The download managers' page head lives here; the per-task facts are a
/// row's ⋯ menu entry (DownloadDetailsBody through showDownloadDetails)
/// rather than a side column — the column repeated what the rows already said
/// while taking a third of their width.
