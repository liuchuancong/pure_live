import 'dart:async' show StreamSubscription, Timer, scheduleMicrotask, unawaited;
import 'dart:collection' show ListQueue;

import 'package:flame_barrage/flame_barrage.dart';
import 'package:flutter/foundation.dart'
    show BindingBase, TargetPlatform, defaultTargetPlatform, kDebugMode, kIsWeb, visibleForTesting;
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter/widgets.dart' show AppLifecycleState, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
// The adapters' verdict type: the open's reads return it, so a violating
// throw can be caught into the same shape.
import 'package:fpdart/fpdart.dart' show Either;
import 'package:live_log/live_log.dart' as live_log show LogLevel;
import 'package:live_sites/live_sites.dart';
import 'package:media_core/media_core.dart';
import 'package:media_core_danmaku/media_core_danmaku.dart';
import 'package:media_core_live/media_core_live.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/account/core/account_providers.dart' show accountsProvider;
// The settings barrel's DanmakuStyle is the stored look; this file builds
// media_core_danmaku's.
import 'package:pure_live/features/settings/settings.dart' hide DanmakuStyle;
import 'package:pure_live/l10n/translations.dart' as l10n;
import 'package:pure_live/modules/live/favorites/favorites.dart';
import 'package:pure_live/modules/live/history/history.dart';
import 'package:pure_live/modules/live/recorder/recorder.dart';
import 'package:pure_live/modules/live/room/chat/gifts/gift_chat_filter.dart' show GiftChatFilter;
import 'package:pure_live/modules/live/room/chat/gifts/gift_flights.dart' show GiftFlights;
import 'package:pure_live/modules/live/room/chat/gifts/gift_text.dart' show giftLineTier;
import 'package:pure_live/modules/live/room/chat/gifts/membership_cards.dart' show membershipCard;
import 'package:pure_live/modules/live/room/chat/super_chats/room_super_chats.dart' show roomSuperChatsProvider;
import 'package:pure_live/modules/live/room/controller/room_open_timing.dart'
    show RoomOpenProxy, RoomOpenStage, RoomOpenTiming, kSlowEntryBudget;
import 'package:pure_live/modules/live/room/player/playlist/room_playlist.dart' show roomPlaylistProvider;
import 'package:pure_live/modules/live/shield/shield.dart';
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/player/teardown/player_teardown.dart' show silencePlayer;
import 'package:pure_live/shared/rooms/auto_room_switch.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'room_controller.g.dart';

/// How many chat lines the page keeps; older leave first.
const int kRoomChatLimit = 200;

/// How many of the kept chat lines may be gift lines at most: beyond it the
/// oldest gift line goes, not a chat line, so a busy room's gifts never push
/// the talk out (the reference's D07.1 `giftCapacity` — 150 of 500, the same
/// share of this list).
const int kRoomChatGiftLimit = 60;

/// How many new gift lines the list starts a second at most; a valuable gift
/// gets its line all the same (the reference's V03.5 §6.8).
const int kRoomGiftLinesPerSecond = 10;

/// How many masked Bilibili nicknames, with no full one among them, make a
/// connection say the room is not reading chat as the account it thinks it
/// is (the reference's `maskedChatsForExpiredLogin`).
const int kRoomMaskedChatsForExpiredLogin = 3;

/// How often an open room's display state is re-read. Sparse enough that a
/// watched room does not keep calling the platform, while a title, cover,
/// audience or broadcast that changed still arrives without a manual refresh.
const Duration kRoomDetailRefreshEvery = Duration(minutes: 5);

/// How the room's chat connection stands, as the chat column reads it.
///
/// The message list alone cannot tell "nobody is talking" from "we never got
/// in", and a hint that fades leaves the panel claiming the first when the
/// second is true.
enum RoomChatStatus { connecting, connected, unsupported, failed }

/// The chat's standing, with the platform's own reason when it [RoomChatStatus.failed].
typedef RoomChat = ({RoomChatStatus status, String? error});

/// What the room page holds: the room as it stands, the qualities and the
/// lines behind the chosen one, the playback's state, the committed handle,
/// the player the picture is mounted on, and the danmaku the room's chat has
/// delivered.
typedef RoomState = ({
  LiveRoom? room,
  List<LivePlayQuality> qualities,
  List<LivePlayLine> lines,
  int lineIndex,
  LivePlayQuality? quality,
  PlayerCoreState playback,
  PlayerHandle? handle,
  PlayerHandle? player,

  /// Whether the mounted player has reported a picture for this source.
  bool pictureReady,

  /// The engine-reported picture ratio; zero until geometry arrives.
  double mediaAspectRatio,
  bool audioOnly,

  /// The room's effective mute (the viewer's own toggle after the app-wide
  /// mute has had its say) and its level. Neither rides the transport
  /// stream, so this record is what carries them to every bar at once —
  /// a write here is the only echo a mute or a wheel step needs.
  bool muted,
  double volume,
  String? error,
  RoomChat chat,

  /// When this visit's current playback session began: the room's opening on
  /// entry, reset each time the engine commits a stream (a line or quality
  /// switch, a lease rebuild, a recovery re-open). The bar's 已看 clock reads
  /// it, so the count survives the bar's own hide and show and the window's
  /// presentation modes — events that never touched the stream.
  DateTime watchStartedAt,
});

RoomState _initial({bool audioOnly = false, bool muted = false, double volume = 1}) => (
  room: null,
  qualities: const [],
  lines: const [],
  lineIndex: 0,
  quality: null,
  playback: PlayerCoreState.idle,
  handle: null,
  player: null,
  pictureReady: false,
  mediaAspectRatio: 0,
  audioOnly: audioOnly,
  muted: muted,
  volume: volume,
  error: null,
  chat: (status: RoomChatStatus.connecting, error: null),
  watchStartedAt: DateTime.now(),
);

/// The viewer's shield as media_core's policy slot: the pipeline's documented
/// order runs the viewer's own blocks first (gate → policy → repeated →
/// similarity → sink), and the policy normalizes entries once, so matching
/// is case-insensitive for free. An off master switch means no policy.
///
/// A word written `/…/` is an expression, and the site package owns that
/// format: it decides which word is one and refuses the ones whose time grows
/// exponentially with the text, because the filter runs on the UI isolate for
/// every message. So the split happens here and the compiled form is handed
/// down, rather than the engine learning to read the viewer's list. Before this
/// the same list blocked a line in the recorder's sidecar and did nothing over
/// the picture, which reads as a shield that only works on files.
DanmakuFilterPolicy _shieldPolicyFor(ShieldRules rules) {
  if (!rules.enabled) return DanmakuFilterPolicy.none;
  final words = <String>[];
  final patterns = <RegExp>[];
  for (final word in rules.keywords) {
    if (!DanmakuBlockPattern.isPattern(word)) {
      words.add(word);
      continue;
    }
    if (DanmakuBlockPattern.compile(word) case final pattern?) patterns.add(pattern);
  }
  return DanmakuFilterPolicy(blockedUsers: rules.users, blockedKeywords: words, blockedPatterns: patterns);
}

/// The controller config for the viewer's fuzzy and repeated filter rules.
/// The gate and timing values stay media_core's tuned defaults.
DanmakuConfig _danmakuConfigFor(DanmakuFilterRules filter, DanmakuRepeatSettings repeat) =>
    DanmakuConfig.defaults.copyWith(
      repeatedFilterEnabled: repeat.enabled,
      repeatedFilterWindow: Duration(seconds: repeat.windowSeconds),
      similarityFilterEnabled: filter.similarityEnabled,
      similarityThreshold: filter.similarityThreshold,
      similarityCacheDuration: Duration(seconds: filter.similarityCacheSeconds),
      similarityMaxCacheSize: filter.similarityMaxCacheSize,
    );

/// The flying layer's engine for a live room: a paused picture must not stop
/// the room's comments — they are a live flow that keeps arriving, so the
/// binding's pause is swallowed here while the stock controller is left to
/// the video player, whose comments follow its own timeline.
final class RoomBarrageController extends BarrageController {
  @override
  void pause() {}
}

/// The room's flying danmaku pipeline, one per open room: the site's
/// session events are accepted into the media_core danmaku controller,
/// whose pipeline (the viewer's shield policy, then the gate and the
/// duplicate/similarity filters) runs first; the sink hands every accepted
/// message to the chat list and the flame engine (the flying layer) at
/// once, and the player binding carries seek along — a paused picture does
/// not stop a live flow.
final class RoomDanmakuPipeline {
  RoomDanmakuPipeline(
    this.onChat, {
    required this.showChatGifts,
    required this.chatGiftsAboveTier,
    required this.showFlyGifts,
    required String Function() streamer,
    required ShieldRules shield,
    required DanmakuFilterRules filter,
    required DanmakuRepeatSettings repeat,
    required bool Function() showFixedTop,
    required bool Function() showFixedBottom,
    required this.onShielded,
  }) : barrage = RoomBarrageController() {
    chatGifts = GiftChatFilter(clock: DateTime.now)..aboveTier = chatGiftsAboveTier();
    danmaku = DanmakuController(
      sink: _ChatMirrorSink(
        onChat: onChat,
        inner: FlameBarrageSink(barrage),
        showFixedTop: showFixedTop,
        showFixedBottom: showFixedBottom,
        // Read once: the row is drawn from what the site sent, then the copy
        // goes, so the map cannot grow with the room.
        originalOf: _originals.remove,
      ),
      config: _danmakuConfigFor(filter, repeat),
      policy: _shieldPolicyFor(shield),
    );
    // The shield's own verdicts are the ones the room counts: a duplicate or a
    // collapsed repeat is the room's traffic, not something the viewer asked
    // never to see.
    danmaku.onSuppressed = (_, _) => onShielded();
    // The gift and paid-card lines are shielded here, outside the pipeline
    // (a gift never enters it), off the very rules this controller was
    // built with. Waiting for the first rule change would leave those two
    // lists unarmed for the whole visit: a blocked name's paid lines would
    // go through until the viewer touched a rule.
    setShieldPolicy(shield);
    giftFlights = GiftFlights(
      clock: DateTime.now,
      // Read per gift, so the switch bites the very next one; a gift that
      // started its combo before the switch went off is forgotten by
      // [setFlyGifts].
      emit: (item) {
        if (showFlyGifts()) barrage.send(item);
      },
      streamer: streamer,
    );
  }

  /// The flame engine the flying layer draws with.
  final RoomBarrageController barrage;

  /// The danmaku controller running the reference pipeline's filters.
  late final DanmakuController danmaku;

  /// Where the accepted chat lands (the room state subscribes); `replaceId`
  /// names a gift line a growing combo updates.
  final void Function(LiveMessage message, {String? replaceId}) onChat;

  /// Whether a platform gift gets a chat line (read per gift, so the switch
  /// bites the very next one).
  final bool Function() showChatGifts;

  /// Whether the chat list keeps only valuable gifts (read per gift, so the
  /// switch bites the very next one).
  final bool Function() chatGiftsAboveTier;

  /// Says that the viewer's shield hid a message; the room's
  /// 「本场已屏蔽 {count} 条」 counts these.
  final void Function() onShielded;

  /// Whether the platform's valuable gifts fly over the picture (read per
  /// gift, like the chat switch).
  final bool Function() showFlyGifts;

  /// The gifts that fly over the picture, with the reference's tier, combo
  /// and rate rules.
  late final GiftFlights giftFlights;

  /// The chat list's gift lines under "只显示值钱的礼物".
  late final GiftChatFilter chatGifts;

  /// The paid cards this session has already given a line to, oldest first, so
  /// a platform's re-poll of one purchase does not stack up (see [accept]).
  final Set<String> _paidShown = <String>{};

  /// The site's own message behind a line the pipeline is about to accept,
  /// under the key [_lineKey] the mirror asks with. The filters judge a line and
  /// then rebuild it, and a rebuild cannot invent what the platform said about
  /// who spoke: the avatar, its badges and role, the name colour it chose, the
  /// emoticons inside the text. Bounded and drained on read, because a room runs
  /// for hours and a line is drawn once.
  final Map<String, LiveMessage> _originals = <String, LiveMessage>{};

  /// The player binding carrying pause and seek into the barrage.
  DanmakuPlayerBinding? binding;

  /// Brings the controller's session up over a bridge: the app's own site
  /// session owns the real connection, so the transport only settles the
  /// controller's state machine — after this, the gate, the policy and the
  /// content filters run for every accepted message, and the sink flies
  /// them onto the flame layer and the chat overlay at once.
  Future<void> start({required String platform, required String roomId}) async {
    danmaku.installTransport(_BridgeTransport(platform: platform, roomId: roomId));
    await danmaku.connect(DanmakuRoomRef(platform: platform, roomId: roomId));
  }

  /// Applies the viewer's fuzzy filter and repeated-collapse settings to the
  /// following messages, without reconnecting or forgetting the compared
  /// texts.
  void configure(DanmakuFilterRules filter, DanmakuRepeatSettings repeat) {
    danmaku.updateConfig(_danmakuConfigFor(filter, repeat));
  }

  /// Applies a changed shield rule set to the following messages: the
  /// policy is a plain object the controller swaps in place, so the next
  /// line is judged by the new words without reconnecting.
  ///
  /// The same words are built into a block list for the messages that never
  /// reach the pipeline — a gift is one of them (see [accept]). Without this a
  /// viewer can block a name and still be shown that name's paid line and gift
  /// animation, which reads as the shield being decorative.
  void setShieldPolicy(ShieldRules rules) {
    danmaku.policy = _shieldPolicyFor(rules);
    if (identical(rules, _shieldRules)) return;
    _shieldRules = rules;
    _shieldBlockList = rules.enabled ? DanmakuBlockList.of(users: rules.users, keywords: rules.keywords) : null;
  }

  ShieldRules? _shieldRules;
  DanmakuBlockList? _shieldBlockList;

  /// Applies a changed "飞行弹幕显示礼物" choice: turning it off forgets the
  /// combos on their way without flying their ends.
  void setFlyGifts({required bool enabled}) {
    if (!enabled) giftFlights.clear();
  }

  /// Applies the chat list's gift switch: off forgets the combos counted
  /// out of sight.
  void setChatGifts({required bool enabled}) {
    if (!enabled) chatGifts.clear();
  }

  /// Whether the chat list keeps only valuable gifts.
  bool get chatAboveTier => chatGifts.aboveTier;

  /// Applies a changed "只显示值钱的礼物" choice to the next gift.
  set chatAboveTier(bool enabled) => chatGifts.aboveTier = enabled;

  /// Feeds one accepted site message through the pipeline.
  void accept(LiveMessage message) {
    // A gift is a line of its own, never flying chat: the list's switch
    // decides it, and the flying layer's own switch is its own setting.
    if (message.type == LiveMessageType.gift) {
      // The shield is consulted here because a gift never enters the pipeline:
      // the block list is the viewer's own words, and paying for a message is
      // not a way back onto a screen they cleared.
      if ((_shieldRules?.enabled ?? false) && (_shieldBlockList?.blocks(message) ?? false)) {
        onShielded();
        return;
      }
      if (showChatGifts()) {
        // The tier gate reads here, per gift: the setter early-returns on
        // an unchanged value, so the steady stream pays one comparison.
        chatGifts.aboveTier = chatGiftsAboveTier();
        final line = chatGifts.add(message);
        if (line != null) onChat(line.message, replaceId: line.replaceId);
      }
      if (showFlyGifts()) giftFlights.add(message);
      return;
    }
    final sender = message.sender;
    if (message.type == LiveMessageType.superChat) {
      // A paid message is a card, not a line of flying chat - the reference's
      // own dispatch does it at this same seam. It has to arrive as what the
      // platform sold, too: the price, the banner colours the site prescribed
      // and the emoticons inside its text all live on this message, and the
      // line the pipeline would rebuild from the filters' output carries none
      // of them. The shields are consulted here for the same reason gifts are:
      // paying for a message is no way back onto a screen the viewer cleared.
      if ((_shieldRules?.enabled ?? false) && (_shieldBlockList?.blocks(message) ?? false)) {
        onShielded();
        return;
      }
      final card = message.payload is LiveSuperChatMessage ? message.payload! as LiveSuperChatMessage : null;
      // Platforms re-send a paid card on every poll until it expires. With an
      // id that arrives as an update to the line already on screen; without
      // one, the same purchase is drawn once and the re-poll is dropped.
      final id = message.messageId.trim();
      final key = id.isNotEmpty ? id : 'card:${card?.userName ?? ''}|${message.text}|${card?.price.amount ?? 0}';
      final seen = _paidShown.contains(key);
      if (seen && id.isEmpty) return;
      // A hit re-enters at the tail: an id the platform keeps re-sending on
      // every poll stays remembered as recently seen, so the cap's eviction
      // below cannot drop an active card and let its next re-poll draw a
      // duplicate line. A plain add on a member is a no-op and would leave
      // the stale insertion position in place.
      _paidShown
        ..remove(key)
        ..add(key);
      if (_paidShown.length > 500) _paidShown.remove(_paidShown.first);
      onChat(message, replaceId: seen ? id : null);
      return;
    }
    // What the platform said about who spoke rides along here, because the
    // filters hand the mirror a rebuilt line and a rebuild cannot invent it.
    final key = _lineKey(message.messageId, userName: message.sender?.userName ?? '', text: message.text);
    if (_originals.length > 400) _originals.remove(_originals.keys.first);
    _originals[key] = message;
    danmaku.acceptExternal(
      DanmakuMessage(
        type: DanmakuMessageType.chat,
        userName: sender?.userName ?? '',
        userId: sender?.userId ?? '',
        userLevel: sender?.userLevel ?? '',
        fansLevel: sender?.fanBadgeLevel ?? '',
        fansName: sender?.fanBadgeName ?? '',
        text: message.text,
        color: message.color == null
            ? DanmakuColor.white
            : DanmakuColor(message.color!.r, message.color!.g, message.color!.b),
        messageId: message.messageId,
        sentAt: message.sentAt,
        isLocal: message.isLocal,
        // What the platform calls it decides the age the gate applies: a
        // backlog or a resume resend is measured against the replay window,
        // not the live one, or joining a running room shows no history.
        replayed: message.replayed,
      ),
    );
  }

  /// Takes recalled lines off the flying layer.
  ///
  /// The engine answers for both halves of what it holds — the queued backlog
  /// and the text already crossing the picture — so a moderator's delete
  /// reaches a danmaku that has not arrived yet as well as one in mid-flight.
  /// A barrage item carries the platform's message id, the sender's id and the
  /// sender's name, which is the same three things the chat list matches on, so
  /// the two surfaces agree on which line the platform took back.
  void retract(LiveRetraction target) {
    barrage.retractWhere((item) => target.matches(userId: item.userId, userName: item.userName, messageId: item.id));
  }

  /// Takes a blocked viewer's flying danmaku off the layer, queued or
  /// mid-flight — the same lines the chat list drops in
  /// [RoomChatController.removeUser].
  void removeUser(String name) {
    final target = name.trim().toLowerCase();
    if (target.isEmpty) return;
    barrage.retractWhere((item) => (item.userName ?? '').trim().toLowerCase() == target);
  }

  /// Takes the flying danmaku a blocked word cuts out of the layer (the gift
  /// flights' sentences included, as the chat list's gift lines are).
  void removeKeyword(String word) {
    final matcher = DanmakuBlockList.of(keywords: [word]);
    if (matcher.isEmpty) return;
    barrage.retractWhere((item) => matcher.matchesText(item.content));
  }

  /// Carries playback pause/seek into the barrage engine.
  void bind(PlayerHandle handle) {
    unawaited(binding?.dispose() ?? Future<void>.value());
    binding = DanmakuPlayerBinding.forHandle(controller: barrage, handle: handle);
    binding!.attach();
  }

  Future<void> dispose() async {
    await binding?.dispose();
    binding = null;
    giftFlights.dispose();
    await danmaku.dispose();
    barrage.dispose();
  }
}

/// Where a chat line's own message is kept between the site's socket and the
/// mirror's row: the platform's id when it gives one, else the sender and the
/// text — the pair the gate itself already treats as one message.
String _lineKey(String messageId, {required String userName, required String text}) {
  final id = messageId.trim();
  return id.isNotEmpty ? id : '${userName.trim()}\u0000$text';
}

/// Mirrors the messages the pipeline accepted onto the chat list, then hands
/// them to the flying layer. The list must see exactly what the filters let
/// through, so the mirror sits after them rather than at the site seam; the
/// pinned lanes' switches drop a message from the picture only, never from
/// the list.
final class _ChatMirrorSink implements DanmakuSink {
  const _ChatMirrorSink({
    required this.onChat,
    required this.inner,
    required this.showFixedTop,
    required this.showFixedBottom,
    required this.originalOf,
  });

  final void Function(LiveMessage message, {String? replaceId}) onChat;
  final DanmakuSink inner;
  final bool Function() showFixedTop;
  final bool Function() showFixedBottom;

  /// The site's own message for a line the filters just accepted, or null when
  /// the line was composed here (a connection notice). What a platform says
  /// about who spoke - avatar, badges, role, name colour, its emoticons - lives
  /// only on that message: the pipeline hands back a rebuilt line of text.
  final LiveMessage? Function(String key) originalOf;

  @override
  void onDanmaku(DanmakuMessage message, {bool immediate = false}) {
    if (message.text.trim().isNotEmpty) {
      onChat(
        originalOf(_lineKey(message.messageId, userName: message.userName, text: message.text)) ??
            LiveMessage.normalized(
              text: message.text,
              sender: MessageSender.of(
                userId: message.userId,
                userName: message.userName,
                userLevel: message.userLevel.isEmpty ? null : message.userLevel,
                fanBadgeLevel: message.fansLevel,
                fanBadgeName: message.fansName,
              ),
              color: LiveMessageColor(message.color.r, message.color.g, message.color.b),
              messageId: message.messageId,
              sentAt: message.sentAt,
              isLocal: message.isLocal,
              // The list marks a re-shown line as 「之前发的」; the flag has to
              // survive the round trip through the pipeline or the gate's replay
              // window lets a backlog in that then claims to be live.
              replayed: message.replayed,
            ),
      );
    }
    final draws = switch (message.style?.placement) {
      DanmakuPlacement.top => showFixedTop(),
      DanmakuPlacement.bottom => showFixedBottom(),
      _ => true,
    };
    if (draws) inner.onDanmaku(message, immediate: immediate);
  }

  @override
  void onAudienceUpdate(DanmakuAudienceUpdate update) => inner.onAudienceUpdate(update);

  @override
  void onSuperChat(DanmakuSuperChat message) => inner.onSuperChat(message);

  @override
  void onNotice(DanmakuNotice notice) => inner.onNotice(notice);

  @override
  void onTransportNotice(String message) => inner.onTransportNotice(message);

  @override
  void onRoomChanged(String? roomId) => inner.onRoomChanged(roomId);

  @override
  void clearRendered() => inner.clearRendered();
}

/// The pipeline's session transport: the bridge. The site's own session
/// carries the real connection, so this one settles ready the moment it
/// starts and carries nothing else — no heartbeat, no socket, nothing to
/// stop. Its only job is to bring the controller's session to connected so
/// accepted messages run the full filter pipeline.
final class _BridgeTransport implements DanmakuTransport {
  const _BridgeTransport({required this.platform, required this.roomId});

  final String platform;
  final String roomId;

  @override
  String get id => 'bridge:$platform:$roomId';

  @override
  bool get isConnected => true;

  @override
  Duration get heartbeatInterval => Duration.zero;

  @override
  Future<void> start({required DanmakuTransportRequest request, required DanmakuTransportListener listener}) async {
    listener.onTransportReady();
  }

  @override
  Future<void> stop() async {}

  @override
  void heartbeat() {}
}

/// The chat list, on its own controller: a busy room's messages land many
/// times a second, and a chat line should never rebuild the player surface
/// beside it. The room controller feeds it; the page reads only this.
///
/// The lines change at once, and the listeners hear of it at most once a
/// frame (the reference's ChatFeed: a busy room speaks two hundred lines a
/// second, and the whole room page used to hear of each one). Of the
/// [kRoomChatLimit] lines it keeps, at most [kRoomChatGiftLimit] may be gift
/// lines — a busy room's gifts do not push the talk out (the reference's
/// D07.1) — and at most [kRoomGiftLinesPerSecond] new gift lines start a
/// second, a valuable one getting its line all the same.
@Riverpod(keepAlive: true, name: 'roomChatProvider')
final class RoomChatController extends _$RoomChatController {
  /// The combos' replacements and the removals' tests remembered for the
  /// lists that hold older lines; the least recent goes first.
  static const int _keptTraces = 64;

  static const Duration _second = Duration(seconds: 1);

  /// The lines, oldest first. Replaced wholesale by every operation and
  /// never mutated in place, so the published [state] keeps its identity
  /// between changes.
  List<LiveMessage> _lines = const [];

  /// How many of [_lines] are gift lines.
  int _gifts = 0;

  /// Lines added so far (a list's "new messages" count); a replaced line is
  /// not a new one.
  int _added = 0;

  /// How many removals there were (recalls, blocks, the gift switches),
  /// whether or not they found a line here.
  int _removals = 0;

  /// The tests of the last removals, oldest first, handed to the lists that
  /// hold older lines ([removalsSince]).
  final List<bool Function(LiveMessage message)> _removalTests = [];

  /// The lines a combo's grown count took the place of, by the line id the
  /// combo keeps, so a list holding older lines still reads the newest.
  final Map<String, LiveMessage> _replacements = {};

  /// When the newest gift lines were accepted, oldest first.
  final ListQueue<DateTime> _newGiftLines = ListQueue();

  /// Whether a change waits for the frame.
  bool _pending = false;

  /// What "now" is (tests fix it).
  @visibleForTesting
  DateTime Function() clock = DateTime.now;

  @override
  List<LiveMessage> build() => _lines;

  /// Lines added so far (a list's "new messages" count); a replaced line is
  /// not a new one.
  int added() => _added;

  /// How many removals there were.
  int removals() => _removals;

  /// How many gift lines there are.
  int giftLines() => _gifts;

  /// The tests of the removals after the first [count] of them, oldest
  /// first, for a list that holds older lines than the feed (the reference's
  /// `removalsSince`: a held list loses the blocked and recalled lines too);
  /// null when they are no longer all kept.
  List<bool Function(LiveMessage message)>? removalsSince(int count) {
    final missing = _removals - count;
    if (missing < 0 || missing > _removalTests.length) return null;
    return _removalTests.sublist(_removalTests.length - missing);
  }

  /// The newest line that took [message]'s place (a combo's grown count), or
  /// null when it is still the current one.
  LiveMessage? replacementOf(LiveMessage message) => _replacements[message.messageId];

  /// Appends [message], keeping the newest [kRoomChatLimit]; with
  /// [replaceId] it replaces that line instead, moving it to the bottom as
  /// a growing combo does.
  void add(LiveMessage message, {String? replaceId}) {
    if (replaceId != null && _replace(message, replaceId)) return;
    _append(message);
  }

  /// Tells the listeners now instead of at the next frame (a list about to
  /// be read rather than drawn wants no half-second-old lines).
  void flush() => _deliver();

  /// Clears the list (a new room opens): the counters start again, so a list
  /// that saved its place for the room before does not mistake this one for
  /// it.
  void clear() {
    _lines = const [];
    _gifts = 0;
    _added = 0;
    _removals = 0;
    _removalTests.clear();
    _replacements.clear();
    _newGiftLines.clear();
    _publish();
  }

  /// Drops every gift line (the chat gift switch was turned off).
  void removeGifts() => _removeWhere((message) => message.type == LiveMessageType.gift);

  /// Drops the gift lines below "值钱" (the tier switch was turned on).
  void removeNormalTierGifts() {
    bool belowTier(LiveMessage message) {
      if (message.type != LiveMessageType.gift || message.isLocal) return false;
      final gift = message.payload;
      return gift is LiveGift && giftLineTier(gift) == LiveGiftTier.normal;
    }

    _removeWhere(belowTier);
  }

  /// Takes back what the platform recalled: one line by its id, one viewer's
  /// lines, or the room's chat.
  ///
  /// Only said lines are taken. A gift or a status line stays: the moderator
  /// recalled what somebody typed, not what the room paid to show or what the
  /// session itself announced, and removing those would silently undo two
  /// other viewer settings.
  void retract(LiveRetraction target) {
    bool recalled(LiveMessage line) {
      if (line.type != LiveMessageType.chat) return false;
      final sender = line.sender;
      return target.matches(userId: sender?.userId, userName: sender?.userName, messageId: line.messageId);
    }

    _removeWhere(recalled);
  }

  /// Takes a blocked viewer's lines off the list (the reference's
  /// `blockUser`): what they said is gone the moment they are blocked, not
  /// from their next line on. The viewer's own lines are theirs — a block
  /// never cuts those.
  void removeUser(String name) {
    final target = name.trim().toLowerCase();
    if (target.isEmpty) return;
    _removeWhere((line) => !line.isLocal && line.sender?.userName.trim().toLowerCase() == target);
  }

  /// Takes the lines [word] cuts out of the list (the reference's
  /// `blockKeyword`): a `/…/` word matches as a pattern, and a blocked word
  /// takes the platform's gift lines too — but not the viewer's own.
  void removeKeyword(String word) {
    if (word.trim().isEmpty) return;
    final matcher = DanmakuBlockList.of(keywords: [word]);
    if (matcher.isEmpty) return;
    bool blocked(LiveMessage line) =>
        !line.isLocal &&
        (line.type == LiveMessageType.chat ||
            line.type == LiveMessageType.gift ||
            line.type == LiveMessageType.superChat) &&
        matcher.matchesText(line.text);
    _removeWhere(blocked);
  }

  /// Puts [replacement] in the place of the line [replaceId] names, moving it
  /// to the bottom (a combo's count grew): not counted in [added], and the
  /// line id stays the combo's, so a held list finds the newest from
  /// [replacementOf]. False, changing nothing, when the line is not here (it
  /// fell off the old end) — the caller then appends.
  bool _replace(LiveMessage replacement, String replaceId) {
    final index = _lines.indexWhere((line) => line.messageId == replaceId);
    if (index < 0) return false;
    final next = [..._lines]
      ..removeAt(index)
      ..add(replacement);
    _lines = next;
    if (_replacements.length >= _keptTraces) _replacements.remove(_replacements.keys.first);
    _replacements[replaceId] = replacement;
    _publish();
    return true;
  }

  /// Appends [message] to the end, under the list's cap and the gift lines'
  /// own quota and rate.
  void _append(LiveMessage message) {
    final gift = message.type == LiveMessageType.gift;
    if (gift && !_giftMayLine(message)) return;
    var next = [..._lines, message];
    if (gift) {
      _gifts++;
      // Beyond the gift quota the oldest gift line goes, not a chat line
      // (the reference's ChatFeed.giftCapacity).
      if (_gifts > kRoomChatGiftLimit) {
        next.removeAt(next.indexWhere((line) => line.type == LiveMessageType.gift));
        _gifts--;
      }
    }
    if (next.length > kRoomChatLimit) {
      final over = next.length - kRoomChatLimit;
      for (var i = 0; i < over; i++) {
        if (next[i].type == LiveMessageType.gift) _gifts--;
      }
      next = next.sublist(next.length - kRoomChatLimit);
    }
    _lines = next;
    _added++;
    _publish();
  }

  /// Whether a platform gift may start a new line: at most
  /// [kRoomGiftLinesPerSecond] a second, and a valuable one ([giftLineTier]
  /// above normal, this app's own 「值钱」 judgment) gets its line all the
  /// same. A combo's later gifts update their line and never come through
  /// here.
  bool _giftMayLine(LiveMessage message) {
    if (message.isLocal) return true;
    final gift = message.payload;
    if (gift is! LiveGift) return true;
    final now = clock();
    while (_newGiftLines.isNotEmpty && now.difference(_newGiftLines.first) >= _second) {
      _newGiftLines.removeFirst();
    }
    if (giftLineTier(gift) == LiveGiftTier.normal && _newGiftLines.length >= kRoomGiftLinesPerSecond) {
      return false;
    }
    _newGiftLines.addLast(now);
    return true;
  }

  /// Removes the lines [test] accepts, and remembers the test for the lists
  /// that hold older lines ([removalsSince]).
  void _removeWhere(bool Function(LiveMessage message) test) {
    final kept = <LiveMessage>[];
    var gifts = 0;
    var changed = false;
    for (final line in _lines) {
      if (test(line)) {
        changed = true;
        continue;
      }
      if (line.type == LiveMessageType.gift) gifts++;
      kept.add(line);
    }
    // A removal that matched nothing still counts as one: the held lists
    // follow the count, not the lines.
    _removals++;
    if (_removalTests.length >= _keptTraces) _removalTests.removeAt(0);
    _removalTests.add(test);
    if (!changed) return;
    _lines = kept;
    _gifts = gifts;
    _publish();
  }

  /// Books a change for the listeners: at most once a frame (the reference's
  /// frame scheduler), or at once where there is no frame (a test's plain
  /// Dart run, the room shield count's own seam).
  void _publish() {
    if (_pending) return;
    _pending = true;
    if (kDebugMode && BindingBase.debugBindingType() == null) {
      _deliver();
      return;
    }
    SchedulerBinding.instance
      ..scheduleFrameCallback((_) => _deliver())
      ..scheduleFrame();
  }

  void _deliver() {
    _pending = false;
    // The frame the flush was booked for can be the one the room closed in.
    if (!ref.mounted) return;
    state = _lines;
  }
}

/// One line the room raises for the viewer about a login (a Bilibili
/// connection that only sees masked names, a Twitch cookie the server
/// refused). Its `id` rises with every hint, so the same words twice in
/// a row are still a new event for the page's listener.
typedef RoomHint = ({int id, String text});

/// The room's hint channel: the controller has no context to toast with, so
/// it pushes here and the visible page shows it.
@Riverpod(keepAlive: true, name: 'roomHintProvider')
final class RoomHintController extends _$RoomHintController {
  int _lastId = 0;

  @override
  RoomHint? build() => null;

  /// Raises [text] once for the room page to toast.
  void show(String text) => state = (id: ++_lastId, text: text);
}

/// What the room's chat column keeps on screen about its own login: the words
/// and the platform whose sign-in would fix them.
typedef RoomChatNotice = ({String siteId, String text});

/// The login notice the chat column wears.
///
/// Not a toast: a viewer who is watching the picture when the room says "your
/// cookie is dead" has usually missed the toast by the time they look back at
/// the chat, and the fix — a minute at the sign-in page — is worth more than
/// the second a toast stays up. The reference keeps a bar above the list for
/// the same reason. It is set where the room can actually tell (a refused
/// Twitch cookie, a Bilibili socket that only sees masked names) and it goes
/// away on its own when the next connection stops looking like that, so an
/// old complaint cannot outlive the login that caused it.
@Riverpod(keepAlive: true, name: 'roomChatNoticeProvider')
final class RoomChatNoticeController extends _$RoomChatNoticeController {
  @override
  RoomChatNotice? build() => null;

  /// Raises the notice for [siteId] with [text].
  void show(String siteId, String text) {
    final current = state;
    if (current != null && current.siteId == siteId && current.text == text) return;
    state = (siteId: siteId, text: text);
  }

  /// Takes it away: the viewer said they saw it, or a new connection proved the
  /// login good.
  void clear() => state = null;
}

/// The talk the room's chat doors have shut out: the count the chat door
/// button and the theatre rail wear as their badge.
///
/// A mounted chat panel is an open door — the column, the theatre card, the
/// landscape drawer and the fullscreen chat all mount one — so while a panel
/// lives the viewer is looking at some chat and every arrival marks the feed
/// read. With no panel alive, arrivals past the mark left at the last close
/// are the badge. The counting follows the panel's own tab badge
/// (room_chat.dart): an identity mark, and the honest fallback when the
/// mark's row is gone.
///
/// `roomProvider` is a scoped provider, so this one declares it: the badge
/// reads the room's identity, and the same scope rules as the room's own
/// watchers apply.
@Riverpod(keepAlive: true, name: 'roomChatUnreadProvider', dependencies: [RoomController])
final class RoomChatUnreadController extends _$RoomChatUnreadController {
  /// The line the viewer last had in front of them, by identity.
  String? _mark;

  /// The talk lines there were at the mark: a feed without ids counts by
  /// length, which holds still only once the cap is full.
  int _markCount = 0;

  /// The live chat panels; none means every door is shut.
  int _surfaces = 0;

  /// The room the mark was taken on, so a room switch resets the badge.
  String? _roomKey;

  int _unread = 0;

  @override
  int build() {
    final identity = ref.watch(roomProvider.select((state) => state.room?.ref.identityKey));
    if (identity != _roomKey) {
      _roomKey = identity;
      _mark = null;
      _markCount = 0;
      _unread = 0;
    }
    ref.listen(roomChatProvider, (_, next) => _arrived(next));
    return _unread;
  }

  /// A chat surface came up: catch the mark up at once — the viewer is
  /// looking at some chat, so the badge is done.
  void surfaceOpened() {
    _surfaces++;
    _markSeen();
  }

  /// The surface went away: where the viewer left is the next mark.
  void surfaceClosed() {
    _surfaces = _surfaces > 0 ? _surfaces - 1 : 0;
    if (_surfaces == 0) _markSeen();
  }

  /// Moves the mark to the feed's newest line and clears the badge.
  void _markSeen() {
    final chat = ref.read(roomChatProvider);
    _mark = chat.isEmpty ? null : chat.last.messageId;
    _markCount = chat.where(_countable).length;
    if (_unread == 0) return;
    _unread = 0;
    // A surface opens from a panel's initState, which runs inside the sheet's
    // own build, and riverpod refuses a state write while the tree is
    // building ("Tried to modify a provider while the widget tree was
    // building"). The badge's clear waits a microtask: the frame's build is
    // synchronous, so the write always lands after it.
    scheduleMicrotask(() => state = 0);
  }

  void _arrived(List<LiveMessage> chat) {
    if (_surfaces > 0) {
      _markSeen();
      return;
    }
    // A door shut on an empty feed counts from nothing: the arriving talk is
    // all unread. Without ids the length difference stands in (right until
    // the cap holds the length still).
    final count = chat.where(_countable).length;
    final unseen = _mark == null || _mark!.isEmpty
        ? (count <= _markCount ? _unread : count)
        : _after(chat, _mark!, fallback: _unread);
    if (unseen == _unread) return;
    _unread = unseen;
    state = unseen;
  }

  /// The talk itself, not the gifts or the session's notices — the panel's
  /// own badge counts the same lines.
  static bool _countable(LiveMessage line) => line.type == LiveMessageType.chat;

  static int _after(List<LiveMessage> chat, String mark, {required int fallback}) {
    final index = chat.lastIndexWhere((line) => line.messageId == mark);
    // The mark's row gone (filtered, retracted, or pushed out of the cap)
    // says nothing about what arrived: the badge keeps what it said, the
    // panel's own rule.
    if (index < 0) return fallback;
    return chat.skip(index + 1).where(_countable).length;
  }
}

/// What one entry into a room cost, stage by stage: the numbers behind "this
/// room opens slowly", kept for the room's own details panel because a viewer
/// is not going to open a log file to answer a question the app asked them.
typedef RoomOpenRecord = ({
  String site,
  String roomId,
  RoomOpenProxy proxy,
  List<RoomOpenStage> stages,
  Duration total,
  bool failed,
});

/// The last entry's timings.
@Riverpod(keepAlive: true, name: 'roomOpenRecordProvider')
final class RoomOpenRecordController extends _$RoomOpenRecordController {
  @override
  RoomOpenRecord? build() => null;

  /// Publishes the entry that just ended, measured by [timing].
  void report(RoomOpenTiming timing, {bool failed = false}) {
    state = (
      site: timing.site,
      roomId: timing.roomId,
      proxy: timing.proxy,
      stages: timing.stages,
      total: timing.total,
      failed: failed,
    );
  }

  /// Drops it: the next room has its own numbers, and last visit's would be
  /// read as this one's.
  void clear() => state = null;
}

/// One open live room: its detail, its play plan, the playback over
/// media_core's live controller, and the danmaku session beside it.
///
/// One room plays at a time (the route pushes one page); reopening — the
/// same room or another — resets the state, tears the old playback and
/// danmaku session down, and starts over. The room's identity is not the
/// provider's identity: it is just the room being watched.
@Riverpod(keepAlive: true, name: 'roomProvider', dependencies: [roomPlaybackStandby])
final class RoomController extends _$RoomController {
  LivePlaybackController? _playback;
  RoomPlaybackSession? _session;
  RoomPlaybackStandby? _standby;

  /// The ingest relay the current lines play through (Bigo's scrambled HLS);
  /// null when the site hands the player a directly playable source.
  LiveIngestSession? _ingest;
  StreamSubscription<PlayerCoreState>? _states;
  StreamSubscription<PlayerHandle>? _handles;
  StreamSubscription<PlayerFailure>? _failures;
  StreamSubscription<LiveMessage>? _chat;

  /// The installed session's connective states, when it tells them (the
  /// site package's base sessions do): a mid-session break names itself in
  /// the column instead of a chat that silently stops.
  StreamSubscription<DanmakuStateEvent>? _chatStates;
  StreamSubscription<GeometryState>? _geometry;

  /// The adapter events that carry the first decoded frame of an entry.
  StreamSubscription<PlayerAdapterEvent>? _openSignals;

  /// The platform's own "the stored cookie was refused" events, for the site
  /// this room was opened from; cancelled with the room.
  StreamSubscription<void>? _cookieRefusals;

  /// The open room's periodic detail re-read; cancelled with the room.
  Timer? _detailRefresh;

  /// Whether a detail refresh is already in flight, so overlapping periodic or
  /// scheduler asks share one platform read.
  bool _roomRefreshInFlight = false;

  /// The timer that re-reads the plan when the platform's own address lease
  /// says it has to be rebuilt. See [RoomController._armLeaseRenewal].
  Timer? _leaseRenewal;

  /// How many times a chat the platform refused *for now* is opened again on
  /// the room's own, before the column's 重试 button is left to the viewer.
  static const int _kChatTransientRetries = 3;

  /// The pending automatic chat retry, and how many this room has spent.
  Timer? _chatRetry;
  int _chatAttempts = 0;
  LiveDanmakuSession? _danmaku;
  RoomDanmakuPipeline? _pipeline;

  /// Rises with every teardown, so an open still in flight (its detail,
  /// qualities and lines reads are network awaits) cannot build a session
  /// behind a closed or replaced room: the page is gone, the provider is
  /// not, and an unguarded continuation would play its stream to no one.
  /// The danmaku path has the same gate in [_danmakuCurrent].
  int _openEpoch = 0;

  /// Supersedes an older quality or lease plan before its network reads finish.
  int _playbackPlanEpoch = 0;

  /// The stopwatch of the entry now in flight, reported once when its picture
  /// arrives or fails, and once more if the viewer walks away from a room that
  /// has been asking longer than [kSlowEntryBudget]: "the room is slow" is
  /// four different faults, and only the numbers say which.
  RoomOpenTiming? _openTiming;

  /// Which way this entry's requests are leaving the machine.
  ///
  /// Recorded with the stages because the same stage number means two
  /// different things depending on it: a ten-second detail behind a proxy that
  /// cannot reach the edge is a network setting, and one that slow going
  /// direct is the platform or the route.
  RoomOpenProxy get _proxyForEntry => switch (ref.read(proxySettingsProvider).mode) {
    ProxyMode.off => RoomOpenProxy.direct,
    ProxyMode.system => RoomOpenProxy.system,
    ProxyMode.manual => RoomOpenProxy.manual,
  };

  /// Writes the entry's line to the log, hands its numbers to the details
  /// panel, and stops measuring.
  ///
  /// An [abandoned] entry reaches the log only: the panel belongs to the room
  /// the viewer stayed in, and the entry they walked away from has no panel
  /// left to show it on.
  void _reportOpenTiming({bool failed = false, bool abandoned = false}) {
    final timing = _openTiming;
    if (timing == null) return;
    _openTiming = null;
    appLog.forCategory('room').info(timing.line(failed: failed, abandoned: abandoned));
    if (abandoned || !ref.mounted) return;
    ref.read(roomOpenRecordProvider.notifier).report(timing, failed: failed);
  }

  /// Rises with every danmaku open the room starts (a platform account change
  /// re-opens it); an answer that arrives after a newer open, a room switch
  /// or a close installs nothing.
  int _danmakuEpoch = 0;

  /// The epoch of the room's first danmaku open while it is still in flight,
  /// else null. A login that lands inside that window (the account pane
  /// applies the stored cookies just as a room opens) has no session to
  /// re-new yet, and must not be lost.
  int? _danmakuOpeningEpoch;

  /// The names this danmaku connection has seen on Bilibili: masked ones
  /// (a guest's view) and full ones, with the hint raised once per connection
  /// ([_nameHintShown]).
  int _maskedChats = 0;
  int _namedChats = 0;
  bool _nameHintShown = false;

  LivePlayQuality? _wantedQuality;

  /// Whether this room open has spent its one plain line read after a failed
  /// plan read (see [_resolveLines]). Reset when a room opens.
  bool _linesFallbackSpent = false;

  /// The opt-in scheduler (「当前房间不可看时自动换到下一个关注」) that walks
  /// the follows when the platform's own verdict says this room cannot be
  /// watched. Created on the first state write, fed once per event turn by
  /// [_syncAutoRoomSwitch], and disposed with the provider.
  AutoRoomSwitch? _autoRoomSwitch;

  /// Whether the open in flight (or the last one) failed with a verdict the
  /// scheduler acts on — a broadcast the platform says is over, content it
  /// refuses to serve, a login it will take. A transport blink or a body
  /// this app could not read is not a verdict. Cleared when a room opens
  /// and when playback is playing again, so a recovery spent it.
  bool _autoSwitchUnavailable = false;

  /// The engine's classification of the failure it gave up on, when the
  /// error state came from the player: a network-kind one keeps its own
  /// probing and never reaches the scheduler.
  PlayerFailure? _autoSwitchPlayerFailure;

  /// Whether a scheduler feed is already booked for this event turn: a room
  /// open writes the state a dozen times, and the scheduler wants the
  /// settled room, not the middle of the burst.
  bool _autoSwitchSyncQueued = false;

  /// The request the current page asked for, so a detail failure can be
  /// retried even before a room object exists.
  String? _requestedPlatform;
  String? _requestedRoomId;

  /// Identity token of the currently mounted `RoomPage` that owns this
  /// controller. During a `pushReplacement` room switch, the incoming page
  /// claims ownership in `initState` before the outgoing page disposes, so the
  /// outgoing page's `dispose()` never tears down the incoming room.
  Object? _pageOwner;

  static String _roomKey(String platform, String roomId) => '${platform.trim().toLowerCase()}:${roomId.trim()}';

  String? get _activeRoomKey {
    final platform = _requestedPlatform;
    final roomId = _requestedRoomId;
    if (platform != null && roomId != null) return _roomKey(platform, roomId);
    return state.room?.ref.identityKey;
  }

  /// Records [token] as the active `RoomPage` owning this controller and
  /// returns it.
  Object claimPage(Object token) {
    _pageOwner = token;
    return token;
  }

  /// Whether [token] still owns this controller (no newer `RoomPage` replaced it).
  bool ownsPage(Object token) => _pageOwner == null || identical(_pageOwner, token);

  /// The audio the viewer set in this room: a replacement engine (a line
  /// switch, a recovery) must come back at the same mute and volume, not at
  /// the engine's defaults.
  bool _muted = false;

  /// The app-wide mute (the reference's `globalVolumeMute`); it overrides
  /// the room's own mute without erasing the viewer's choice.
  bool _globalMute = false;

  /// Whether this room is in ASMR/manual audio-only presentation.
  bool _audioOnly = false;
  double _volume = 1;

  /// The handle the engine configuration went to; a replacement engine (a
  /// line switch, a recovery) gets it again, a repeated event does not.
  PlayerHandle? _preparedHandle;

  /// The most recent engine this room attached, kept apart from the state so
  /// a teardown can silence it even while the provider is being disposed.
  PlayerHandle? _lastHandle;

  /// Read before the provider tree can go away: teardown may not touch ref.
  bool _forceDestroy = false;

  @override
  RoomState build() {
    _forceDestroy = ref.read(playerTuningProvider).forceDestroy;
    _standby = ref.read(roomPlaybackStandbyProvider);
    ref.onDispose(_teardown);
    ref.listen(playerTuningProvider.select((tuning) => tuning.forceDestroy), (_, next) => _forceDestroy = next);
    ref.listen(playerTuningProvider, (previous, next) {
      final handle = state.handle;
      if (handle != null) unawaited(_applyTuning(handle, previous, next));
    });
    ref.listen(playerProxyProvider, (_, _) {
      final playback = _playback;
      if (playback != null) unawaited(playback.updateEngineOptions(_storedEngineOptions()));
    });
    ref.listen(playbackSettingsProvider.select((settings) => settings.hardwareDecoding), (previous, next) {
      if (previous == next) return;
      final playback = _playback;
      if (playback != null) unawaited(playback.updateEngineOptions(_storedEngineOptions()));
    });
    ref.listen(danmakuFilterProvider, (previous, next) {
      if (previous != next) _pipeline?.configure(next, ref.read(danmakuRepeatProvider));
    });
    ref.listen(danmakuRepeatProvider, (previous, next) {
      if (previous != next) _pipeline?.configure(ref.read(danmakuFilterProvider), next);
    });
    ref.listen(shieldRulesProvider, (previous, next) {
      if (previous != next) _pipeline?.setShieldPolicy(next);
      // A rule added mid-room takes the lines it matches off the surfaces
      // that already showed them (the reference's blockUser/blockKeyword):
      // the policy alone only stops the next message. A rule taken back
      // cannot put lines back, and the 「本场已屏蔽」 count keeps its own
      // semantics — these are lines the viewer asked never to see, counted
      // where the pipeline hid them, not here.
      if (previous == null || identical(previous, next) || !next.enabled) return;
      final chat = ref.read(roomChatProvider.notifier);
      for (final name in next.users) {
        if (previous.users.contains(name)) continue;
        chat.removeUser(name);
        _pipeline?.removeUser(name);
      }
      for (final word in next.keywords) {
        if (previous.keywords.contains(word)) continue;
        chat.removeKeyword(word);
        _pipeline?.removeKeyword(word);
      }
    });
    ref.listen(danmakuShowGiftsProvider, (previous, next) {
      if (previous == next) return;
      _pipeline?.setFlyGifts(enabled: next);
    });
    // The chat list's gift switch mirrors the flying one: off takes the
    // gift lines already on the list away, and forgets the combos counted
    // out of sight — the same cleanup the pipeline's setChatGifts names.
    ref.listen(chatShowGiftsProvider, (previous, next) {
      if (previous == next) return;
      _pipeline?.setChatGifts(enabled: next);
      if (next) return;
      ref.read(roomChatProvider.notifier).removeGifts();
    });
    // The tier gate reads per gift below, so a change bites the next gift
    // at once; turning the gate on also takes the cheap lines already on
    // the list away — a switch the viewer flips mid-room is not a hint for
    // the next room only.
    ref.listen(chatGiftsAboveTierProvider, (previous, next) {
      if (previous == next) return;
      _pipeline?.chatAboveTier = next;
      if (next) ref.read(roomChatProvider.notifier).removeNormalTierGifts();
    });
    ref.listen(playbackSettingsProvider.select((settings) => settings.globalMute), (previous, next) {
      if (previous == next) return;
      _globalMute = next;
      state = _with();
      final handle = state.handle;
      if (handle != null) unawaited(_setHandleMute(handle));
    });
    // A platform account changed (signed in, a renewed cookie, signed out).
    // The site adapters already read the new cookies from the store, so only
    // the room's danmaku has to ask for its credentials again — the
    // reference's `secrets.cookieChanges` seam. The playback keeps running.
    ref.listen(accountsProvider, (previous, next) {
      final siteId = state.room?.ref.platform;
      if (siteId == null) return;
      if (_sameCredential(previous?.credentials[siteId], next.credentials[siteId])) return;
      unawaited(_onLoginChanged(siteId));
    });
    // The follow-walking switch is the room's last resort: a flip in the
    // settings page restarts the round, so nothing the state before tried is
    // skipped or retried because of it.
    ref.listen(autoRoomSwitchProvider, (previous, next) {
      if (previous != next) _autoRoomSwitch?.restart();
    });
    ref.onDispose(() => _autoRoomSwitch?.dispose());
    return _initial();
  }

  /// Opens the room behind [platform] and [roomId]: detail first, then the
  /// qualities it offers; the first playable line begins playback. The
  /// danmaku session opens beside that, never before it. A room that cannot
  /// open says why in the state error field — the page shows it, never a blank.
  ///
  /// [automatic] marks a room the follow-walking switch opened: the round's
  /// spent attempts survive it, so the room it came from is not tried again.
  Future<void> open({required String platform, required String roomId, LiveRoom? known, bool automatic = false}) async {
    // A room that is already playing for this very page is adopted, not
    // reopened: the floating player hands the live handle back when its
    // window returns, and tearing it down would restart the stream, drop the
    // danmaku session and show a black frame for the length of a fresh
    // handshake. Only a healthy handle whose room matches is adopted — a
    // failed or stopped room takes the full path.
    final existing = state;
    final sameRoom = existing.room?.ref.platform == platform && existing.room?.ref.roomId == roomId;
    if (sameRoom && existing.handle != null && existing.error == null) {
      _requestedPlatform = platform;
      _requestedRoomId = roomId;
      return;
    }
    _requestedPlatform = platform;
    _requestedRoomId = roomId;
    // The last room's verdict says nothing about this one.
    _autoSwitchUnavailable = false;
    _autoSwitchPlayerFailure = null;
    _autoSwitch.setRoom(
      known ?? LiveRoom.normalized(platform: platform, roomId: roomId),
      automatic: automatic,
    );
    unawaited(_teardown());
    _linesFallbackSpent = false;
    _openTiming = RoomOpenTiming(site: platform, roomId: roomId, proxy: _proxyForEntry);
    // Last visit's numbers describe last visit's room.
    ref.read(roomOpenRecordProvider.notifier).clear();
    ref.read(roomChatNoticeProvider.notifier).clear();
    final epoch = _openEpoch;
    ref.read(roomSuperChatsProvider.notifier).clear();
    final settings = ref.read(playbackSettingsProvider);
    // ASMR is an Android-only automatic audio-only entry (the reference's
    // `enableAsmrSleepMode`); the room page starts its sleep timer beside it.
    _audioOnly = !kIsWeb && defaultTargetPlatform == TargetPlatform.android && settings.asmrSleepMode;
    _muted = settings.muted;
    _globalMute = settings.globalMute;
    _volume = playbackStartVolume(ref.read(playbackSettingsProvider));
    state = _initial(audioOnly: _audioOnly, muted: _muted || _globalMute, volume: _volume);
    _preparedHandle = null;
    ref.read(roomChatProvider.notifier).clear();
    ref.read(roomShieldCountProvider.notifier).reset();
    final site = ref.read(sitesProvider).getById(platform);
    // Not `roomProvider`: that name is this file's notifier provider at the
    // bottom, and a shadow here would hand anyone adding a read below the
    // site's capability object instead.
    final roomCapability = site?.capability<LiveRoomProvider>();
    final playbackProvider = site?.capability<LivePlaybackProvider>();
    if (site == null || roomCapability == null || playbackProvider == null) {
      state = _with(error: l10n.t.room.siteCapabilityMissing);
      _reportOpenTiming(failed: true);
      return;
    }
    // B-7: the platform says in its own words when it threw the stored cookie
    // out and carried on anonymously. That is a typed event from the site, so
    // the room listens to it instead of recognising the chat's notice by its
    // exact sentence — the socket's notice only told about the danmaku, and a
    // refused playback cookie said nothing to the viewer at all.
    final refusals = site.capability<LiveCookieRefusalFeed>();
    _cookieRefusals = refusals?.cookieRefusals.listen(
      (_) => _onCookieRefused(platform),
      onError: (Object _) {
        // A refusal stream that dies would cancel the subscription for good
        // and silently retire the cookie-refused notice for the rest of the
        // visit (the pip mirror's rule).
      },
    );
    // The card the viewer picked draws the first frame; the platform's
    // detail answer replaces it below.
    if (known != null) state = _with(room: known);
    // The adapters' contract is "errors come back left"; a read that breaks
    // it (an unguarded adapter body) would ride the open's `unawaited` into
    // the zone with the room parked on connecting forever — the areas
    // catalog's same defense. It lands here as a verdict like any other.
    final Either<LiveSiteError, LiveRoom> roomAnswer;
    try {
      roomAnswer = await roomCapability.getRoom(roomId);
    } on Object catch (error) {
      appLog
          .forCategory('room')
          .warning('room read threw', fields: {'site': platform, 'room': roomId, 'message': '$error'});
      if (ref.mounted && epoch == _openEpoch) {
        state = _with(error: networkFailureText(error));
        _reportOpenTiming(failed: true);
      }
      return;
    }
    unawaited(
      roomAnswer.match(
        (error) async {
          if (epoch != _openEpoch) return;
          _recordAutoSwitchVerdict(error);
          state = _with(error: error.message);
          _reportOpenTiming(failed: true);
        },
        (detail) async {
          if (epoch != _openEpoch) return;
          _openTiming?.markDetail();
          // A detail that opens the room also passes the anomaly guard: a
          // platform that answers with an audience of 1 for a room whose
          // card knew thousands keeps the card's figure until the next
          // honest read.
          final room = _fillTitleFromKnown(known == null ? detail : detail.withAudienceFallbackFrom(known));
          state = _with(room: room);
          _armDetailRefresh();
          unawaited(_recordHistory(room));
          unawaited(_mergeFollowDetail(room));
          unawaited(_loadSuperChats(room));
          // Chat runs beside the stream, never ahead of it: one danmaku
          // handshake gets its whole budget (10 s on a Douyin edge this network
          // cannot reach), and awaiting it here made the viewer wait that out
          // for the first frame.
          final danmakuProvider = site.capability<LiveDanmakuProvider>();
          if (room.broadcast.isLiveNow && danmakuProvider != null) {
            unawaited(_openDanmaku(danmakuProvider, room));
          } else {
            // A replay, or a platform that carries no chat: the column names
            // that instead of showing an empty list that reads as a quiet room.
            state = _with(chat: (status: RoomChatStatus.unsupported, error: null));
          }
          // The same adapter-contract net as the room read above: a
          // violating throw here would leave the room on its detail card
          // with no qualities and no plan read at all.
          final Either<LiveSiteError, List<LivePlayQuality>> qualitiesAnswer;
          try {
            qualitiesAnswer = await playbackProvider.getQualities(room: room);
          } on Object catch (error) {
            appLog
                .forCategory('room')
                .warning(
                  'qualities read threw',
                  fields: {'site': room.ref.platform, 'room': room.ref.roomId, 'message': '$error'},
                );
            if (epoch == _openEpoch) {
              state = _with(error: networkFailureText(error));
              _reportOpenTiming(failed: true);
            }
            return;
          }
          unawaited(
            qualitiesAnswer.match(
              (error) async {
                if (epoch != _openEpoch) return;
                _recordAutoSwitchVerdict(error);
                state = _with(error: error.message);
                _reportOpenTiming(failed: true);
              },
              (qualities) async {
                if (epoch != _openEpoch) return;
                _openTiming?.markQualities();
                _wantedQuality = _pickQuality(qualities);
                state = _with(clearError: true, qualities: qualities, quality: _wantedQuality);
                await _startPlayback(playbackProvider, room);
              },
            ),
          );
        },
      ),
    );
  }

  /// The room as this app already knows it: the list it was opened from, a
  /// follow, or the watch record. A detail whose platform page carries no
  /// title falls back to it below.
  LiveRoom? _knownRoomOf(String platform, String roomId) {
    final normalized = platform.trim().toLowerCase();
    for (final room in _knownRooms()) {
      if (room.ref.platform == normalized && room.ref.roomId == roomId.trim()) return room;
    }
    return null;
  }

  Iterable<LiveRoom> _knownRooms() sync* {
    final playlist = ref.read(roomPlaylistProvider)?.rooms;
    if (playlist != null) yield* playlist;
    yield* ref.read(followsProvider).rooms;
    for (final (room, _) in ref.read(historyProvider).records) {
      yield room;
    }
  }

  /// [detail] with its title filled from what the app already knows of the
  /// room when the platform's room page carries none (Kuaishou's page has
  /// no broadcast title, only its list cards do): the card the room was
  /// opened from (the playlist), the follow, or the watch record — the
  /// reference's rule of entering from a card keeping the card's title. A
  /// detail with its own title is left as it is.
  LiveRoom _fillTitleFromKnown(LiveRoom detail) {
    if (detail.content.title.trim().isNotEmpty) return detail;
    final title = _knownRoomOf(detail.ref.platform, detail.ref.roomId)?.content.title.trim() ?? '';
    if (title.isEmpty) return detail;
    return detail.rebuild((b) => b.content = detail.content.rebuild((c) => c.title = title).toBuilder());
  }

  /// Switches the quality: the plan is re-read at the new quality and
  /// playback starts over from its first line - unless the platform answers
  /// with the media that is already playing, which is a tier it cannot serve
  /// (see [isSamePlayPlan]); then only the label moves.
  Future<void> selectQuality(LivePlayQuality quality) async {
    final room = state.room;
    final playbackProvider = _playbackCapabilityOf(room);
    if (room == null || playbackProvider == null) return;
    final epoch = _openEpoch;
    // What the record named before the pick: the chip moves now so the tap
    // reads at once, and goes back if the ask fails — the stream that keeps
    // playing is the old tier at the old line, and a record still naming the
    // refused pick would disagree with the audio until some later event
    // resynced it.
    final previousQuality = state.quality;
    final previousLine = state.lineIndex;
    _wantedQuality = quality;
    state = _with(quality: quality, lineIndex: 0);
    final landed = await _startPlayback(playbackProvider, room, keepPlayingWhenUnchanged: true);
    if (!landed && ref.mounted && epoch == _openEpoch) {
      // The refused ask's own word comes off the plan too: the line resolver
      // and the lease rebuild read it, so a record still naming the refused
      // tier would re-ask it on its own — the very disagreement the rollback
      // exists to avoid.
      _wantedQuality = previousQuality;
      state = _with(quality: previousQuality, lineIndex: previousLine);
    }
  }

  /// Moves playback to the line at [index] without re-reading the plan.
  Future<void> selectLine(int index) async {
    // The pick is the newest word on the plan: a sweep still resolving — a
    // quality switch, a lease renewal — must not land its `play` afterwards
    // and start over at line zero, nor write the engine's reset source
    // index over the line just chosen.
    _playbackPlanEpoch++;
    final planEpoch = _playbackPlanEpoch;
    // The room this pick belongs to: teardown re-epochs the room without
    // touching the plan, so the plan gate alone cannot tell that the switch
    // was answered into a room that is already gone.
    final epoch = _openEpoch;
    // The engine's truth to fall back on: the switch below writes the pick
    // in before it can know it will land, and a refused one must not leave
    // the record naming a line that never played.
    final previous = state.lineIndex;
    state = _with(lineIndex: index);
    // A line switch over no committed handle — the picker's way out of a
    // failed open — stages a fresh sweep, whose staged player carries the
    // first frames the same way an open's does.
    try {
      await _playback?.switchLine(index);
    } on Object catch (error, stack) {
      // The same net as the play hand-off: the kernel's abandonment error is
      // the race's loser, not the room's verdict. Log it here so it does not
      // reach the zone through the awaiting callers; the plan that won owns
      // the surface.
      appLog
          .forCategory('room.player')
          .error(
            'line switch failed',
            fields: {'site': state.room?.ref.platform, 'room': state.room?.ref.roomId, 'line': index},
            error: error,
            stackTrace: stack,
          );
      if (ref.mounted && epoch == _openEpoch && planEpoch == _playbackPlanEpoch) {
        if (state.handle != null) {
          // The old line is still what the engine serves: the pick goes back
          // to it, or the line chips would light a line that refused, the
          // next-line verb would skip from a phantom index, and the lease
          // re-arm below would read the failed line's deadline and re-open
          // the stream minutes later on its own — the very gap the lease
          // mechanism exists to avoid.
          state = _with(lineIndex: _playback?.sourceIndex ?? previous);
          ref.read(roomHintProvider.notifier).show(networkFailureText(error));
        } else {
          state = _with(error: networkFailureText(error));
        }
      }
    }
    // Each line carries its own lease, so the timer is the new line's — the
    // room this switch belonged to, not a room that replaced it mid-flight.
    if (ref.mounted && epoch == _openEpoch) _armLeaseRenewal();
  }

  /// The recovery button: the live controller's retry.
  Future<void> retry() async {
    final playback = _playback;
    if (playback != null && state.room != null) {
      // A retry over no committed handle is a fresh sweep (an open whose
      // candidates all failed): its staged player carries the first frames
      // the same way an open's does.
      try {
        await playback.retry();
      } on Object catch (error, stack) {
        // The same net as the play hand-off: an abandoned retry is the
        // race's loser, not a verdict. The room's failure surface already
        // speaks for itself — the engine's own streams report a real
        // failure — so this stays a log line, not a state write.
        appLog
            .forCategory('room.player')
            .error(
              'retry failed',
              fields: {'site': state.room?.ref.platform, 'room': state.room?.ref.roomId},
              error: error,
              stackTrace: stack,
            );
      }
      return;
    }
    final platform = _requestedPlatform;
    final roomId = _requestedRoomId;
    if (platform != null && roomId != null) {
      await open(platform: platform, roomId: roomId, known: state.room);
    }
  }

  /// Re-reads the room's display state without tearing playback down: the
  /// site's own refresh read is sparse, so the stored room keeps what it
  /// already knew and takes the new status, figures and text. A listener
  /// holding an offline room learns the streamer is back without losing
  /// the room's identity; a platform without a refresh read replays the
  /// detail request only when nothing is playing.
  ///
  /// [manual] is the viewer's own press. Periodic re-reads pass false and are
  /// skipped while the app is backgrounded, an open is in flight, or no
  /// playback exists — they never put an error overlay on a playing stream or
  /// rebuild the player, and they never stack calls on top of each other.
  Future<void> refreshRoom({bool manual = true}) async {
    if (_roomRefreshInFlight) return;
    if (!manual) {
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;
      if (_openTiming != null || state.handle == null) return;
    }
    _roomRefreshInFlight = true;
    try {
      await _refreshRoomNow(manual: manual);
    } finally {
      _roomRefreshInFlight = false;
    }
  }

  Future<void> _refreshRoomNow({required bool manual}) async {
    final room = state.room;
    final platform = _requestedPlatform;
    final roomId = _requestedRoomId;
    if (room == null || platform == null || roomId == null) return;
    final capability = ref.read(sitesProvider).getById(platform)?.capability<LiveRoomRefresh>();
    if (capability == null) {
      if (manual && state.handle == null) await open(platform: platform, roomId: roomId);
      return;
    }
    final epoch = _openEpoch;
    // The same adapter-contract net as the open's room read: the refresh
    // timer hands this through `unawaited`, so a violating throw would land
    // in the zone once a minute for the whole visit.
    final Either<LiveSiteError, LiveRoom> answer;
    try {
      answer = await capability.getRoomForRefresh(roomId: roomId);
    } on Object catch (error) {
      appLog
          .forCategory('room')
          .log(
            manual ? live_log.LogLevel.warning : live_log.LogLevel.debug,
            'refresh read threw',
            fields: {'site': platform, 'room': roomId, 'manual': manual, 'message': '$error'},
          );
      if (!ref.mounted || epoch != _openEpoch || state.room?.ref != room.ref) return;
      // The manual hand bows to the hint-not-verdict contract, word for word
      // the left branch below keeps.
      if (manual) {
        if (state.handle != null) {
          ref.read(roomHintProvider.notifier).show(networkFailureText(error));
        } else {
          state = _with(error: networkFailureText(error));
        }
      }
      return;
    }
    // The room this refresh was asked for: a switch landing mid-flight must
    // not merge the old room into the new room's state.
    if (!ref.mounted || epoch != _openEpoch || state.room?.ref != room.ref) return;
    answer.match(
      (error) {
        appLog
            .forCategory('room')
            .log(
              manual ? live_log.LogLevel.warning : live_log.LogLevel.debug,
              'refresh read failed',
              fields: {'site': platform, 'room': roomId, 'manual': manual, 'message': error.message},
            );
        // The viewer's own press still bows to the hint-not-verdict
        // contract (the plan read's rule above): a failure over a
        // committed stream is a hint — the picture keeps playing — and
        // only a room with nothing playing wears the full-screen verdict.
        if (manual) {
          if (state.handle != null) {
            ref.read(roomHintProvider.notifier).show(error.message);
          } else {
            state = _with(error: error.message);
          }
        }
      },
      (fresh) {
        // The merge runs against the state's current room, not the snapshot
        // the refresh asked for: a mid-flight audience write must survive,
        // not be rolled back by an older rebuild.
        final current = state.room;
        if (current == null || current.ref != room.ref) return;
        // A fresh read of the room card is not one of the success signals
        // that earn clearError (qualities in, lines applied, picture on
        // screen): over a room whose open failed with no stream to show it,
        // clearing would relabel the verdict "connecting" — a spinner with
        // no retry, re-armed every minute. Only a room with a live handle
        // treats this merge as success (mirror of the failure branch above,
        // which demotes to a hint only when something is playing).
        state = _with(clearError: state.handle != null, room: current.mergedWith(fresh));
      },
    );
  }

  /// The periodic re-read of the open room's figures, status and text.
  ///
  /// A room left open on a desktop is watched, not visited: without this the
  /// title, the cover and the audience a platform rewrites mid-broadcast stay
  /// as they were when the room was entered, and a streamer who stopped is only
  /// learned when the viewer asks. The cadence is sparse and the tick stands
  /// down while backgrounded, opening, or without a committed stream.
  void _armDetailRefresh() {
    _detailRefresh?.cancel();
    _detailRefresh = Timer.periodic(kRoomDetailRefreshEvery, (_) => unawaited(refreshRoom(manual: false)));
  }

  /// Pauses (the sleep timer's stop; never resumes a paused room).
  Future<void> pause() async {
    _syncSoundHold(playing: false);
    try {
      await _playback?.pause();
    } on Object catch (error) {
      // An engine that refuses the verb is not a playback failure; the
      // transport state keeps its own word (the volume verbs' rule), so
      // this stays a log line.
      appLog.forCategory('room.player').warning('pause refused', fields: {'message': '$error'});
    }
  }

  /// The room's entry in the app's sound table. Playing holds it — a claim
  /// from another kind of player hushes this room — and stopping lets it go.
  void _syncSoundHold({required bool playing}) {
    final room = state.room;
    if (room == null) return;
    final arbiter = ref.read(audioArbiterProvider.notifier);
    final owner = AudioOwner(AudioOwnerKind.live, room.ref.identityKey);
    if (playing) {
      unawaited(arbiter.claim(owner, () => Future<void>.value(_playback?.pause())));
    } else {
      arbiter.release(owner);
    }
  }

  /// Pauses or resumes.
  Future<void> togglePlayPause() async {
    try {
      await _playback?.togglePlayPause();
    } on Object catch (error) {
      // An engine that refuses the verb is not a playback failure (the
      // volume verbs' rule); the transport state keeps its own word.
      appLog.forCategory('room.player').warning('play-pause refused', fields: {'message': '$error'});
    }
  }

  /// Mutes or unmutes, remembering the choice for the next engine.
  ///
  /// An unmute from the player while the app-wide mute is on clears that
  /// setting: otherwise the button would look alive and do nothing.
  Future<void> setMuted({required bool value}) async {
    if (!value && _globalMute) {
      _globalMute = false;
      unawaited(ref.read(playbackSettingsProvider.notifier).setGlobalMute(value: false));
    }
    _muted = value;
    // Mute is not on the transport stream: the record above carries it, so
    // this write — the field now differing — is the echo every bar reads.
    state = _with();
    final handle = state.handle;
    if (handle != null) await _setHandleMute(handle);
  }

  /// Switches audio-only mode now and for every replacement engine.
  ///
  /// Audio-only is a presentation over the running stream: the surface keeps
  /// the picture mounted under its cover, so the engine keeps its video track
  /// and object alive and the switch never re-opens the line or re-attaches
  /// the decoder. Only restoring video nudges a handle an older mode may have
  /// left restricted.
  Future<void> setAudioOnly({required bool value}) async {
    if (_audioOnly == value) return;
    _audioOnly = value;
    state = _with(audioOnly: value);
    if (value) return;
    final handle = state.handle;
    if (handle == null) return;
    try {
      await handle.setAudioOnly(audioOnly: false);
    } on Object {
      // A refused mode is not a playback failure; the cover still follows.
    }
  }

  Future<void> _setHandleMute(PlayerHandle handle) async {
    try {
      await handle.setMute(muted: _muted || _globalMute);
    } on Object {
      // A preference the engine refused is not a playback failure.
    }
  }

  /// The audio the room holds (and hands every replacement engine), after
  /// the app-wide mute has had its say.
  bool muted() => _muted || _globalMute;

  /// Whether the recorder engine is capturing this room right now.
  bool isRecording() {
    final id = _recordingId;
    return id != null && ref.read(recorderEngineProvider).isRecording(id);
  }

  /// The room's recording identity (`platform:roomId`), or null before the
  /// room opens.
  String? get _recordingId => state.room?.ref.identityKey;

  /// Whether the room is followed right now.
  bool get _followed {
    final room = state.room;
    if (room == null) return false;
    final key = room.ref.identityKey;
    return ref.read(followsProvider).rooms.any((followed) => followed.ref.identityKey == key);
  }

  /// The volume the room holds. A method rather than state: the exact,
  /// unthrottled figure, while the record carries whole percents.
  double volume() => _volume;

  /// Sets the volume, remembering it for the next engine. The level rides
  /// the state record — throttled to whole percents, a drag reporting per
  /// frame — so every bar's slider reads the figure the audio holds, from
  /// whichever surface moved it.
  Future<void> setVolume(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    _volume = clamped;
    if ((clamped * 100).round() != (state.volume * 100).round()) state = _with();
    try {
      await state.handle?.setVolume(clamped);
    } on Object {
      // A preference the engine refused is not a playback failure.
    }
  }

  /// Stops the room: playback released, the danmaku session closed, the
  /// state empty. The page calls this when it leaves the route; the room's
  /// provider outlives a page on purpose so a rebuild does not restart the
  /// stream, which is exactly why the page must say when it is done.
  Future<void> close() async {
    final releasing = _teardown();
    final room = state.room;
    if (room != null) {
      ref.read(audioArbiterProvider.notifier).release(AudioOwner(AudioOwnerKind.live, room.ref.identityKey));
    }
    state = _initial(volume: _volume);
    _queueAutoSwitchSync();
    ref.read(roomChatProvider.notifier).clear();
    ref.read(roomShieldCountProvider.notifier).reset();
    ref.read(roomSuperChatsProvider.notifier).clear();
    ref.read(roomChatNoticeProvider.notifier).clear();
    await releasing;
  }

  /// Stops the room as its page leaves: the picture goes quiet now, the state
  /// writes wait for the frame.
  ///
  /// [close] clears the state in place, which a leaving page may not do: the
  /// route unmounts while the tree is being torn down, and Riverpod rejects a
  /// notification in that phase. Only the writes move, because the stream must
  /// not be heard over the page that follows. The write re-checks the room —
  /// a room opened meanwhile owns the state and the chat now.
  Future<void> closeFromPage({String? expectedKey, Object? pageToken}) async {
    if (pageToken != null && _pageOwner != null && !identical(_pageOwner, pageToken)) {
      // A newer RoomPage has already claimed this controller (for example,
      // during a pushReplacement room switch). Leave the active room alone.
      return;
    }
    final currentKey = _activeRoomKey;
    if (expectedKey != null && currentKey != null && currentKey != expectedKey) {
      // Another room has already opened on this controller.
      return;
    }
    final leavingKey = expectedKey ?? currentKey;
    if (pageToken != null && identical(_pageOwner, pageToken)) {
      _pageOwner = null;
    }
    _requestedPlatform = null;
    _requestedRoomId = null;
    final releasing = _teardown();
    // The route unmounts while the tree is being torn down; the event queue
    // runs after that frame's finalize, where a provider write is legal.
    unawaited(
      Future<void>.delayed(Duration.zero, () {
        if (!ref.mounted) return;
        if (pageToken != null && _pageOwner != null && !identical(_pageOwner, pageToken)) return;
        final nowKey = _activeRoomKey;
        if (nowKey != null && nowKey != leavingKey) return;
        if (leavingKey != null) {
          ref.read(audioArbiterProvider.notifier).release(AudioOwner(AudioOwnerKind.live, leavingKey));
        }
        state = _initial(volume: _volume);
        _queueAutoSwitchSync();
        ref.read(roomChatProvider.notifier).clear();
        ref.read(roomShieldCountProvider.notifier).reset();
        ref.read(roomSuperChatsProvider.notifier).clear();
        ref.read(roomChatNoticeProvider.notifier).clear();
      }),
    );
    await releasing;
  }

  /// Lands the viewer's current audio on a freshly attached engine; a line
  /// switch or recovery must not unmute or reset the volume.
  Future<void> _applyAudioPreferences(PlayerHandle handle) async {
    try {
      await handle.setVolume(_volume);
      await handle.setMute(muted: _muted || _globalMute);
    } on Object {
      // A preference the engine refused is not a playback failure.
    }
    // The bars read the state, not the field: echo what the engine now
    // plays at, so the slider's fill is the truth from the first frame —
    // the reset paths' zero would otherwise read as a silent room.
    if (identical(state.handle, handle)) state = _with();
  }

  /// Loops a replay's recording on [handle]: its end seeks back to zero and
  /// plays again, the kernel's own completion restart.
  Future<void> _loopReplay(PlayerHandle handle) async {
    try {
      await handle.setLoop(loop: true);
    } on Object {
      // A preference the engine refused is not a playback failure.
    }
  }

  /// The engine options this room keeps for every line, engine fallback and
  /// recovery: hardware decoding and the player proxy. The shader chain is
  /// applied on each handle separately.
  List<EngineOption> _storedEngineOptions() => playerStoredEngineOptions(
    hardwareDecoding: ref.read(playbackSettingsProvider).hardwareDecoding,
    tuning: ref.read(playerTuningProvider),
    proxy: ref.read(playerProxyProvider),
    preset: ref.read(modulePlayerPresetsProvider)[PlayerModuleScope.live],
  );

  /// Sends the engine configuration to a handle once: the decoder choice and
  /// the player proxy (mpv property writes, so they take effect on the
  /// running engine). A replacement handle gets all of them again; a saved
  /// proxy must route the very first request, not wait for a settings change.
  Future<void> _applyEnginePreferences(PlayerHandle handle) async {
    if (identical(_preparedHandle, handle)) return;
    _preparedHandle = handle;
    try {
      await handle.applyEngineOptions(_storedEngineOptions());
    } on Object {
      // A preference the engine refused is not a playback failure.
    }
  }

  /// Applies a changed tuning/proxy choice to the running engine. A video
  /// or audio output change needs a new render context, so the engine is
  /// rebuilt after the options are recorded; everything else applies live.
  Future<void> _applyTuning(PlayerHandle handle, PlayerTuning? previous, PlayerTuning next) async {
    try {
      final settings = ref.read(playbackSettingsProvider);
      final options = playerTuningOptions(
        tuning: next,
        hardwareDecoding: settings.hardwareDecoding,
        proxy: ref.read(playerProxyProvider),
        preset: ref.read(modulePlayerPresetsProvider)[PlayerModuleScope.live],
      );
      if (previous != null) options.addAll(playerPresetTransitionOptions(previous, next));
      await handle.applyEngineOptions(options);
      if (previous != null && playerOutputChanged(previous, next)) {
        await handle.rebuildEngine(reason: 'video output settings changed');
      }
    } on Object {
      // A preference the engine refused is not a playback failure.
    }
  }

  /// The flying danmaku pipeline the page draws with (the flame widget's
  /// controller); null until the room's danmaku session opened.
  BarrageController? barrage() => _pipeline?.barrage;

  // The danmaku column is read-only: the aggregate app holds no platform
  // logins, so there is no send path to a room's chat. The site packages
  // keep their sending capability as library surface; the room never asks.

  /// Disconnects the room's site danmaku while the app is in the background;
  /// the session stays reusable and [resumeDanmakuConnection] reconnects it.
  Future<void> pauseDanmakuConnection() async {
    final session = _danmaku;
    if (session == null) return;
    try {
      await session.disconnect();
    } on Object {
      // A connection that is already gone needs no pause.
    }
  }

  /// Reconnects the session paused by [pauseDanmakuConnection].
  Future<void> resumeDanmakuConnection() async {
    final session = _danmaku;
    if (session == null) return;
    try {
      await session.connect();
    } on Object catch (error) {
      // The next room open retries; background return is not a failure path
      // — but a pattern of these means the danmaku is permanently broken.
      // The column says so too: the viewer who comes back reads the failure
      // row with its retry, not a chat that pretends to be alive.
      appLog.forCategory('room.chat').warning('background danmaku reconnect failed', fields: {'error': '$error'});
      _setChat(RoomChatStatus.failed, error: networkFailureText(error));
    }
  }

  /// Starts or stops the room's recording; answers the engine's reason when
  /// the action failed, null on success.
  Future<String?> toggleRecording({String? qualityLabel}) async {
    final id = _recordingId;
    final room = state.room;
    if (id == null || room == null) return 'no room';
    final engine = ref.read(recorderEngineProvider);
    if (engine.isRecording(id)) return await engine.stop(id);
    final line = state.lines.isEmpty ? null : state.lines[state.lineIndex.clamp(0, state.lines.length - 1)];
    if (line == null) return 'the room has no line to record';
    final capability = _playbackCapabilityOf(room);
    final recordSettings = ref.read(recordingSettingsProvider);
    final existing = ref.read(recordingTasksProvider).tasks.where((item) => item.id == id).firstOrNull;
    final explicit = qualityLabel?.trim() ?? '';
    final savedQuality = existing?.quality.trim() ?? '';
    final wanted = explicit.isNotEmpty
        ? explicit
        : savedQuality.isNotEmpty
        ? savedQuality
        : recordSettings.defaultQuality;
    LivePlayQuality? recordQuality;
    var recordLine = line;
    // Read before the await below: the quality ask can wait on the network,
    // and a room left while it runs must not read a disposed ref.
    final danmaku = ref.read(sitesProvider).getById(room.ref.platform)?.capability<LiveDanmakuProvider>();
    // Same window: the fallback quality label below names the room's current
    // one, captured here so the lines ask leaving the room cannot read state.
    final liveQualityLabel = state.quality?.label;
    if (wanted.isNotEmpty && state.qualities.isNotEmpty) {
      final needle = wanted.toLowerCase();
      for (final quality in state.qualities) {
        if (quality.label.trim().toLowerCase() == needle) {
          recordQuality = quality;
          break;
        }
      }
      if (recordQuality == null) {
        for (final quality in state.qualities) {
          final label = quality.label.trim().toLowerCase();
          if (label.contains(needle) || needle.contains(label)) {
            recordQuality = quality;
            break;
          }
        }
      }
      if (recordQuality != null && recordQuality.label != state.quality?.label && capability != null) {
        final answer = await capability.getLines(room: room, quality: recordQuality);
        answer.match(
          (error) => appLog
              .forCategory('recorder')
              .warning(
                'recording quality lines failed',
                fields: {'site': room.ref.platform, 'room': room.ref.roomId, 'quality': recordQuality?.label},
              ),
          (lines) {
            if (lines.isNotEmpty) recordLine = lines.first;
          },
        );
      }
    }
    final chosenQuality = recordQuality?.label ?? (explicit.isNotEmpty ? explicit : liveQualityLabel ?? wanted);
    final task = RecordingTask(
      id: id,
      platform: room.ref.platform,
      roomId: room.ref.roomId,
      roomTitle: room.content.title,
      quality: chosenQuality,
      anchorName: (room.anchor?.name ?? '').trim(),
      anchorAvatarUrl: (room.anchor?.avatarUrl ?? '').trim(),
      coverUrl: room.content.coverUrl.trim(),
      checkSeconds: recordSettings.schedule.liveCheckSeconds,
      checkBackoff: recordSettings.schedule.checkBackoffEnabled,
      maxCheckSeconds: recordSettings.schedule.maxCheckSeconds,
      state: RecordingTaskState.stopped,
      startedAt: DateTime.now().toUtc(),
    );
    // The engine re-mints the room's address itself when the take drops, so the
    // recording does not depend on this page still holding the room.
    return await engine.start(task, recordLine, room: room, danmaku: danmaku, allowCreate: true);
  }

  /// Follows or unfollows the room. Answers whether the write landed: a
  /// store that never opened no-ops with a false, and the follow faces'
  /// shared door turns that false into the failure word.
  Future<bool> toggleFollow() async {
    final room = state.room;
    if (room == null) return false;
    final key = room.ref.identityKey;
    final follows = ref.read(followsProvider.notifier);
    final ok = _followed ? await follows.remove(key) : await follows.add(room);
    // The follow state lives in another controller; wake a rebuild. A room
    // left mid-toggle must not write a closed notifier.
    if (ref.mounted) state = _with();
    return ok;
  }

  /// The quality a room opens on: the viewer's preferred tier at an exact
  /// label, or the nearest tier by position when the site spells them
  /// differently (the reference's ratio).
  LivePlayQuality? _pickQuality(List<LivePlayQuality> qualities) {
    if (qualities.isEmpty) return null;
    final settings = ref.read(playbackSettingsProvider);
    final cellular = ref.read(networkTypeProvider).usesCellular;
    final index = preferredQualityIndex(
      qualities.map((quality) => quality.label),
      cellular ? settings.preferredQualityCellular : settings.preferredQuality,
    );
    return qualities[index];
  }

  /// The lines to play, with the tier the platform says it served when it
  /// says so.
  ///
  /// A site that can confirm its answer is asked for the plan rather than the
  /// bare line list, because the ask and the answer differ: an anonymous
  /// request is quietly downgraded on several platforms, and a room naming
  /// "1080P" over a 720P picture is a lie the viewer can only catch by
  /// squinting. A plan that cannot be read falls back to the plain line read —
  /// what the room did before a platform could confirm anything — so the
  /// confirmation never costs the stream its only route to a URL. The
  /// fallback is spent once per room open (see [_linesFallbackSpent]): a
  /// second failed plan inside the same open surfaces the plan's error rather
  /// than stacking another full read in front of the picture, and the
  /// playback's own recovery keeps its read — that one runs after a failure,
  /// not before the stream has started.
  Future<({List<LivePlayLine> lines, LivePlayQuality? served, LiveSiteError? error})> _resolveLines(
    LivePlaybackProvider capability,
    LiveRoom room,
  ) async {
    final asked = _wantedQuality;
    if (asked != null) {
      if (capability case final LivePlaybackPlanResolver resolver) {
        final plan = await resolver.resolvePlan(room: room, quality: asked);
        LiveSiteError? planError;
        final read = plan.match<({List<LivePlayLine> lines, LivePlayQuality? served})?>(
          (error) {
            planError = error;
            return null;
          },
          (value) => (
            lines: value.lines.toList(growable: false),
            served: resolveServedPlayQuality(plan: value, qualities: state.qualities, requested: asked),
          ),
        );
        if (read != null) return (lines: read.lines, served: read.served, error: null);
        // The confirmed plan could not be read, and this open has already
        // spent its fallback: hand the plan's own error back — the room
        // surfaces it and the viewer's retry reaches the recovery, whose
        // reads are not bounded.
        if (_linesFallbackSpent) return (lines: const <LivePlayLine>[], served: null, error: planError);
        _linesFallbackSpent = true;
      }
    }
    final plain = await capability.getLines(room: room, quality: asked);
    return await plain.match(
      (error) => (lines: const <LivePlayLine>[], served: null, error: error),
      (lines) => (lines: lines, served: null, error: null),
    );
  }

  /// Starts the ingest the site's runtime info asks for (Bigo's per-segment
  /// XOR), and answers the lines the player should open. A site without an
  /// ingest need gets its lines back unchanged.
  Future<List<LivePlayLine>> _ingested(
    LiveRoom room,
    List<LivePlayLine> lines, {
    required bool Function() isCurrent,
  }) async {
    final site = ref.read(sitesProvider).getById(room.ref.platform);
    if (site == null || site.runtimeInfo.ingest == null || lines.isEmpty) return lines;
    final session = await startLiveIngest(
      proxyRoute: () => ref.read(appProxyRouteProvider),
      site: site,
      line: lines.first,
    );
    if (session == null) return lines;
    if (!isCurrent()) {
      await session.close();
      return lines;
    }
    final previous = _ingest;
    _ingest = session;
    unawaited(previous?.close() ?? Future<void>.value());
    return [ingestedLine(lines.first, session.inputUri), ...lines.skip(1)];
  }

  /// Names the tier that is actually playing.
  ///
  /// A served tier the list already holds is simply selected; one the list
  /// never offered takes the asked entry's place, so the picker keeps one
  /// entry per ask instead of growing a tier the viewer cannot ask for again.
  void _showServedQuality(LivePlayQuality served) {
    final asked = _wantedQuality;
    if (asked == null) return;
    final at = state.qualities.indexWhere((quality) => isSamePlayTier(quality, asked));
    if (at < 0) return;
    final current = state.qualities[at];
    if (isSamePlayTier(current, served)) return;
    final qualities = [...state.qualities]..[at] = served;
    _wantedQuality = served;
    state = _with(clearError: true, qualities: List<LivePlayQuality>.unmodifiable(qualities), quality: served);
  }

  /// The room's controller: the parked one when the engine still matches,
  /// otherwise a new session. Its recovery callbacks follow whichever room
  /// is playing, because a parked session is reused by another room.
  LivePlaybackController _openSession(LivePlaybackProvider capability, LiveRoom room) {
    final backendId = ref.read(playerKernelBackendProvider).id;
    final session =
        _standby?.take(backendId: backendId) ??
        RoomPlaybackSession(kernel: ref.read(playerKernelProvider), backendId: backendId);
    _session = session
      ..lineResolver = () => capability
          .getLines(room: room, quality: _wantedQuality)
          .then((answer) => answer.fold((_) => const <LivePlayLine>[], (fresh) => fresh))
          .then((fresh) => _ingested(room, fresh, isCurrent: () => ref.mounted && identical(session, _session)));
    return session.playback;
  }

  /// Stops a leaving room's playback and, unless the viewer asked for a hard
  /// stop, leaves the stopped session for the next room.
  Future<void> _park(RoomPlaybackSession session) async {
    try {
      await session.playback.close();
    } on Object {
      await session.dispose();
      return;
    }
    final standby = _standby;
    if (standby == null) {
      await session.dispose();
      return;
    }
    standby.keep(session);
  }

  /// Re-reads the plan and (re)starts playback from its first line.
  ///
  /// Answers whether the sweep landed for the room it belongs to: `false`
  /// says a failure was observed into the record while current — the caller
  /// that moved a chip optimistically before the ask (a quality switch) must
  /// then put it back, because the stream it describes kept playing.
  Future<bool> _startPlayback(
    LivePlaybackProvider capability,
    LiveRoom room, {
    bool keepPlayingWhenUnchanged = false,
  }) async {
    final epoch = _openEpoch;
    final planEpoch = ++_playbackPlanEpoch;
    bool isCurrent() => ref.mounted && epoch == _openEpoch && planEpoch == _playbackPlanEpoch;
    final ({List<LivePlayLine> lines, LivePlayQuality? served, LiveSiteError? error}) resolved;
    try {
      resolved = await _resolveLines(capability, room);
    } on Object catch (error) {
      // The plan read mostly answers through `error`, but a resolve that
      // bypasses the Result (the same createSession family the file guards
      // elsewhere) would otherwise ride the open's `unawaited` into the
      // zone with no observation at all.
      appLog
          .forCategory('room.player')
          .warning(
            'plan read threw',
            fields: {
              'site': room.ref.platform,
              'room': room.ref.roomId,
              'quality': _wantedQuality?.label,
              'committed': state.handle != null,
              'message': '$error',
            },
          );
      if (isCurrent()) {
        if (state.handle != null) {
          ref.read(roomHintProvider.notifier).show(networkFailureText(error));
        } else {
          state = _with(error: networkFailureText(error));
        }
        _reportOpenTiming(failed: true);
        return false;
      }
      // A newer plan took the ask over: nothing was observed into the record
      // while current, so the caller's optimistic chip stays and the plan
      // that won owns the surface — the doc's word for `false`.
      return true;
    }
    if (resolved.error case final error?) {
      if (isCurrent()) {
        // A plan read that failed while a stream is already committed (a
        // quality switch, a lease rebuild) is not the room's verdict — the
        // stream it was serving keeps playing, and the engine's own recovery
        // owns what happens next.
        if (state.handle == null) _recordAutoSwitchVerdict(error);
        appLog
            .forCategory('room')
            .warning(
              'plan read failed',
              fields: {
                'site': room.ref.platform,
                'room': room.ref.roomId,
                'quality': _wantedQuality?.label,
                'committed': state.handle != null,
                'message': error.message,
              },
            );
        if (state.handle != null) {
          // A quality switch failing over a still-playing stream is a
          // hint, not a verdict: the picture stays (the comment above is
          // the method's own contract), and a full-screen mask with a
          // retry would cover a working stream to say the switch failed.
          ref.read(roomHintProvider.notifier).show(error.message);
        } else {
          state = _with(error: error.message);
        }
        _reportOpenTiming(failed: true);
        return false;
      }
      // Same superseded word as the thrown read above: the plan that won
      // owns the surface, so the caller's chip stays.
      return true;
    }
    if (!isCurrent()) return true;
    final resolvedLines = resolved.lines;
    if (resolvedLines.isEmpty) {
      // The ask succeeded and the platform still offers nothing to play: its
      // own verdict that the room has no stream to serve right now.
      if (state.handle == null) {
        _autoSwitchUnavailable = true;
      }
      appLog
          .forCategory('room')
          .warning(
            'the platform served no lines',
            fields: {'site': room.ref.platform, 'room': room.ref.roomId, 'quality': _wantedQuality?.label},
          );
      state = _with(lines: const [], error: l10n.t.room.roomUnplayable);
      _reportOpenTiming(failed: true);
      return false;
    }
    // The platform's own word about what it served outranks the tier the room
    // asked for.
    if (resolved.served case final served?) _showServedQuality(served);
    final List<LivePlayLine> lines;
    try {
      lines = await _ingested(room, resolvedLines, isCurrent: isCurrent);
    } on Object catch (error, stack) {
      appLog
          .forCategory('room')
          .error(
            'ingest relay failed',
            fields: {'site': room.ref.platform, 'room': room.ref.roomId},
            error: error,
            stackTrace: stack,
          );
      if (isCurrent()) {
        state = _with(error: networkFailureText(error));
        _reportOpenTiming(failed: true);
        return false;
      }
      // Same superseded word as the two reads above: the plan that won owns
      // the surface, so the caller's chip stays.
      return true;
    }
    if (!isCurrent()) return true;
    // A tier the platform cannot serve comes back as the media already
    // loaded: Steam lists one quality per variant of its master and answers
    // every one with the master itself, because its variants carry no audio
    // of their own. Re-opening that would cost the viewer a re-buffer for a
    // label, so the ask stops here. Only a quality change may say this: a
    // lease rebuild asks for a fresh address and has to reach the engine
    // even when the platform answers with the old one.
    if (keepPlayingWhenUnchanged && state.playback.playing && isSamePlayPlan(state.lines, lines)) {
      // The media is unchanged, so the line the engine serves is unchanged
      // too: the optimistic reset to the first line goes back to the truth
      // (the served label above already moved for the same reason).
      state = _with(lineIndex: _playback?.sourceIndex ?? state.lineIndex);
      return true;
    }
    _openTiming?.markLines();
    state = _with(clearError: true, lines: lines);
    final playback = _playback ??= _openSession(capability, room);
    _states ??= playback.onStateChanged.listen(
      (playback_) {
        // An event dispatched as the module switch tears this notifier down
        // can still land between the teardown's cancel and the subscription
        // actually dropping (the same window the sibling streams guard):
        // writing a closed notifier throws.
        if (!ref.mounted) return;
        // A recovery that landed spends the open's failure verdict: the room
        // plays, so the follow-walking switch has nothing to act on — and the
        // wall's failed card has to go with it, not wait for some unrelated
        // write to sweep the error away.
        state = _with(playback: playback_, clearError: playback_.playing);
        // The room's hold on the sound follows its own playing state: starting
        // claims it (hushing the other kinds' holders), stopping lets go.
        _syncSoundHold(playing: playback_.playing);
        if (playback_.playing) {
          _autoSwitchUnavailable = false;
          _autoSwitchPlayerFailure = null;
        }
        // Keep the entry open until playback and a frame have both been
        // reported; either signal can arrive first on a reused or candidate
        // player, and `playing` alone does not prove a picture reached the view.
        if (playback_.playing && (_openTiming?.markPlaying() ?? false) && (_openTiming?.hasFirstFrame ?? false)) {
          _reportOpenTiming();
        }
      },
      onError: (Object _) {
        // A state stream that dies would freeze the transport row and the
        // sound hold on their last word for the rest of the room (the pip
        // mirror's rule).
      },
    );
    _failures ??= playback.onError.listen(
      (failure) {
        // Same tear-down window as the state stream above.
        if (!ref.mounted) return;
        // The engine's own reading of what died: a network-kind failure keeps
        // probing in the playback session and never reaches the scheduler.
        _autoSwitchPlayerFailure = failure;
        appLog
            .forCategory('room.player')
            .warning(
              'playback failure',
              fields: {
                'code': failure.code.name,
                'message': failure.message,
                'site': state.room?.ref.platform,
                'room': state.room?.ref.roomId,
                'line': state.lineIndex,
              },
            );
        state = _with(error: failure.message ?? failure.code.name);
        _reportOpenTiming(failed: true);
      },
      onError: (Object _) {
        // A failure stream that dies would retire the engine's own failure
        // voice for the rest of the room (the pip mirror's rule).
      },
    );
    _handles ??= playback.onHandleChanged.listen(
      (handle) {
        // Same tear-down window as the state stream above.
        if (!ref.mounted) return;
        // The close of a parked room re-emits the handle it released, and a
        // session reused by this room delivers it to this fresh subscription.
        // A released engine is not a picture: this open's staged or committed
        // player is.
        if (handle.disposed) return;
        _lastHandle = handle;
        // A committed stream is a new thing to watch: the visit's clock starts
        // over, whether the reload was the viewer's own hand (a line or a
        // quality) or the room's (a lease rebuild, a recovery).
        state = _with(
          handle: handle,
          player: handle,
          lineIndex: _playback?.sourceIndex ?? state.lineIndex,
          watchStartedAt: DateTime.now(),
          resetMediaAspectRatio: true,
        );
        _watchVideoSize(handle);
        _watchOpenSignals(handle, isCurrent: () => ref.mounted && identical(_playback, playback));
        // The player's pause and seek carry into the flying layer; the
        // viewer's current audio follows every engine, the decoder choice
        // goes to the first one.
        _pipeline?.bind(handle);
        unawaited(_applyAudioPreferences(handle));
        unawaited(_applyEnginePreferences(handle));
        // A replay's recording runs to its end and starts over: the live
        // pipeline reports no completed state of its own (a finished VOD would
        // sit frozen until the stall watchdog re-opened the line), so the loop
        // is what turns its end into a clean restart from zero.
        if (state.room?.broadcast.isRecord ?? false) unawaited(_loopReplay(handle));
        // The line the engine actually took may not be the one asked for;
        // its lease is the one that has to be watched.
        _armLeaseRenewal();
      },
      onError: (Object _) {
        // A handle stream that dies would leave the room's last engine
        // unwatched — no video size, no open signals, no recording loop
        // (the pip mirror's rule).
      },
    );
    // Marked before the wait: the adapter's opened event and this hand-off are
    // the two ends of the segment `opened` then splits.
    _openTiming?.markRequested();
    state = _with(pictureReady: false);
    // The surface mounts the sweep's own candidate before open, so the
    // connect/probe window paints into a texture that already has a view.
    // URI polling could pick an older handle carrying the same address;
    // identity and the open epoch come from the sweep instead.
    playback.onPlayerStaged = (handle) {
      if (!isCurrent() || handle.disposed || state.handle != null) return;
      if (identical(state.player, handle)) return;
      _watchOpenSignals(handle, isCurrent: isCurrent);
      state = _with(player: handle, pictureReady: false);
    };
    try {
      await playback.play(
        LiveSourceRequest(
          sources: roomSourcesOf(
            lines,
            title: room.content.title,
            artist: room.anchor?.name,
            artUri: room.content.coverUrl,
          ),
          title: room.content.title,
          allowEngineFallback: true,
          engineOptions: _storedEngineOptions(),
        ),
        preferredBackend: ref.read(playerKernelBackendProvider).id,
      );
    } on Object catch (error, stack) {
      // The kernel completes a staged open with its abandonment error when a
      // newer plan took the engine mid-open — the race's loser, not a verdict
      // about this room. Caught here so it lands in the log instead of
      // reaching the zone through the unawaited callers above.
      appLog
          .forCategory('room.player')
          .error(
            'play hand-off failed',
            fields: {
              'site': room.ref.platform,
              'room': room.ref.roomId,
              'quality': _wantedQuality?.label,
              'committed': state.handle != null,
            },
            error: error,
            stackTrace: stack,
          );
      if (isCurrent()) {
        // The same reading as the plan-read failure: over a committed stream
        // the failure is a hint, not a verdict; over nothing it is the room's
        // own error to show.
        if (state.handle != null) {
          ref.read(roomHintProvider.notifier).show(networkFailureText(error));
        } else {
          state = _with(error: networkFailureText(error));
        }
        _reportOpenTiming(failed: true);
        // The hand-off died before a new picture committed, so the caller's
        // optimistic chip describes a stream that never came: the same
        // restore word the plan failures answer with.
        return false;
      }
    }
    if (isCurrent()) _armLeaseRenewal();
    return true;
  }

  /// Re-reads the plan when the platform said its address must be rebuilt.
  ///
  /// A handful of platforms hand out a stream URL with a deadline and say the
  /// connection has to be rebuilt rather than resumed — chzzk, Douyu, FC2 and
  /// PandaLive among them, each through its own lease. Until now that notice
  /// went unread: the room kept playing until the address actually died and the
  /// engine's recovery asked for a fresh plan, which is a stall the platform had
  /// already announced. Re-opening at the lease's own moment turns that stall
  /// into a seam no one sees.
  ///
  /// Nothing else is armed, and that is deliberate. A stream that can resume —
  /// an FLV whose signature expires while the socket stays up — is left alone,
  /// because re-opening it on a timer manufactures exactly the gap this change
  /// exists to close.
  void _armLeaseRenewal() {
    _leaseRenewal?.cancel();
    _leaseRenewal = null;
    final room = state.room;
    final capability = _playbackCapabilityOf(room);
    if (room == null || capability == null) return;
    final lines = state.lines;
    if (lines.isEmpty) return;
    final index = state.lineIndex.clamp(0, lines.length - 1);
    final lease = lines[index].lease;
    if (lease == null || !lease.requiresReconnect) return;
    final epoch = _openEpoch;
    final wait = lease.refreshAt.difference(DateTime.now());
    // A lease already past — a late answer, a clock that moved — is re-read on
    // the next beat rather than looping here.
    final delay = wait < const Duration(seconds: 5) ? const Duration(seconds: 5) : wait;
    _leaseRenewal = Timer(delay, () {
      if (!ref.mounted || epoch != _openEpoch) return;
      unawaited(_startPlayback(capability, room));
    });
  }

  /// Feeds the stream's own shape to the presentation drivers.
  ///
  /// Both drivers read it as their window shape: Android's system PiP refuses
  /// to open without a video size at all, and the desktop compact window
  /// would fall back to a fixed landscape box, so a portrait stream would sit
  /// letterboxed inside the wrong rectangle and its remembered placement
  /// would be read from the landscape slot.
  void _watchVideoSize(PlayerHandle handle) {
    unawaited(_geometry?.cancel() ?? Future<void>.value());
    // The controller's state stream replays its current value to a new
    // listener, so a stream that already reported its size is fed at once.
    _geometry = handle.geometryController.state.listen(
      (geometry) {
        if (!ref.mounted || !identical(state.handle, handle)) return;
        final size = geometry.geometry.videoSize;
        if (size.width <= 0 || size.height <= 0) return;
        ref.read(fullscreenDriverProvider).onVideoSize(size.width, size.height);
        ref.read(pipDriverProvider).onVideoSize(size.width, size.height);
        final ratio = size.width / size.height;
        if (!ratio.isFinite || (state.mediaAspectRatio - ratio).abs() < 0.01) return;
        state = _with(mediaAspectRatio: ratio);
      },
      onError: (Object _) {
        // A geometry stream that dies would freeze the aspect ratio and the
        // fullscreen/PiP drivers on their last size for the rest of the
        // room (the pip mirror's rule).
      },
    );
  }

  /// The entry's input-opened and first-frame signals, observed from staging.
  ///
  /// On Windows the backend reports the decoded frame itself
  /// (`PlayerAdapterVideoFrameProgress`, the estimated-vf-fps heartbeat) — the
  /// truest mark, and the first choice. No other platform's adapter carries
  /// that event, so on those platforms the stream's first reported size is the
  /// nearest signal to a picture the engine gives. Whichever arrives first
  /// marks the stage, at the truthfulness its engine can deliver. Listening
  /// before open also catches signals a candidate produces before commit.
  void _watchOpenSignals(PlayerHandle handle, {required bool Function() isCurrent}) {
    unawaited(_openSignals?.cancel() ?? Future<void>.value());
    _openSignals = handle.adapterEvents.listen(
      (event) {
        // A failed candidate can still have events queued while the next one is
        // staged; only the surface's current handle may describe this picture.
        if (!isCurrent() || !identical(state.player, handle)) return;
        switch (event) {
          case PlayerAdapterOpened():
            _openTiming?.markOpened();
          case PlayerAdapterVideoFrameProgress() || PlayerAdapterVideoSizeChanged():
            final firstFrame = _openTiming?.markFirstFrame() ?? false;
            if (!state.pictureReady) state = _with(clearError: true, pictureReady: true);
            if (firstFrame && (_openTiming?.hasPlaying ?? false)) {
              _reportOpenTiming();
            }
        }
      },
      onError: (Object _) {
        // An event stream that dies would leave pictureReady false for good
        // and strand the room's open timing at incomplete (the pip mirror's
        // rule).
      },
    );
  }

  Future<void> _openDanmaku(LiveDanmakuProvider provider, LiveRoom room) async {
    // One open at a time. A same-frame double press (or Enter repeat) would
    // race two createSession calls over one epoch: the loser's catch —
    // gated only on the epoch it shares with the winner — can stamp failed
    // over the winner's connected and arm a retry that later tears the
    // working session down. The in-flight open owns the chat; a manual
    // retry supersedes it through retryChat's own epoch bump.
    if (_danmakuOpeningEpoch != null) return;
    // This open is the newest word on the chat: an automatic retry still
    // waiting its beat must not fire underneath a manual retry (or a login
    // reopen) that just connected — it would tear the working session down
    // and reconnect for nothing.
    _chatRetry?.cancel();
    _chatRetry = null;
    final epoch = _danmakuEpoch;
    _danmakuOpeningEpoch = epoch;
    _setChat(RoomChatStatus.connecting);
    try {
      final sessionAnswer = await provider.createSession(room: room);
      await sessionAnswer.match((error) async {
        // A chat connection that will not open is not a room that will not
        // open: the picture stays on screen and only a hint says what is
        // missing (an error field would replace it).
        if (!_danmakuCurrent(epoch, room)) return;
        // The hint still fires (it is the room's own voice about what is
        // missing), and the standing outlives it: the column keeps saying so
        // with a way to try again after the hint has gone.
        _setChat(RoomChatStatus.failed, error: error.message);
        // A refused login names its own answer; the platform's diagnostic
        // sentence belongs in the column (the standing above), not in the
        // hint — a viewer cannot read a raw endpoint, so the hint stays
        // with the fact and the way it leaves them unaffected.
        ref
            .read(roomHintProvider.notifier)
            .show(error.cookieSuspect ? l10n.t.room.chatCookieExpired : l10n.t.room.danmakuConnectFailedToast);
        _armChatRetry(error, provider, room);
      }, (session) => _installDanmaku(session, room, epoch: epoch));
    } on Object catch (error) {
      // A throw past the Result arms (a transport or store blowing up under
      // createSession) must not leave the column stuck on "connecting" —
      // it says failed and arms the same retry the refused logins take.
      // The sentence is the shared failure text: a raw toString is a log
      // line, not a column row (the background reconnect's rule).
      if (_danmakuCurrent(epoch, room)) {
        _setChat(RoomChatStatus.failed, error: networkFailureText(error));
        _armChatRetry(error, provider, room);
      }
    } finally {
      // Only this open's own marker: a room switch already put its open there.
      if (_danmakuOpeningEpoch == epoch) _danmakuOpeningEpoch = null;
    }
  }

  /// Opens a chat the platform refused *for now* again by itself.
  ///
  /// A blip on the way to the danmaku credentials used to leave the column on
  /// its failure state until the viewer noticed the 重试 button — for a socket
  /// that failed for two seconds, that is a room with no chat for the rest of
  /// the visit. The platform's own classification decides: a transient answer
  /// (a transport failure, a throttle) is worth another attempt after the wait
  /// it asked for, and anything else — no such room, no such capability, a body
  /// that broke the spec — is not, because retrying those only spends the quota
  /// the next real request needs.
  ///
  /// Bounded, so a platform that says "transient" forever does not get an
  /// unlimited number of tries; past the bound the button is the only way back,
  /// which is where a viewer who has been waiting expects to find it.
  void _armChatRetry(Object error, LiveDanmakuProvider provider, LiveRoom room) {
    // A thrown error (no site verdict attached) counts as transient: it is
    // a transport or a store misbehaving, not the site refusing the room.
    final transient = error is! LiveSiteError || error.isTransient;
    if (!transient || _chatAttempts >= _kChatTransientRetries) return;
    _chatAttempts++;
    // A throttle without a named wait is given more room than a socket that
    // blinked: the first says the site wants quiet, the second says nothing.
    final wait = error is LiveSiteError
        ? error.retryAfter ??
              (error is LiveSiteRateLimitError ? const Duration(seconds: 15) : Duration(seconds: 2 * _chatAttempts))
        : Duration(seconds: 2 * _chatAttempts);
    final epoch = _danmakuEpoch;
    _chatRetry?.cancel();
    _chatRetry = Timer(wait, () {
      // A newer open (a login change, another room) owns the chat now.
      if (!ref.mounted || epoch != _danmakuEpoch) return;
      if (state.room?.ref != room.ref) return;
      unawaited(_openDanmaku(provider, room));
    });
  }

  /// The viewer's login for [siteId] changed while this room is showing: the
  /// room re-reads its danmaku credentials over the new login and connects
  /// again, so the names come as the account sees them. Only the room's own
  /// platform answers, and only while its chat is open or being opened — an
  /// offline room, a closed page or another platform's change leave it alone.
  Future<void> _onLoginChanged(String siteId) async {
    if (!ref.mounted) return;
    final room = state.room;
    if (room == null || room.ref.platform != siteId) return;
    if (_pipeline == null && _danmakuOpeningEpoch == null) return;
    final provider = _danmakuCapabilityOf(siteId);
    if (provider == null) return;
    await _reopenDanmaku(room, provider);
  }

  /// The room's danmaku over the login the site now carries: a fresh session
  /// is read (the platform hands out its danmaku credentials to the request,
  /// which is what a new login changes) and connected before the running one
  /// leaves, so a credential the platform refuses costs the viewer nothing —
  /// the old chat stays up rather than a gap where a reconnect failed.
  Future<void> _reopenDanmaku(LiveRoom room, LiveDanmakuProvider provider) async {
    final epoch = ++_danmakuEpoch;
    // A createSession that throws (rather than answering a refused login)
    // keeps the old session: the reconnect gives up, the chat stays up.
    LiveDanmakuSession? session;
    try {
      final answer = await provider.createSession(room: room);
      session = answer.match<LiveDanmakuSession?>((error) {
        // The old chat is still up at this point, so the room does not
        // lose its voice; but the new credentials were refused, and the
        // column must say that rather than go quiet on a stale connection.
        appLog
            .forCategory('room.chat')
            .warning(
              'danmaku reconnect refused',
              fields: {'site': room.ref.platform, 'room': room.ref.roomId, 'message': error.message},
            );
        if (_danmakuCurrent(epoch, room)) _setChat(RoomChatStatus.failed, error: error.message);
        return null;
      }, (created) => created);
    } on Object catch (error) {
      appLog
          .forCategory('room.chat')
          .warning(
            'danmaku reconnect threw',
            fields: {'site': room.ref.platform, 'room': room.ref.roomId, 'error': '$error'},
          );
      if (_danmakuCurrent(epoch, room)) _setChat(RoomChatStatus.failed, error: networkFailureText(error));
      return;
    }
    if (session == null) return;
    if (!_danmakuCurrent(epoch, room)) {
      unawaited(session.dispose());
      return;
    }
    try {
      await _installDanmaku(session, room, epoch: epoch);
    } on Object catch (error) {
      // The install already retired the old session, so a pipeline start
      // that throws here would otherwise leave the column saying connected
      // over a dead socket with no retry armed — the same word the open
      // path's catch says.
      appLog
          .forCategory('room.chat')
          .warning('danmaku reconnect install threw', fields: {'site': room.ref.platform, 'error': '$error'});
      if (_danmakuCurrent(epoch, room)) _setChat(RoomChatStatus.failed, error: networkFailureText(error));
    }
  }

  /// Installs [session] as the room's danmaku: retire whatever session and
  /// pipeline the room held, and start the pipeline beside the new one. The
  /// platforms' `createSession` already connected it — connecting again would
  /// tear the socket down and re-handshake, and a session that rotates its
  /// edges (douyin, bilibili) would land on another host and drop what the
  /// first connection already received. The player is not touched — only the
  /// pipeline's own binding to the handle is remade, so pause and seek keep
  /// carrying into the flying layer.
  /// Every await checks [_danmakuCurrent], so a room that closed or moved on
  /// mid-flight installs nothing.
  Future<void> _installDanmaku(LiveDanmakuSession session, LiveRoom room, {required int epoch}) async {
    if (!_danmakuCurrent(epoch, room)) {
      unawaited(session.dispose());
      return;
    }
    await _closeDanmaku();
    if (!_danmakuCurrent(epoch, room)) {
      unawaited(session.dispose());
      return;
    }
    _danmaku = session;
    // The chat's handshake is over: it runs beside the picture, but its wait
    // is the number a viewer most often reads as "the room is slow".
    _openTiming?.markChat();
    // The name and cookie hints are per connection: a masked run before a
    // login change must not silence the one after it.
    _maskedChats = 0;
    _namedChats = 0;
    _nameHintShown = false;
    // The next connection either shows full names — in which case the notice
    // was about a login that has since been fixed — or re-raises it once the
    // masked run is long enough. Either way an old one must not stay up.
    if (ref.mounted) ref.read(roomChatNoticeProvider.notifier).clear();
    // A chat that got in spends its retries again from zero.
    _chatAttempts = 0;
    // The pipeline (the flying layer over the site session) starts with
    // the session: the bridge settles the controller, every site message
    // runs the pipeline's shield policy and filters, and what passes
    // flies and lands in the chat list at once.
    final pipeline = RoomDanmakuPipeline(
      ref.read(roomChatProvider.notifier).add,
      // The chat list's own gift filters, the settings rows' live reads: a
      // flip applies to the next gift without reopening the room.
      showChatGifts: () => ref.read(chatShowGiftsProvider),
      chatGiftsAboveTier: () => ref.read(chatGiftsAboveTierProvider),
      showFlyGifts: () => ref.read(danmakuShowGiftsProvider),
      streamer: () => room.anchor?.name ?? '',
      shield: ref.read(shieldRulesProvider),
      filter: ref.read(danmakuFilterProvider),
      repeat: ref.read(danmakuRepeatProvider),
      showFixedTop: () => ref.read(danmakuFixedTopProvider),
      showFixedBottom: () => ref.read(danmakuFixedBottomProvider),
      onShielded: _countShielded,
    );
    _pipeline = pipeline;
    await pipeline.start(platform: room.ref.platform, roomId: room.ref.roomId);
    if (!_danmakuCurrent(epoch, room)) {
      // This install lost. What it opened leaves only while the room still
      // holds it: whoever took the fields — a newer install or the room's
      // own teardown — has already retired and disposed these very objects,
      // and closing the fields here would cut the newer install's working
      // chat down and leave the column saying connected over a dead socket.
      final ours = identical(_pipeline, pipeline) && identical(_danmaku, session);
      if (identical(_pipeline, pipeline)) _pipeline = null;
      if (identical(_danmaku, session)) _danmaku = null;
      if (ours) {
        await pipeline.dispose();
        try {
          await session.disconnect();
        } on Object {
          // A connection that is already gone needs no goodbye.
        }
        await session.dispose();
      }
      return;
    }
    // The epoch check cannot see a same-epoch double open, so the fields are
    // gated on identity here, like the lost-install branch above: a sibling
    // open that took them left this session retired, and subscribing to it
    // would hang the column on a dead socket and orphan the winner's
    // subscription.
    if (!identical(_pipeline, pipeline) || !identical(_danmaku, session)) {
      await pipeline.dispose();
      try {
        await session.disconnect();
      } on Object {
        // A connection that is already gone needs no goodbye.
      }
      await session.dispose();
      return;
    }
    _chat = session.events.listen(
      _onSiteMessage,
      onDone: () => _onChatClosed(from: session),
      onError: (Object _) {
        // A message stream that dies would leave the column saying connected
        // over a socket nobody reads (the pip mirror's rule); the session's
        // own state stream is the voice that names what happened.
      },
    );
    if (session case final DanmakuSessionBase sessionBase) {
      _chatStates = sessionBase.states.listen(
        (event) => _onChatState(event, from: sessionBase),
        onError: (Object _) {
          // A state stream that dies would freeze the column's connection
          // word on its last event for the rest of the room (the pip
          // mirror's rule).
        },
      );
    }
    _setChat(RoomChatStatus.connected);
    final handle = state.handle;
    if (handle != null) pipeline.bind(handle);
    // The page reads the pipeline's barrage engine through the notifier;
    // this rebuild is what picks it up the moment it exists.
    state = _with();
  }

  /// Publishes the chat's standing to the column. A refused chat leaves the
  /// picture alone, so this is the only place that knows it happened.
  void _setChat(RoomChatStatus status, {String? error}) {
    if (!ref.mounted) return;
    state = _with(chat: (status: status, error: error));
  }

  /// The site session's own account of the connection (the base sessions
  /// carry the state stream): a joined connection back after a break goes
  /// to connected without the viewer's hand, a recovering one shows the
  /// column's connecting spinner, and a spent budget names its reason in
  /// the failure row. The room's own teardown cancels the subscription
  /// before it closes the session, so a replaced session's voice — the
  /// [from] check — cannot reach here.
  void _onChatState(DanmakuStateEvent event, {required DanmakuSessionBase from}) {
    if (!ref.mounted || !identical(_danmaku, from)) return;
    switch (event) {
      case DanmakuJoined():
        _setChat(RoomChatStatus.connected);
      case DanmakuReconnecting(:final reason):
        appLog.forCategory('room.chat').info('danmaku reconnecting', fields: {'reason': reason});
        _setChat(RoomChatStatus.connecting);
      case DanmakuExhausted(:final reason):
        appLog.forCategory('room.chat').warning('danmaku reconnect budget exhausted', fields: {'reason': reason});
        _setChat(RoomChatStatus.failed, error: reason);
      case DanmakuConnecting() || DanmakuHandshakeDone():
        break; // the open path owns these two
    }
  }

  /// The events stream closed by itself: a session that ended on its own
  /// (its reconnect budget spent, or a transport the platform gave up on)
  /// leaves the column saying so, not connected. The room's own teardown
  /// cancels the subscription before it closes the session, so this never
  /// fires for a room the viewer left.
  void _onChatClosed({required LiveDanmakuSession from}) {
    if (!ref.mounted || !identical(_danmaku, from)) return;
    appLog.forCategory('room.chat').info('danmaku session closed by itself');
    _setChat(RoomChatStatus.failed, error: l10n.t.room.chatClosed);
  }

  /// Tries the chat's handshake again over the room's own platform: a network
  /// that was down when the room opened, or credentials the platform just
  /// started to accept. The picture is not touched.
  Future<void> retryChat() async {
    final room = state.room;
    if (room == null) return;
    final provider = _danmakuCapabilityOf(room.ref.platform);
    if (provider == null) {
      _setChat(RoomChatStatus.unsupported);
      return;
    }
    // The manual word is the newest one: the epoch bump gates every write
    // of an open still in flight (its install's first gate disposes the
    // session it finally created), and clearing its marker lets this open
    // take the latch — an open that stopped answering cannot wedge the
    // retry door shut.
    _danmakuEpoch++;
    _danmakuOpeningEpoch = null;
    await _openDanmaku(provider, room);
  }

  /// Whether the danmaku open of [epoch] still owns the page: the provider is
  /// alive (a room being disposed is not reconnected), no newer open started,
  /// and [room] is still the room being watched.
  bool _danmakuCurrent(int epoch, LiveRoom room) =>
      ref.mounted && epoch == _danmakuEpoch && state.room?.ref == room.ref;

  /// Retires the room's danmaku session and pipeline only: the playback, its
  /// handle and the recorder keep running exactly as they were.
  Future<void> _closeDanmaku() async {
    unawaited(_chatStates?.cancel() ?? Future<void>.value());
    _chatStates = null;
    unawaited(_chat?.cancel() ?? Future<void>.value());
    _chat = null;
    final pipeline = _pipeline;
    final session = _danmaku;
    _pipeline = null;
    _danmaku = null;
    if (pipeline != null) await pipeline.dispose();
    if (session == null) return;
    try {
      await session.disconnect();
    } on Object {
      // A connection that is already gone needs no goodbye.
    }
    await session.dispose();
  }

  /// The room's platform's danmaku capability, or null when it has none.
  LiveDanmakuProvider? _danmakuCapabilityOf(String siteId) =>
      ref.read(sitesProvider).getById(siteId)?.capability<LiveDanmakuProvider>();

  /// Whether two snapshots of a platform account are the same login: the
  /// credential object has no value equality of its own, and the pane
  /// republishes its whole map on every store event, so the room compares
  /// what a danmaku connection actually depends on.
  bool _sameCredential(LiveCredential? before, LiveCredential? after) {
    if (identical(before, after)) return true;
    if (before == null || after == null) return false;
    if (before.siteId != after.siteId ||
        before.userId != after.userId ||
        before.nickname != after.nickname ||
        before.avatar != after.avatar ||
        before.expiry != after.expiry ||
        before.cookies.length != after.cookies.length) {
      return false;
    }
    for (final entry in before.cookies.entries) {
      if (after.cookies[entry.key] != entry.value) return false;
    }
    return true;
  }

  /// One site message: the content blocks (纯表情 / 超长, the reference's
  /// 屏蔽页), then the super chat board and the pipeline. The viewer's
  /// shield (keywords, users) runs inside the pipeline as media_core's own
  /// policy slot, ahead of the duplicate and similarity filters — so a
  /// shielded viewer's paid super chat still reaches the board.
  void _onSiteMessage(LiveMessage message) {
    // A buffered event still in flight when the teardown's cancels ran must
    // not write a released notifier — the same gate `_retract` keeps.
    if (!ref.mounted) return;
    if (message.type == LiveMessageType.chat) _trackBilibiliNames(message);
    // A retraction says nothing, so it leaves before the pipeline: the shape
    // check would drop an empty line, the text filters have nothing to judge,
    // and what it names is already on screen. It is an instruction about the
    // earlier messages, and both surfaces act on it.
    if (message.type == LiveMessageType.retraction) {
      if (message.payload case final LiveRetraction target) _retract(target);
      return;
    }
    // A figure is nobody's sentence: it describes the room, and it arrives
    // through the chat because that is where the platform sends it.
    if (message.type == LiveMessageType.audienceUpdate) {
      if (message.payload case final LiveAudienceUpdate update) _applyAudience(update);
      return;
    }
    if (_shapeBlocked(message) || _attributesBlocked(message)) {
      _countShielded();
      return;
    }
    _collectSuperChat(message);
    _pipeline?.accept(message);
  }

  /// Applies a platform retraction: the list drops the lines it names, and the
  /// flying layer drops them too, queued or mid-flight.
  void _retract(LiveRetraction target) {
    if (!ref.mounted) return;
    ref.read(roomChatProvider.notifier).retract(target);
    _pipeline?.retract(target);
  }

  /// Puts one realtime figure onto the room, so the bar's count and the
  /// details page follow the stream instead of waiting for the page's own
  /// re-read: a dozen platforms carry the number inside the chat (Bilibili's
  /// heartbeat and `WATCHED_CHANGE`, Douyin's, AcFun's, Bigo's, FC2's, Baidu's
  /// viewer frames), and nothing here read them - a room that gained ten
  /// thousand viewers while it was open still said what it said on entry.
  ///
  /// A figure equal to the one on screen changes nothing: these arrive every
  /// few seconds, and replacing the room each time would redraw the page for a
  /// number that did not move.
  void _applyAudience(LiveAudienceUpdate update) {
    final room = state.room;
    if (room == null) return;
    final before = room.audience;
    final after = switch (update.kind) {
      LiveAudienceSignalKind.onlineViewers => before.rebuild((b) => b.onlineViewers = update.value),
      LiveAudienceSignalKind.popularity => before.rebuild((b) => b.popularity = update.value),
      LiveAudienceSignalKind.totalViewers => before.rebuild((b) => b.totalViewers = update.value),
    };
    if (after == before) return;
    state = _with(room: room.rebuild((b) => b.audience = after.toBuilder()));
  }

  /// The notice a refused cookie earns: the standing bar over the column it
  /// concerns, with the way to renew it. The site reports each cookie once, so
  /// this is not a toast to count down — and the chat keeps running,
  /// anonymously, which is why the room does not fail.
  void _onCookieRefused(String siteId) {
    appLog.forCategory('room.account').warning('the site refused the stored cookie', fields: {'site': siteId});
    if (!ref.mounted) return;
    ref.read(roomChatNoticeProvider.notifier).show(siteId, l10n.t.room.cookieRefused);
  }

  /// B06: what Bilibili's names say about this connection. A guest's socket
  /// gets every nickname masked (`观***`), and a stored login that the platform
  /// no longer accepts looks exactly the same from here: [kRoomMaskedChatsForExpiredLogin]
  /// masked names with no full one among them. One hint per connection; the
  /// package's own mask test decides, nothing is guessed.
  void _trackBilibiliNames(LiveMessage message) {
    if (_nameHintShown || state.room?.ref.platform != SiteIds.bilibili) return;
    final name = message.sender?.userName.trim() ?? '';
    if (name.isEmpty) return;
    if (!BilibiliDanmakuProtocol.isMaskedName(name)) {
      // A full name answers the question: this connection sees names, so
      // there is nothing to tell.
      _namedChats++;
      return;
    }
    _maskedChats++;
    if (_maskedChats < kRoomMaskedChatsForExpiredLogin || _namedChats > 0) return;
    _nameHintShown = true;
    if (!ref.mounted) return;
    final signedIn = ref.read(accountsProvider).credentials[SiteIds.bilibili] != null;
    // Both readings end in the same place: a sign-in, or a cookie worth
    // pasting. The words differ because what the viewer has to do differs.
    final signedInText = l10n.t.room.bilibiliLoginExpired;
    final guestText = l10n.t.room.bilibiliGuestNames;
    ref.read(roomChatNoticeProvider.notifier).show(SiteIds.bilibili, signedIn ? signedInText : guestText);
  }

  /// Sends the paid messages to the board: the platform's own super chats
  /// and, while "上舰和开会员进醒目留言" is on, a card for a subscription
  /// gift, a subscription notice or a membership join.
  void _collectSuperChat(LiveMessage message) {
    final board = ref.read(roomSuperChatsProvider.notifier);
    if (message.type == LiveMessageType.superChat && message.payload is LiveSuperChatMessage) {
      board.add(message.payload! as LiveSuperChatMessage);
      return;
    }
    final card = membershipCard(message, platform: state.room?.ref.platform ?? '', now: DateTime.now());
    if (card != null) board.add(card);
  }

  /// Re-reads the platform's super chat board on the viewer's request (the
  /// page's retry); the cards that arrived live stay while it reads.
  Future<void> reloadSuperChats() async {
    final room = state.room;
    if (room != null) await _loadSuperChats(room);
  }

  Future<void> _loadSuperChats(LiveRoom room) async {
    final capability = ref.read(sitesProvider).getById(room.ref.platform)?.capability<LiveSuperChatFeed>();
    if (capability == null) return;
    final board = ref.read(roomSuperChatsProvider.notifier)..beginLoad();
    List<LiveSuperChatMessage>? loaded;
    try {
      final answer = await capability.getSuperChatMessages(room: room);
      loaded = answer.match<List<LiveSuperChatMessage>?>((error) {
        appLog
            .forCategory('room')
            .warning(
              'super chats read failed',
              fields: {'site': room.ref.platform, 'room': room.ref.roomId, 'message': error.message},
            );
        if (ref.mounted && state.room?.ref == room.ref) board.fail(error.message);
        return null;
      }, (messages) => messages);
    } on Object catch (error) {
      // A throw past the Result arms must not leave the board on beginLoad;
      // the column's own failure line covers it.
      appLog
          .forCategory('room')
          .warning('super chats read threw', fields: {'site': room.ref.platform, 'error': '$error'});
      if (ref.mounted && state.room?.ref == room.ref) board.fail(l10n.t.room.superChatFailed);
      return;
    }
    if (loaded == null) return;
    if (!ref.mounted || state.room?.ref != room.ref) return;
    board.addAll(loaded);
  }

  /// Whether the reference's content blocks drop [message]: emoticon-only
  /// and over-long, each behind its own switch, read per message so a
  /// change on the shield page bites the very next line. The viewer's own
  /// echo is never blocked.
  bool _shapeBlocked(LiveMessage message) => danmakuShapeBlockedByRules(message, ref.read(danmakuFilterProvider));

  /// The attribute blocks (the reference's 屏蔽页 c3): a grey line while the
  /// viewer asked for colour only, a sender under a level floor. The floors
  /// read the display strings the sites already hand over, parsed here — a
  /// level the site did not give never blocks.
  bool _attributesBlocked(LiveMessage message) =>
      danmakuAttributesBlockedByRules(message, ref.read(danmakuFilterProvider));

  /// One more line the viewer's shield hid, for 「本场已屏蔽 N 条」.
  void _countShielded() {
    if (!ref.mounted) return;
    ref.read(roomShieldCountProvider.notifier).add();
  }

  Future<void> _recordHistory(LiveRoom room) async {
    try {
      await ref.read(historyProvider.notifier).record(room);
    } on Object {
      // Best-effort persistence beside [_mergeFollowDetail]: a closed store
      // costs the record, not the viewing.
    }
  }

  /// A fresh detail also lands in the follow store: watching a room is the
  /// cheapest moment its card learns a new title, figure or broadcast
  /// state — the ask was already paid (the reference merges every detail
  /// into follows). A room not followed stays untouched.
  Future<void> _mergeFollowDetail(LiveRoom room) async {
    try {
      final repository = ref.read(followRepositoryProvider).value;
      if (repository == null || !repository.contains(room.ref.identityKey)) return;
      await repository.merge(room);
    } on Object {
      // The card merges on the next pass instead; the viewing is unaffected.
    }
  }

  LivePlaybackProvider? _playbackCapabilityOf(LiveRoom? room) {
    if (room == null) return null;
    return ref.read(sitesProvider).getById(room.ref.platform)?.capability<LivePlaybackProvider>();
  }

  /// The room's follow-walking scheduler, created on the first feed. The
  /// refresh seam is the room's own non-manual re-read: it merges what the
  /// platform now says about this room without touching a playing stream.
  AutoRoomSwitch get _autoSwitch => _autoRoomSwitch ??= AutoRoomSwitch(
    enabled: () => ref.read(autoRoomSwitchProvider),
    followsOf: () => ref.read(followsProvider).rooms,
    isFollowed: (candidate) =>
        ref.read(followsProvider).rooms.any((room) => room.ref.identityKey == candidate.ref.identityKey),
    lookupRoom: _lookupAutoSwitchCandidate,
    onSwitch: _onAutoRoomSwitched,
    maySwitch: () => ref.mounted && !_audioOnly,
    onRefresh: () => refreshRoom(manual: false),
    onExhausted: () {
      if (!ref.mounted) return;
      ref.read(roomHintProvider.notifier).show(l10n.t.room.autoRoomSwitchStopped);
    },
  );

  /// Reads the platform's current detail for a candidate; a failed or
  /// missing answer is null — an unconfirmed candidate is not a room to open.
  Future<LiveRoom?> _lookupAutoSwitchCandidate(LiveRoom candidate) async {
    final capability = ref.read(sitesProvider).getById(candidate.ref.platform)?.capability<LiveRoomProvider>();
    if (capability == null) return null;
    final answer = await capability.getRoom(candidate.ref.roomId);
    return answer.fold<LiveRoom?>((_) => null, (room) => room);
  }

  /// The scheduler found a live follow to take this room's place: the same
  /// in-place reopen the page's own room switch uses, with the confirmed
  /// detail as the card the page draws while the fresh open runs.
  void _onAutoRoomSwitched(LiveRoom next) {
    if (!ref.mounted) return;
    final name = next.anchor?.name.trim() ?? '';
    ref
        .read(roomHintProvider.notifier)
        .show(l10n.t.room.autoRoomSwitched(name: name.isNotEmpty ? name : next.content.title));
    unawaited(open(platform: next.ref.platform, roomId: next.ref.roomId, known: next, automatic: true));
  }

  /// Feeds the scheduler once per event turn: the state writes come in
  /// bursts, and the scheduler wants the room that settles out of them.
  void _queueAutoSwitchSync() {
    if (_autoSwitchSyncQueued) return;
    _autoSwitchSyncQueued = true;
    scheduleMicrotask(() {
      _autoSwitchSyncQueued = false;
      _syncAutoRoomSwitch();
    });
  }

  /// Hands the settled state to the scheduler: the room as it stands, the
  /// engine's own playback state, whether an open is still in flight, and
  /// the typed verdicts behind the error the page shows.
  void _syncAutoRoomSwitch() {
    final switcher = _autoRoomSwitch;
    if (switcher == null || !ref.mounted) return;
    final room = state.room;
    if (room == null) {
      switcher.clear();
      return;
    }
    final playback = state.playback;
    switcher.update(
      room: room,
      playback: playback,
      resolving: _openTiming != null,
      unavailable: _autoSwitchUnavailable,
      failure: playback.hasError ? _autoSwitchPlayerFailure : null,
    );
  }

  /// Records the typed failure behind an open that failed: only the sealed
  /// failures that speak about the room itself (its broadcast ended, its
  /// content is refused, its login is missing) arm the scheduler — a
  /// transport blink or a body this app could not read stays the playback's
  /// own problem, and a refused stored cookie belongs to the account page
  /// whose notice the room already wears.
  void _recordAutoSwitchVerdict(LiveSiteError error) {
    if (liveSiteErrorWarrantsSwitch(error)) _autoSwitchUnavailable = true;
  }

  /// The state with any field replaced; the record's honest copy. Every
  /// write books the follow-walking switch a look at the settled state.
  ///
  /// The error travels like the other optionals: a write that does not name
  /// one keeps the old verdict, so a volume drag or an audience tick cannot
  /// launder a failed open into a room that is merely "connecting". Clearing
  /// is a claim a writer must earn — [clearError], on the writes that are
  /// success signals in their own right (qualities in, lines applied, the
  /// picture on screen).
  RoomState _with({
    LiveRoom? room,
    List<LivePlayQuality>? qualities,
    List<LivePlayLine>? lines,
    int? lineIndex,
    LivePlayQuality? quality,
    PlayerCoreState? playback,
    PlayerHandle? handle,
    PlayerHandle? player,
    bool? pictureReady,
    double? mediaAspectRatio,
    bool resetMediaAspectRatio = false,
    bool clearError = false,
    bool? audioOnly,
    bool? muted,
    double? volume,
    String? error,
    RoomChat? chat,
    DateTime? watchStartedAt,
  }) {
    _queueAutoSwitchSync();
    return (
      room: room ?? state.room,
      qualities: qualities ?? state.qualities,
      lines: lines ?? state.lines,
      lineIndex: lineIndex ?? state.lineIndex,
      quality: quality ?? state.quality,
      playback: playback ?? state.playback,
      handle: handle ?? state.handle,
      player: player ?? state.player,
      pictureReady: pictureReady ?? state.pictureReady,
      mediaAspectRatio: resetMediaAspectRatio ? 0 : mediaAspectRatio ?? state.mediaAspectRatio,
      audioOnly: audioOnly ?? state.audioOnly,
      muted: muted ?? _muted || _globalMute,
      volume: volume ?? _volume,
      error: clearError ? null : (error ?? state.error),
      chat: chat ?? state.chat,
      watchStartedAt: watchStartedAt ?? state.watchStartedAt,
    );
  }

  Future<void> _teardown() {
    // The stream goes quiet before anything else: the release below is queued
    // behind whatever the playback is doing (an open still dialling a dead
    // line takes its whole budget), and the last room must not be heard over
    // the next page while that queue drains.
    final silenced = _silence(_lastHandle);
    final session = _session;
    // Nothing a closing room has in flight may install itself afterwards.
    _openEpoch++;
    _danmakuEpoch++;
    _danmakuOpeningEpoch = null;
    // An entry the viewer left before its picture arrived used to report
    // nothing, on the reasoning that its numbers describe a wait nobody sat
    // through. Past [kSlowEntryBudget] that reasoning hides exactly the case
    // the task is about: a room so slow the viewer gave up, with nothing
    // failed and no first frame to blame. Below it, a tap through a list is
    // browsing, and it stays out of the log.
    final timing = _openTiming;
    if (timing != null && timing.total >= kSlowEntryBudget) _reportOpenTiming(abandoned: true);
    _openTiming = null;
    unawaited(_states?.cancel() ?? Future<void>.value());
    unawaited(_handles?.cancel() ?? Future<void>.value());
    unawaited(_failures?.cancel() ?? Future<void>.value());
    unawaited(_chatStates?.cancel() ?? Future<void>.value());
    _chatStates = null;
    unawaited(_chat?.cancel() ?? Future<void>.value());
    unawaited(_geometry?.cancel() ?? Future<void>.value());
    unawaited(_openSignals?.cancel() ?? Future<void>.value());
    _openSignals = null;
    unawaited(_cookieRefusals?.cancel() ?? Future<void>.value());
    _cookieRefusals = null;
    _states = null;
    _handles = null;
    _failures = null;
    _chat = null;
    _geometry = null;
    _detailRefresh?.cancel();
    _detailRefresh = null;
    _leaseRenewal?.cancel();
    _leaseRenewal = null;
    _chatRetry?.cancel();
    _chatRetry = null;
    _chatAttempts = 0;
    _session = null;
    _playback = null;
    _preparedHandle = null;
    _lastHandle = null;
    final ingest = _ingest;
    _ingest = null;
    unawaited(ingest?.close() ?? Future<void>.value());
    unawaited(_closeDanmaku());
    if (session == null) return silenced;
    return () async {
      try {
        await silenced;
      } finally {
        if (_forceDestroy) {
          await session.dispose();
        } else {
          await _park(session);
        }
      }
    }();
  }

  static Future<void> _silence(PlayerHandle? handle) {
    if (handle != null) return silencePlayer(handle);
    return Future<void>.value();
  }
}

/// The open room's flying danmaku engine (the flame widget's controller);
/// null until the room's danmaku pipeline exists.
@Riverpod(keepAlive: true, dependencies: [RoomController])
BarrageController? barrage(Ref ref) {
  ref.watch(roomProvider);
  return ref.read(roomProvider.notifier).barrage();
}
