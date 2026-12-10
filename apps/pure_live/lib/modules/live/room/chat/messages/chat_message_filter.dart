import 'package:live_sites/live_sites.dart';

/// The anonymous echo's shape, compiled once: the filter runs on every chat
/// line of every rebuild, and a guest-room Huya feed can be mostly these.
final RegExp _anonBadgeEcho = RegExp(r'^\S{1,24}\s+\d{1,3}$');

/// Whether [message] is a platform's standalone fan-badge echo rather than
/// something a viewer said.
///
/// Huya and some other platforms push a line whose whole text is the room's
/// fan-badge name plus its level ("玩机器 18"). It is decoration, not chat;
/// the sender's real lines already carry the badge, so the separate echo is
/// dropped from the danmaku feed and the picture overlay.
bool isStandaloneBadgeEcho(LiveMessage message) {
  if (message.type == LiveMessageType.superChat || message.type == LiveMessageType.gift) {
    return false;
  }
  final sender = message.sender;
  final name = sender?.userName.trim() ?? '';
  final badgeName = sender?.fanBadgeName.trim() ?? '';
  final badgeLevel = sender?.fanBadgeLevel.trim() ?? '';
  final text = message.text.trim();
  if (text.isEmpty) return false;
  if (badgeName.isNotEmpty && badgeLevel.isNotEmpty) {
    // The echo is the whole label — badge name and level together. A bare
    // level is not an echo shape any platform documents, and matching it
    // swallowed real chat: a level-6 fan saying 「6」 is a line viewers
    // meant to send.
    if (text == '$badgeName $badgeLevel') return true;
  }
  // An anonymous notice that is only a badge label: one short word and a
  // small number. A named sender is never treated this way.
  if (name.isEmpty && badgeName.isEmpty) {
    return _anonBadgeEcho.hasMatch(text);
  }
  return false;
}
