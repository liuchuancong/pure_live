import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart' show DanmakuBlockList;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/shield/shield.dart';
import 'package:pure_live/shared/widgets/app_dialog.dart';
import 'package:pure_live/shared/widgets/app_panel.dart';

/// The actions one chat line offers: copy its words, block the sender, or
/// block a keyword (the reference's danmaku message panel).
enum RoomMessageAction { copy, blockUser, blockKeyword }

/// Opens the actions of a tapped flying danmaku over the picture. Local
/// echoes offer copying only: blocking their own viewer or words would cut
/// the viewer's own lines without ever stopping the platform's.
Future<void> showRoomMessageActions(
  BuildContext context,
  WidgetRef ref, {
  required String text,
  required String userName,
  required bool isLocal,
}) async {
  final name = userName.trim();
  // A masked name (`观***`, what a guest sees of a Bilibili viewer) is not an
  // identity: the shield's list reads it as every viewer whose name starts the
  // same way, so the row would offer to hide a crowd.
  final blockable = !isLocal && name.isNotEmpty && !DanmakuBlockList.isMaskedName(name);
  final action = await showAppPanel<RoomMessageAction>(
    context: context,
    builder: (panelContext) {
      final t = panelContext.t;
      final theme = DsTheme.of(panelContext);
      return AppPanel(
        title: Text(t.room.messageActions),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s4,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: DsSpace.s8),
              child: Text(text, maxLines: 3, overflow: TextOverflow.ellipsis, style: theme.typography.body),
            ),
            DsListRow(
              leading: const DsIcon(DsIcons.copy),
              title: Text(t.room.copy),
              onPressed: () => Navigator.of(panelContext).pop(RoomMessageAction.copy),
            ),
            if (blockable)
              DsListRow(
                leading: const DsIcon(DsIcons.ban),
                title: Text(t.room.blockUser),
                onPressed: () => Navigator.of(panelContext).pop(RoomMessageAction.blockUser),
              ),
            if (!isLocal)
              DsListRow(
                leading: const DsIcon(DsIcons.shield),
                title: Text(t.room.blockKeyword),
                onPressed: () => Navigator.of(panelContext).pop(RoomMessageAction.blockKeyword),
              ),
          ],
        ),
      );
    },
  );
  if (action == null || !context.mounted) return;
  switch (action) {
    case RoomMessageAction.copy:
      // The sender's name comes along: a line copied out of a room is quoted
      // somewhere else, where who said it is half of what it says.
      await copyRoomMessageText(context, name.isEmpty ? text : '$name: $text');
    case RoomMessageAction.blockUser:
      await blockRoomMessageSender(context, ref, name);
    case RoomMessageAction.blockKeyword:
      await blockRoomMessageKeyword(context, ref, text);
  }
}

/// Copies a line's words and says so.
Future<void> copyRoomMessageText(BuildContext context, String text) async {
  try {
    await Clipboard.setData(ClipboardData(text: text));
  } on Object {
    if (context.mounted) {
      showDsToast(context: context, title: context.t.common.copyFailed, status: DsStatus.danger);
    }
    return;
  }
  if (context.mounted) showDsToast(context: context, title: context.t.room.copied);
}

/// Adds a sender name to the shield's user list.
Future<void> blockRoomMessageSender(BuildContext context, WidgetRef ref, String name) async {
  final shield = ref.read(shieldRulesProvider.notifier);
  final full = !shield.usersHaveRoom();
  final added = !full && await shield.addUser(name);
  if (!context.mounted) return;
  showDsToast(
    context: context,
    title: switch ((added, full)) {
      (true, _) => context.t.room.userBlocked,
      (_, true) => context.t.shield.listFull,
      _ => context.t.shield.duplicateEntry,
    },
  );
}

/// Asks for the word to cut out of a line, offering the whole line first,
/// then adds it to the shield's keyword list.
Future<void> blockRoomMessageKeyword(BuildContext context, WidgetRef ref, String text) async {
  final t = context.t;
  // The dialog owns the field so its actions can watch it: the danger verb
  // disables on an emptied field instead of taking a tap that silently does
  // nothing — the composer's send key is the same shape's own word, and the
  // clearable field's clear affordance empties it in one tap.
  final field = TextEditingController(text: text);
  final picked = await showAppDialog<String>(
    context: context,
    builder: (dialogContext) => AppDialog(
      title: Text(t.room.blockKeyword),
      description: _KeywordEditor(field: field, onSubmit: (word) => Navigator.of(dialogContext).pop(word)),
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(t.common.cancel),
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: field,
          builder: (context, value, _) => DsButton(
            variant: DsButtonVariant.danger,
            onPressed: value.text.trim().isEmpty ? null : () => Navigator.of(dialogContext).pop(value.text.trim()),
            child: Text(t.room.block),
          ),
        ),
      ],
    ),
  );
  field.dispose();
  if (picked == null || picked.isEmpty || !context.mounted) return;
  final shield = ref.read(shieldRulesProvider.notifier);
  final full = !shield.keywordsHaveRoom();
  final added = !full && await shield.addKeyword(picked);
  if (!context.mounted) return;
  showDsToast(
    context: context,
    title: switch ((added, full)) {
      (true, _) => t.room.keywordBlocked,
      (_, true) => t.shield.listFull,
      _ => t.shield.duplicateEntry,
    },
  );
}

/// The keyword field of the block dialog: the whole line is offered, cut
/// down to the word that should be dropped; Enter confirms. The field's
/// controller is the dialog's ([field]), so its actions watch the same text.
final class _KeywordEditor extends StatefulWidget {
  const _KeywordEditor({required this.field, required this.onSubmit});

  final TextEditingController field;
  final ValueChanged<String> onSubmit;

  @override
  State<_KeywordEditor> createState() => _KeywordEditorState();
}

final class _KeywordEditorState extends State<_KeywordEditor> {
  @override
  Widget build(BuildContext context) => DsTextField(
    controller: widget.field,
    autofocus: true,
    clearable: true,
    maxLength: 40,
    placeholder: context.t.room.blockKeywordHint,
    onSubmitted: (word) {
      final value = word.trim();
      if (value.isNotEmpty) widget.onSubmit(value);
    },
  );
}
