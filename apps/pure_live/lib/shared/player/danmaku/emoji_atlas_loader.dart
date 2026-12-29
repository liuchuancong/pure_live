import 'dart:async' show Completer;
import 'dart:convert' show jsonDecode;
import 'dart:ui' show Image, Rect;

import 'package:flame_barrage/flame_barrage.dart';
import 'package:flutter/painting.dart' show ImageConfiguration, ImageStreamListener;
import 'package:flutter/services.dart' show rootBundle;
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;

import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/shared/danmaku/danmaku_entry.dart' show BiliDanmakuEmoji;
import 'package:pure_live/shared/images/app_image_cache.dart' show cachedImage;

/// The bundled emoticon atlas, one sprite sheet for every platform's
/// emoticons (`live_sites` packs it with `tool/pack_emoji_atlas.py`).
///
/// flame_barrage's atlas mode serves the whole catalogue from a single
/// image: the manifest maps each emoticon's message text ("[微笑]") to a
/// rect, one decode of the sheet builds every sprite, and no per-emoji file
/// is ever opened. Loading is a memo — the first caller starts it, every
/// caller awaits the same work, and a failure lets a later call retry.
Future<void> loadEmojiAtlas() {
  return _pending ??= _load();
}

Future<void>? _pending;

Future<List<String>>? _codesPending;

/// The atlas's own emoticon texts ("[微笑]"), in manifest order: what a
/// composer's emote panel offers from the bundled sheet. Reading the codes
/// shares the manifest with the loader above but not its memo, so a panel
/// can be read before the sheet has finished decoding without dragging the
/// decode along.
Future<List<String>> emojiAtlasCodes() {
  return _codesPending ??= _codes();
}

Future<List<String>> _codes() async {
  try {
    final raw = await rootBundle.loadString(_manifestAsset);
    final manifest = jsonDecode(raw) as Map<String, dynamic>;
    final rectsJson = manifest['rects'];
    if (rectsJson is! Map<String, dynamic>) return const [];
    return [for (final key in rectsJson.keys) key];
  } on Object {
    // The codes are an enhancement's index: without them the panel offers
    // only what the room itself has used. The memo clears so a later panel
    // retries, the loader's own "a later room retries" way.
    _codesPending = null;
    return const [];
  }
}

const String _manifestAsset = 'packages/live_sites/assets/emo/atlas/atlas.json';

Future<void> _load() async {
  try {
    final raw = await rootBundle.loadString(_manifestAsset);
    final manifest = jsonDecode(raw) as Map<String, dynamic>;
    final image = manifest['image']?.toString() ?? '';
    final rectsJson = manifest['rects'];
    if (image.isEmpty || rectsJson is! Map<String, dynamic>) return;

    final rects = <String, Rect>{
      for (final MapEntry(:key, :value) in rectsJson.entries)
        if (value is List && value.length == 4 && value.every((item) => item is num))
          key: Rect.fromLTWH(
            (value[0] as num).toDouble(),
            (value[1] as num).toDouble(),
            (value[2] as num).toDouble(),
            (value[3] as num).toDouble(),
          ),
    };
    if (rects.isEmpty) return;

    // The rects go in before the sheet resolves: the atlas branch builds a
    // sprite for every rect it can see.
    EmojiAtlas.instance.updateAtlasRects(rects);
    final info = EmojiInfo(
      id: 'bundled-atlas',
      asset: 'packages/live_sites/assets/emo/atlas/$image',
      keys: rects.keys.toList(growable: false),
      sourceType: EmojiSourceType.atlas,
    );
    EmojiAtlas.instance.registerAll([info]);
    await EmojiAtlas.instance.preloadEmoji(info);
    // preloadEmoji swallows its own failures: the rects and the entry are
    // registered, but the sheet never decoded, and every danmaku would pay
    // the atlas regex for nothing. A sheet that is not there throws, and
    // the catch below clears the memo — a later room retries.
    if (EmojiAtlas.instance.image(info.id) == null) {
      throw StateError('the emoticon sheet did not decode');
    }
  } on Object catch (error) {
    // The catalogue is an enhancement: without it the danmaku flies as
    // text, and the memo clears so a later room can retry.
    appLog.forCategory('player').error('the emoticon atlas could not load', error: error);
    _pending = null;
  }
}

/// A danmaku track's own emoticon codes this session already fetched —
/// landed or not. One attempt per code keeps a picture host that answers
/// nothing from being asked again for every line that carries it.
final Set<String> _segEmoteTried = <String>{};

/// Registers [emoji], a danmaku track's own emoticon table (the seg
/// window's field 20), with the flying layer. Each code's picture is
/// fetched through the app's image cache, and only a landed picture is
/// registered — a code whose picture never lands keeps flying as its text.
Future<void> registerDanmakuEmoji(List<BiliDanmakuEmoji> emoji) async {
  for (final emote in emoji) {
    if (_segEmoteTried.contains(emote.text)) continue;
    _segEmoteTried.add(emote.text);
    final image = await _segEmotePicture(emote.url);
    if (image == null) continue;
    final info = EmojiInfo(
      id: 'bili-dm-${emote.text}',
      asset: emote.url,
      keys: [emote.text],
      sourceType: EmojiSourceType.network,
      width: emote.width > 0 ? emote.width.toDouble() : 24,
      height: emote.height > 0 ? emote.height.toDouble() : 24,
    );
    // The pair lands together: a code registered ahead of its picture
    // would render as a blank box where its text used to be.
    EmojiAtlas.instance.registerAll([info]);
    EmojiAtlas.instance.resolveLoadedImage(info, image);
  }
}

/// One emoticon's picture, decoded through the app's image cache — `null`
/// when the fetch fails or does not answer within a beat.
Future<Image?> _segEmotePicture(String url) async {
  if (url.isEmpty) return null;
  final done = Completer<Image?>();
  final stream = cachedImage(url, policy: ImageCachePolicies.chatEmote).resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      if (!done.isCompleted) done.complete(info.image);
    },
    onError: (error, stackTrace) {
      if (!done.isCompleted) done.complete(null);
    },
  );
  stream.addListener(listener);
  try {
    return await done.future.timeout(const Duration(seconds: 8), onTimeout: () => null);
  } finally {
    stream.removeListener(listener);
  }
}
