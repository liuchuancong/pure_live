import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/widgets.dart' show BuildContext;
import 'package:live_sites/live_sites.dart' show LiveRoom;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/share/room_share_code.dart';
import 'package:share_plus/share_plus.dart' show ShareParams, SharePlus;

export 'room_share_code.dart' show OwnClipboardTexts;

/// The room's link as the app hands it out: its web page first, then the
/// platform's share link.
String roomLinkOf(LiveRoom room) {
  for (final candidate in [room.links.webUrl, room.links.shareUrl]) {
    final value = candidate?.trim() ?? '';
    if (value.isNotEmpty) return value;
  }
  return '';
}

/// Shares [room] through the system sheet where one exists, else copies the
/// whole share text. The text carries the room three ways at once — its
/// title, the platform's own link, and a share code the reference app and
/// this one recognize (the reference's `shareRoom` shared the code alone;
/// a friend without the app still opens the link, and the code rides in
/// its own line where the decoders find it either way).
Future<void> shareRoom(BuildContext context, LiveRoom room) async {
  final t = context.t;
  final title = room.content.title.trim();
  final link = roomLinkOf(room);
  final code = encodeRoomShareCode(
    platform: room.ref.platform,
    roomId: room.ref.roomId,
    title: title,
    nick: (room.anchor?.name ?? '').trim(),
    link: link,
    cover: room.content.coverUrl.trim(),
    avatar: (room.anchor?.avatarUrl ?? '').trim(),
  );
  final text = [
    title,
    link,
    if (code.isNotEmpty) t.room.shareCodeLine(code: code),
  ].where((part) => part.isNotEmpty).join('\n');
  if (text.isEmpty) {
    if (context.mounted) showDsToast(context: context, title: t.room.shareFailed);
    return;
  }
  await shareText(context, subject: title, text: text);
}

/// Shares [link] with its [title]: a video page's share (bilibili videos
/// and bangumi, hongguo series, huya videos) — the platforms' own URL,
/// which a clipboard check or the link parser opens back.
Future<void> shareVideoLink(BuildContext context, String title, String link) async {
  // A platform that will copy instead of share carries the address alone:
  // the clipboard's one line must open the page as pasted, and the address
  // is what a copy of a link means. A real share sheet keeps the title's
  // line over the address, the way a shared post reads.
  final text = shareSheetAvailable
      ? [title.trim(), link.trim()].where((part) => part.isNotEmpty).join('\n')
      : link.trim();
  if (text.trim().isEmpty) {
    if (context.mounted) showDsToast(context: context, title: context.t.room.shareFailed);
    return;
  }
  await shareText(context, subject: title.trim(), text: text);
}

/// Whether this platform really shows the system share sheet — the phones
/// and Apple's desktops. Windows and Linux answer a share call as if it
/// landed while nothing appeared, so they copy instead.
bool get shareSheetAvailable =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS);

/// Hands [text] to the system share sheet on the platforms that have one,
/// else copies it. The sheet runs where it really shows — the phone and
/// Apple platforms; a Windows `SharePlus` call answers as if it shared
/// while nothing appeared, so Windows copies instead (the reference's
/// `shareRoom` sheet is phones-only for the same reason). The text is
/// remembered either way, so the clipboard check does not offer the viewer
/// their own share back (the reference remembers before the sheet shows).
Future<void> shareText(BuildContext context, {required String subject, required String text}) async {
  OwnClipboardTexts.remember(text);
  if (shareSheetAvailable) {
    try {
      await SharePlus.instance.share(ShareParams(text: text, subject: subject.isEmpty ? null : subject));
      return;
    } on Object {
      // A platform without a usable sheet falls through to the clipboard.
    }
  }
  if (!context.mounted) return;
  await copyText(context, text);
}

/// Copies [value] and says so. The copy is remembered, so a link or share
/// code the app itself put on the clipboard is never offered back.
Future<void> copyText(BuildContext context, String value) async {
  if (value.trim().isEmpty) return;
  try {
    await Clipboard.setData(ClipboardData(text: value));
  } on Object {
    if (context.mounted) showDsToast(context: context, title: context.t.common.copyFailed, status: DsStatus.danger);
    return;
  }
  OwnClipboardTexts.remember(value);
  if (context.mounted) showDsToast(context: context, title: context.t.room.copied);
}

/// Copies [room]'s own link (the web page, else the share link).
Future<void> copyRoomLink(BuildContext context, LiveRoom room) => copyText(context, roomLinkOf(room));
