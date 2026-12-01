import 'dart:async' show unawaited;
import 'dart:io' show File;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/layout/window_breakpoints.dart' show LiveWindow;
import 'package:pure_live/shared/widgets/action_panel.dart';
import 'package:pure_live/shared/widgets/download_details.dart';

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
final class DownloadQueueHeader extends StatelessWidget {
  /// The head for [summary], searching with [query] and acting through
  /// [actions]; [onSettings] hangs the manager's own settings page off the
  /// wide head's end or the narrow head's 更多 panel, the way the recording
  /// centre's head carries its own.
  const DownloadQueueHeader({
    required this.summary,
    required this.searchHint,
    required this.query,
    required this.onQuery,
    required this.actions,
    this.searchController,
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

  /// The search box's own name.
  final String searchHint;

  /// What the search box holds.
  final String query;

  /// The page-owned search controller when the queue can reset its query.
  final TextEditingController? searchController;

  /// Takes the typed search to the queue.
  final ValueChanged<String> onQuery;

  /// The verbs that act on the whole queue.
  final List<DownloadQueueAction> actions;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    final live = actions.where((action) => action.onPressed != null);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < LiveWindow.toolbar;
        final hasSettings = onSettings != null && settingsLabel != null;
        final search = SizedBox(
          width: compact ? 132 : 220,
          child: DsSearchField(
            controller: searchController,
            initialValue: searchController == null ? query : null,
            onChanged: onQuery,
            placeholder: searchHint,
            semanticLabel: searchHint,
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
          builder: (context, controller, _) => DsButton.icon(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            semanticLabel: t.common.more,
            onPressed: live.isEmpty ? null : controller.toggle,
            icon: const DsIcon(DsIcons.ellipsisVertical),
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
                    summary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: colors.textMuted),
                  ),
                ),
                search,
                if (!compact && hasSettings)
                  DsButton.icon(
                    variant: DsButtonVariant.ghost,
                    size: DsSize.sm,
                    onPressed: onSettings,
                    icon: const DsIcon(DsIcons.settings),
                    semanticLabel: settingsLabel!,
                  ),
                if (!compact) overflow,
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
                                Navigator.of(context).pop();
                                action.onPressed!();
                              },
                            ),
                          if (hasSettings)
                            DsListRow(
                              leading: const DsIcon(DsIcons.settings, size: 16),
                              title: Text(settingsLabel!),
                              onPressed: () {
                                Navigator.of(context).pop();
                                onSettings!();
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

/// A wide download manager's right column: the selected task's facts on the
/// page's own surface. Nothing selected leaves the column empty rather than
/// inventing a task to talk about.
final class DownloadDetailsPane extends StatelessWidget {
  /// The facts [details] states; null keeps the column silent.
  const DownloadDetailsPane({required this.details, super.key});

  /// The selected task's facts, or null when the queue has nothing to show.
  final DownloadDetails? details;

  @override
  Widget build(BuildContext context) {
    final details = this.details;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return Padding(
      padding: const EdgeInsets.only(top: DsSpace.s8),
      child: details == null
          ? const SizedBox.shrink()
          : DsSurface(
              decoration: DsBoxDecoration(color: colors.control, borderRadius: BorderRadius.circular(theme.radii.card)),
              padding: const EdgeInsets.all(DsSpace.s12),
              child: DownloadDetailsBody(details: details),
            ),
    );
  }
}
