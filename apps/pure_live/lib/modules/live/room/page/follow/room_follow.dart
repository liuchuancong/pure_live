import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart';
import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/l10n/translations.dart';

import 'package:pure_live/modules/live/favorites/repository/follow_repository.dart' show followsProvider;
import 'package:pure_live/modules/live/room/controller/room_controller.dart';
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// Toggles the room's follow, asking first when it would undo one.
///
/// The follow faces — the header's pill, the details' row, the picture's
/// chip, the fullscreen menu's row — share this one door, so undoing a
/// follow is confirmed the same way no matter which of them was pressed,
/// and following asks nothing.
Future<void> toggleRoomFollow(BuildContext context, WidgetRef ref) async {
  final detail = ref.read(roomProvider).room;
  if (detail == null) return;
  final key = detail.ref.identityKey;
  final followed = ref.read(followsProvider).rooms.any((entry) => entry.ref.identityKey == key);
  // Captured before the confirm below: a page torn down while its dialog was
  // up leaves this ref defunct, and a read after the dialog closed would
  // throw where the caller only wanted the toggle.
  final notifier = ref.read(roomProvider.notifier);
  if (followed) {
    final t = context.t;
    final name = (detail.anchor?.name ?? '').trim();
    final confirmed = await showAppConfirm(
      context: context,
      title: t.room.unfollowAction,
      description: t.room.unfollowConfirm(name: name.isEmpty ? detail.content.title : name),
      confirmLabel: t.room.unfollowAction,
      destructive: true,
    );
    if (!confirmed) return;
  }
  // A refused write raises rather than answering false (the repository's own
  // setTags note); every call site reaches this verb unawaited, so the raise
  // must be caught here for the failure toast below to speak at all — the
  // sibling recording toggles' try-and-fall-through shape.
  var ok = false;
  try {
    ok = await notifier.toggleFollow();
  } on Object catch (error) {
    // The false above speaks the failure to the viewer; the log names the
    // refused write for whoever diagnoses it (the recording toggles' shape).
    appLog.forCategory('follows').warning('follow toggle threw', fields: {'room': key, 'error': '$error'});
  }
  // A store that never opened no-ops without an exception: its false speaks
  // with the same word a refused write raises (the card menu's toggle).
  if (!ok && context.mounted) {
    showDsToast(context: context, title: context.t.favorites.followFailed, status: DsStatus.danger);
  }
}
