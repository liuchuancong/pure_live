import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:live_sites/live_sites.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/account/account_pane.dart' show AccountQrExit, showAccountSignInAlternative;
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/live/room/chat/chat_message_filter.dart' show isStandaloneBadgeEcho;
import 'package:pure_live/modules/live/room/chat/gift_text.dart';
import 'package:pure_live/modules/live/room/chat/membership_cards.dart' show isMembershipCard;
import 'package:pure_live/modules/live/room/chat/paid_banner.dart';
import 'package:pure_live/modules/live/room/chat/room_chat_memory.dart'
    show RoomChatDraftMemory, RoomChatListMemory, roomChatDraftMemoryProvider, roomChatListMemoryProvider;
import 'package:pure_live/modules/live/room/chat/room_emotes.dart';
import 'package:pure_live/modules/live/room/chat/room_message_actions.dart'
    show blockRoomMessageKeyword, blockRoomMessageSender, copyRoomMessageText, showRoomMessageActions;
import 'package:pure_live/modules/live/room/chat/room_record_tab.dart';
import 'package:pure_live/modules/live/room/chat/room_super_chats.dart' show roomSuperChatsProvider;
import 'package:pure_live/modules/live/room/chat/room_user_card.dart' show showChatUserCard;
import 'package:pure_live/modules/live/room/chat/user_level_badge.dart' show UserLevelBadge;
import 'package:pure_live/modules/live/room/controller/room_controller.dart';
import 'package:pure_live/modules/live/shield/shield.dart';
import 'package:pure_live/shared/player/emoji_atlas_loader.dart' show emojiAtlasCodes;
import 'package:pure_live/shared/shared.dart';

part 'room_chat_composer.dart';
part 'room_chat_feed.dart';
part 'room_chat_line.dart';
part 'room_chat_tabs.dart';
part 'room_danmaku_strip.dart';

/// The room's chat column: four tabs — the danmaku list with its composer, the
/// super chats where the platform keeps a board, this room's own recording
/// figures, and the shield's lists. The tab is the panel's own state; a narrow
/// column scrolls its bar rather than cutting a label.
enum _ChatTab { danmaku, superChats, recording, shield }

/// The emoticons this room's talk has actually used: the platforms hand
/// their tables over inside the messages, so the composer's panel reads
/// what the column has seen instead of fetching a table of its own. First
/// sight wins a code's place; the picture travels with it.
final Provider<List<LiveEmote>> chatSeenEmotesProvider = Provider.autoDispose<List<LiveEmote>>((ref) {
  final seen = <String, String>{};
  final messages = ref.watch(roomChatProvider);
  // The panel is a moment's view: the newest talk names the codes it
  // offers, and scanning the whole capped feed per frame (the feed
  // re-emits that often) buys nothing over the tail.
  for (final message in messages.length > 60 ? messages.sublist(messages.length - 60) : messages) {
    for (final emote in message.emotes) {
      final code = emote.code.trim();
      if (code.isEmpty || emote.url.trim().isEmpty) continue;
      seen.putIfAbsent(code, () => emote.url.trim());
    }
  }
  return [for (final entry in seen.entries) LiveEmote.of(code: entry.key, url: entry.value)];
});

/// The chat column under (or beside) the picture.
final class RoomChatPanel extends ConsumerStatefulWidget {
  /// The chat column.
  ///
  /// [translucent] leaves the panel's fill to its host: the theatre draws the
  /// column as a glass card over the picture, and a second opaque surface
  /// underneath would hide the glass.
  ///
  /// [trailing] rides at the tab row's end — the theatre column's close verb
  /// lives there instead of floating over the last tab.
  ///
  /// [showComposer] is false where the page already owns the one composer:
  /// opening the full panel must not create a second field with a second draft.
  const RoomChatPanel({this.translucent = false, this.trailing, this.showComposer = true, super.key});

  /// Whether the panel paints no fill of its own.
  final bool translucent;

  /// A verb drawn at the end of the tab row, outside the tabs themselves.
  final Widget? trailing;

  /// Whether the danmaku tab includes the composer.
  final bool showComposer;

  @override
  ConsumerState<RoomChatPanel> createState() => _RoomChatPanelState();
}

final class _RoomChatPanelState extends ConsumerState<RoomChatPanel> {
  /// The tab the viewer left open last: the store keeps the name, an
  /// unknown one (or none) opens the talk.
  late _ChatTab _tab = switch (readChatTabName()) {
    'superChats' => _ChatTab.superChats,
    'recording' => _ChatTab.recording,
    'shield' => _ChatTab.shield,
    _ => _ChatTab.danmaku,
  };

  /// The newest line the viewer had reached when they last left the chat tab.
  ///
  /// Measured by identity rather than by counting arrivals, because the feed is
  /// capped: once it is full, a burst pushes the oldest talk out and the length
  /// stops moving, so a length difference would report that nothing arrived.
  String? _lastReadId;

  /// What the chat tab holds that the viewer has not seen, worn as its badge.
  int _unread = 0;

  /// The room the mark and the badge were counted on, so an in-place room
  /// switch resets them instead of carrying the old room's count over.
  String? _unreadRoomKey;

  /// Arrivals while the viewer is on another tab. The panel counts them, not the
  /// list, which is disposed the moment another tab is picked — a count kept
  /// there would reset at exactly the moment it matters.
  void _chatArrived(List<LiveMessage>? previous, List<LiveMessage> next) {
    if (_tab == _ChatTab.danmaku) return;
    final mark = _lastReadId;
    // A line the platform gave no id cannot serve as a mark; fall back to the
    // rows there are, which is right until the feed fills up.
    final unseen = mark == null || mark.isEmpty
        ? (previous == null || next.length <= previous.length ? _unread : next.where(_countable).length)
        : _after(next, mark, fallback: _unread);
    if (unseen == _unread) return;
    setState(() => _unread = unseen);
  }

  /// Picks a tab, or arms one of the row-end verbs: leaving the danmaku tab
  /// marks what the viewer had read, arriving at it clears the badge.
  void _select(_ChatTab value) {
    setState(() => _openTab(value));
  }

  /// The tab bookkeeping of [_select] without the setState: an outside ask
  /// arrives *through* this panel's rebuild, so its fields move inside the
  /// build that reads them.
  void _openTab(_ChatTab value) {
    if (value == _ChatTab.danmaku) {
      // Coming to the tab is reading it: the badge counts what the
      // viewer left behind, not what they are looking at.
      _lastReadId = null;
      _unread = 0;
    } else if (_tab == _ChatTab.danmaku) {
      final chat = ref.read(roomChatProvider);
      _lastReadId = chat.isEmpty ? null : chat.last.messageId;
      _unread = 0;
    }
    _tab = value;
    unawaited(writeChatTabName(value.name));
  }

  /// The lines the badge counts: the talk itself. Gifts, paid cards and
  /// the session's own notices are surfaces of their own, not unread talk.
  static bool _countable(LiveMessage line) => line.type == LiveMessageType.chat;

  static int _after(List<LiveMessage> chat, String mark, {required int fallback}) {
    final index = chat.lastIndexWhere((line) => line.messageId == mark);
    // A mark whose row is gone (filtered, retracted, or pushed out of the
    // feed's capacity) cannot be counted from: the honest answer is what the
    // badge already said, not the whole feed re-read as unread.
    if (index < 0) return fallback;
    return chat.skip(index + 1).where(_countable).length;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    // The read mark and the badge belong to the room they were counted on:
    // this panel is const in the layout, so an in-place room switch (the
    // portrait swipe, the TV step) reuses this state — the old room's
    // unread count would ride into the new room as the fallback the
    // cleared feed cannot count past, and hang there. The record tab
    // resets its pick the same way.
    final room = ref.watch(roomProvider.select((state) => state.room));
    final identity = room?.ref.identityKey;
    if (identity != _unreadRoomKey) {
      _unreadRoomKey = identity;
      _lastReadId = null;
      _unread = 0;
    }
    // The super chat tab stays for every room, as the reference's chat
    // panel does, because a membership or a subscription can arrive where
    // the platform keeps no board.
    ref.listen(roomChatProvider, _chatArrived);
    final fill = widget.translucent ? OnVideoColors.clear : colors.surface;
    final board = ref.watch(roomSuperChatsProvider);
    final tab = _tab;
    final tabs = DsTabs<_ChatTab>(
      value: tab,
      onChanged: _select,
      semanticLabel: t.room.chatTitle,
      tabs: [
        DsTab(value: _ChatTab.danmaku, label: Text(t.room.danmakuList), count: _unread == 0 ? null : _unread),
        DsTab(
          value: _ChatTab.superChats,
          label: Text(t.room.tabSuperChats),
          count: board.messages.isEmpty ? null : board.messages.length,
        ),
        DsTab(value: _ChatTab.recording, label: Text(t.room.tabRecording)),
        DsTab(value: _ChatTab.shield, label: Text(t.room.tabShield)),
      ],
    );
    return ColoredBox(
      color: fill,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The host's verb (the theatre column's close) rides at the row's
          // end, outside the tabs, so it never covers the last one.
          if (widget.trailing == null)
            tabs
          else
            Row(
              children: [
                Expanded(child: tabs),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: DsSpace.s4),
                  child: widget.trailing,
                ),
              ],
            ),
          DsLine(color: colors.border),
          Expanded(
            child: switch (tab) {
              _ChatTab.danmaku => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _ChatNoticeBar(),
                  const Expanded(child: _ChatFeed()),
                  // Flexible, not bare: a non-flex child takes its intrinsic
                  // height, and the composer with its emote panel out is
                  // taller than a short column leaves — the overflow stripes
                  // came from exactly that.
                  if (widget.showComposer) const Flexible(child: RoomChatComposer()),
                ],
              ),
              _ChatTab.superChats => const _SuperChatTab(),
              _ChatTab.recording => const RoomRecordTab(),
              _ChatTab.shield => const _ShieldTab(),
            },
          ),
        ],
      ),
    );
  }
}
