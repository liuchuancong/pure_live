import 'dart:async' show unawaited;

import 'package:flutter/services.dart' show Clipboard;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_storage/live_storage.dart' show StoragePrefs;

import 'package:pure_live/app/app.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/share/room_share_code.dart' show OwnClipboardTexts, decodeRoomShareCode;
import 'package:pure_live/shared/shared.dart' show localizedSiteName;
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// The reference's `detectClipboardRooms`: a room link in the clipboard is
/// offered when the app comes back, never opened on its own.
const String kDetectClipboardRoomsKey = 'app.detectClipboardRooms';

/// Owns the clipboard-room switch.
final class DetectClipboardRoomsController extends Notifier<bool> {
  @override
  bool build() {
    try {
      return StoragePrefs.getBool(kDetectClipboardRoomsKey) ?? true;
    } on Object {
      return true;
    }
  }

  Future<void> set({required bool value}) async {
    state = value;
    try {
      await StoragePrefs.setBool(kDetectClipboardRoomsKey, value);
    } on Object {
      // A preference; a closed store loses it.
    }
  }
}

/// The clipboard-room switch.
final detectClipboardRoomsProvider = NotifierProvider<DetectClipboardRoomsController, bool>(
  DetectClipboardRoomsController.new,
);

/// A parsed room link.
typedef ClipboardRoom = ({String platform, String roomId});

/// Reads a supported live-room link out of [text]; null when it is not one.
ClipboardRoom? clipboardRoomOf(String text) {
  // Plain `[^\s]` swallows the sentence punctuation a paragraph puts right
  // after the link — the full-width 。！？，as well as curly quotes — and
  // the tail would ride straight into the room id; stop the match there.
  final match = RegExp(r'https?://[^\s\u3000-\u303f\uff01-\uff5e\u2018-\u201f\u2026]+').firstMatch(text);
  if (match == null) return null;
  var url = match.group(0)!;
  // ASCII sentence punctuation clings to a link the same way.
  url = url.replaceAll(RegExp(r'''[.,;:!?)\]}'"]+$'''), '');
  if (url.isEmpty) return null;
  final uri = Uri.tryParse(url);
  if (uri == null) return null;
  final host = uri.host.toLowerCase();
  final segments = uri.pathSegments.where((segment) => segment.isNotEmpty).toList();
  String? first(String hostSuffix) => host == hostSuffix || host.endsWith('.$hostSuffix') ? segments.firstOrNull : null;
  if (host == 'live.bilibili.com') {
    // The mobile web shells keep the room one segment deeper: /h5/123 and
    // /blanc/123 are the same room as /123, not rooms named h5 or blanc.
    final id = switch (segments) {
      ['h5' || 'blanc', final id, ...] => id,
      [final id, ...] => id,
      _ => null,
    };
    return _numericRoom('bilibili', id);
  }
  if (host == 'live.douyin.com') {
    // A non-number on the live host is some page, not a room: the
    // platform's own resolver takes digits only.
    return _numericRoom('douyin', segments.firstOrNull);
  }
  if (host == 'douyu.com' || host.endsWith('.douyu.com')) {
    // Topic and event pages are campaigns, not rooms; the numeric id of a
    // room never sits behind one of these prefixes. A lettered segment is
    // an alias or a 靓号 — the resolver maps it through the page, so it
    // names no room here.
    const notRooms = {'topic', 'event', 'home', 'static', 'help', 'app', 'download'};
    final id = notRooms.contains(segments.firstOrNull) ? null : first('douyu.com');
    return _numericRoom('douyu', id);
  }
  if (host == 'huya.com' || host.endsWith('.huya.com')) {
    // The video pages (/video/play/{id}.html) start like a room whose id is
    // the word `video`; they name no room, and the toolbox classifies them.
    if (segments.firstOrNull == 'video') return null;
    final id = first('huya.com');
    return _numericRoom('huya', id);
  }
  if (host == 'live.kuaishou.com') {
    final index = segments.indexOf('u');
    final id = index >= 0 && index + 1 < segments.length ? segments[index + 1] : null;
    return id == null ? null : (platform: 'kuaishou', roomId: id);
  }
  if (host == 'twitch.tv' || host.endsWith('.twitch.tv')) {
    // Clip pages live on their own subdomain, and /videos/… (a VOD) plus
    // /directory/… (browse) name no channel; only a plain path is one.
    if (host.startsWith('clips.')) return null;
    if (segments.isNotEmpty && (segments.first == 'videos' || segments.first == 'directory')) return null;
    final id = first('twitch.tv');
    return id == null ? null : (platform: 'twitch', roomId: id);
  }
  if (host == 'youtube.com' || host.endsWith('.youtube.com')) {
    final id = uri.queryParameters['v'] ?? (segments.length > 1 && segments.first == 'live' ? segments[1] : null);
    return id == null ? null : (platform: 'youtube', roomId: id);
  }
  // The share sheet's short host: youtu.be/<id> names the same video the
  // long form does — mobile shares are the links a clipboard sees most.
  if (host == 'youtu.be' || host.endsWith('.youtu.be')) {
    final id = segments.firstOrNull;
    return id == null ? null : (platform: 'youtube', roomId: id);
  }
  return null;
}

/// The room [id] names on [platform], when it is a number: the four
/// address-numbered platforms (bilibili, douyu, douyin, huya) put a number
/// in the address for a room, so a lettered segment there is an alias,
/// a 靓号 or a page — the resolver maps those through the network, not a
/// room this check can name.
ClipboardRoom? _numericRoom(String platform, String? id) {
  if (id == null || !RegExp(r'^\d+$').hasMatch(id)) return null;
  return (platform: platform, roomId: id);
}

/// Watches the clipboard when the app gains focus; a recognized room link
/// brings one confirmation, never an automatic navigation. Only the primary
/// window asks, or every clone would prompt for the same text.
final class ClipboardRoomWatcher extends ConsumerStatefulWidget {
  /// Watches while [child] is mounted.
  const ClipboardRoomWatcher({required this.child, super.key});

  /// The app below the watcher.
  final Widget child;

  @override
  ConsumerState<ClipboardRoomWatcher> createState() => _ClipboardRoomWatcherState();
}

final class _ClipboardRoomWatcherState extends ConsumerState<ClipboardRoomWatcher> with WidgetsBindingObserver {
  final Set<String> _handled = {};

  /// The scope's container, read while the element is active; a resumed
  /// lifecycle callback can arrive after this element was deactivated, where
  /// [ref] would look up a deactivated ancestor.
  ProviderContainer? _container;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_check()));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _container = ProviderScope.containerOf(context, listen: false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_check());
  }

  Future<void> _check() async {
    final container = _container;
    if (!mounted ||
        container == null ||
        !container.read(detectClipboardRoomsProvider) ||
        !container.read(isPrimaryWindowProvider)) {
      return;
    }
    String? text;
    try {
      text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    } on Object {
      return;
    }
    if (text == null || text.trim().isEmpty || !mounted) return;
    // The app's own shares and copies come back through the clipboard too;
    // offering the viewer their own text again would make every share a
    // prompt (the reference's `OwnClipboardTexts`).
    if (OwnClipboardTexts.contains(text)) return;
    // A share code wins over a plain link: it reads offline and carries the
    // room's own words, and the code's room id rides the same dedup as a
    // link's (the reference decodes the code before any link work).
    final code = decodeRoomShareCode(text);
    final room = code != null
        ? (platform: code.platform, roomId: code.roomId)
        : clipboardRoomOf(text);
    if (room == null) return;
    final key = '${room.platform}:${room.roomId}';
    // The mounted gate comes first: marking the link handled and only then
    // finding the watcher deactivated would swallow every later prompt for
    // a link the viewer never saw.
    if (!mounted) return;
    if (!_handled.add(key)) return;
    // The watcher sits above the router (it wraps the app in DsApp's
    // builder), so its own context has neither a Navigator nor a GoRouter
    // below this app's tree. The root navigator's context does, and the
    // router itself pushes the room.
    final navigatorContext = rootNavigatorKey.currentContext;
    if (navigatorContext == null || !navigatorContext.mounted) return;
    final t = navigatorContext.t;
    // The platform names itself the way every list names it, in the app's
    // own language; the parser only knows the id.
    final site = container.read(sitesProvider).getById(room.platform);
    final platformName = site == null ? room.platform : localizedSiteName(site);
    // The code's own words lead when it carries any (a title, else the
    // streamer's name); a bare link only knows the room's address.
    final knownTitle = code != null ? (code.title.isNotEmpty ? code.title : code.nick) : '';
    final open = await showAppConfirm(
      context: navigatorContext,
      title: knownTitle.isEmpty ? t.settings.clipboardRoomTitle : t.settings.clipboardRoomCodeTitle(title: knownTitle),
      description: t.settings.clipboardRoomDesc(platform: platformName, roomId: room.roomId),
      confirmLabel: t.settings.clipboardRoomOpen,
      cancelLabel: t.common.cancel,
    );
    if (open && mounted) {
      try {
        await container.read(appRouterProvider).push(RoomRoute(platform: room.platform, roomId: room.roomId).location);
      } on Object {
        // The watcher runs outside the widget tree; a router that refuses
        // the push must not become an unhandled zone error in an unawaited
        // check cycle.
      }
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
