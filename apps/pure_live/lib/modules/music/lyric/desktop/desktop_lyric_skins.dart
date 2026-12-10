import 'dart:async' show unawaited;
import 'dart:io' show Directory, File;
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui' show Canvas;

import 'package:flutter/widgets.dart' show CustomPainter, Size;

import 'package:path/path.dart' as p;

/// The desktop lyric bubble's built-in skins.
///
/// The window draws a skin as a nine-sliced image behind the words, so a skin
/// ships as a PNG the app bakes once into its cache area — painted here with
/// the same toolkit the previews use, then read natively by the overlay
/// window. (The reference's skins are its own artwork; these are the app's
/// own scenes in the same spirit.)
abstract final class DesktopLyricSkins {
  /// 神秘太空 — deep space with a ringed planet.
  static const String space = 'space';

  /// 蓝色海洋 — deep water with rolling waves and bubbles.
  static const String ocean = 'ocean';

  /// 冬雪纷飞 — a snowfall over a cold sky.
  static const String snow = 'snow';

  /// 浪漫爱情 — rose light with drifting hearts.
  static const String romance = 'romance';

  /// 森林清晨 — morning green with fir silhouettes.
  static const String forest = 'forest';

  /// The menu's order: the context menu and the settings gallery list these
  /// in the same sequence.
  static const List<String> ids = <String>[space, ocean, snow, romance, forest];
}

/// One skin's paint recipe. Shared by the baked PNG and the settings-page
/// preview, so what the viewer picks is what the window draws.
typedef DesktopLyricSkinPainter = void Function(ui.Canvas canvas, Size size);

/// The skin registry, in [DesktopLyricSkins.ids] order.
final Map<String, DesktopLyricSkinPainter> desktopLyricSkinPainters = <String, DesktopLyricSkinPainter>{
  DesktopLyricSkins.space: paintSpaceSkin,
  DesktopLyricSkins.ocean: paintOceanSkin,
  DesktopLyricSkins.snow: paintSnowSkin,
  DesktopLyricSkins.romance: paintRomanceSkin,
  DesktopLyricSkins.forest: paintForestSkin,
};

/// Renders [id]'s scene into [directory]/`<id>.png` and answers the absolute
/// path. The result is cached per id for the run — the overlay style reads
/// this on every restyle, and re-painting a scene per lyric line would be
/// waste. An unknown id (or a failed write) answers `''`, which the window
/// reads as "no bubble".
Future<String> bakedDesktopLyricSkinPath(String id, Directory directory) async {
  if (id.isEmpty || !desktopLyricSkinPainters.containsKey(id)) {
    return '';
  }

  final cached = _bakedPaths[id];

  if (cached != null) {
    return cached;
  }

  const width = 760.0;
  const height = 220.0;

  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder, const ui.Rect.fromLTWH(0, 0, width, height));
  desktopLyricSkinPainters[id]!(canvas, const Size(width, height));

  final image = await recorder.endRecording().toImage(width.toInt(), height.toInt());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);

  if (bytes == null) {
    return '';
  }

  try {
    final file = File(p.join(directory.path, 'desktop_lyric_skins', '$id.png'));
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
    _bakedPaths[id] = file.path;

    return file.path;
  } on Object {
    // A read-only cache area loses the bubble, not the lyrics.
    return '';
  }
}

/// Warms [id]'s bake so a later style read answers synchronously from the
/// cache. Fire-and-forget on purpose — the bubble appearing one line late
/// beats blocking the settings write.
void warmDesktopLyricSkin(String id, Directory directory) {
  if (id.isEmpty) return;
  unawaited(bakedDesktopLyricSkinPath(id, directory));
}

final Map<String, String> _bakedPaths = <String, String>{};

// ---------------------------------------------------------------------------
// Scenes
//
// Every scene paints on a fixed pseudo-random seed: the same skin always
// bakes (and previews) to the same picture, so a star that moved between
// runs reads as a defect rather than a style.
// ---------------------------------------------------------------------------

/// 神秘太空: an indigo-to-void sky, seeded stars, a ringed planet.
void paintSpaceSkin(ui.Canvas canvas, Size size) {
  final random = math.Random(20240601);
  final sky = ui.Paint()
    ..shader = ui.Gradient.linear(ui.Offset.zero, ui.Offset(0, size.height), <ui.Color>[
      const ui.Color(0xFF1B2A4A),
      const ui.Color(0xFF090D1A),
    ]);
  canvas.drawRect(ui.Offset.zero & size, sky);

  final star = ui.Paint()..color = const ui.Color(0xCCFFFFFF);

  for (var i = 0; i < 70; i++) {
    final position = ui.Offset(random.nextDouble() * size.width, random.nextDouble() * size.height);
    final radius = 0.5 + random.nextDouble() * 1.3;
    star.color = ui.Color.fromARGB(0x66 + random.nextInt(0x80), 255, 255, 255);
    canvas.drawCircle(position, radius, star);
  }

  // The planet: a lit sphere and its ring, parked off-centre so the words
  // keep the middle.
  final planetCenter = ui.Offset(size.width * 0.84, size.height * 0.32);
  final planetRadius = size.height * 0.22;
  final planet = ui.Paint()
    ..shader = ui.Gradient.radial(
      planetCenter + ui.Offset(-planetRadius * 0.4, -planetRadius * 0.4),
      planetRadius * 1.8,
      <ui.Color>[const ui.Color(0xFF7FA8E8), const ui.Color(0xFF27406E)],
    );
  canvas.drawCircle(planetCenter, planetRadius, planet);

  final ring = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = planetRadius * 0.16
    ..color = const ui.Color(0x88B8D0F0);
  canvas
    ..save()
    ..translate(planetCenter.dx, planetCenter.dy)
    ..rotate(-0.35)
    ..scale(1, 0.32)
    ..drawCircle(ui.Offset.zero, planetRadius * 1.55, ring)
    ..restore();
}

/// 蓝色海洋: layered water, two rolling wave crests, rising bubbles.
void paintOceanSkin(ui.Canvas canvas, Size size) {
  final water = ui.Paint()
    ..shader = ui.Gradient.linear(ui.Offset.zero, ui.Offset(0, size.height), <ui.Color>[
      const ui.Color(0xFF2E6FB8),
      const ui.Color(0xFF123B72),
    ]);
  canvas.drawRect(ui.Offset.zero & size, water);

  final wave = ui.Paint()..color = const ui.Color(0x3AFFFFFF);
  const amplitude = 7.0;

  for (final (index, base) in const [(0, 0.68), (1, 0.84)]) {
    final path = ui.Path()..moveTo(0, size.height * base);

    for (var x = 0.0; x <= size.width; x += 12) {
      path.lineTo(x, size.height * base + math.sin(x / 46 + index * 1.7) * amplitude);
    }

    path
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, wave);
  }

  final bubble = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.2;

  for (var i = 0; i < 9; i++) {
    final position = ui.Offset(40 + i * size.width / 9, size.height * (0.22 + (i % 3) * 0.12));
    final radius = 2.5 + (i % 3) * 1.6;
    bubble.color = ui.Color.fromARGB(0x50 + (i % 4) * 0x18, 235, 248, 255);
    canvas.drawCircle(position, radius, bubble);
  }
}

/// 冬雪纷飞: a cold slate sky and two depths of snowfall.
void paintSnowSkin(ui.Canvas canvas, Size size) {
  final sky = ui.Paint()
    ..shader = ui.Gradient.linear(ui.Offset.zero, ui.Offset(0, size.height), <ui.Color>[
      const ui.Color(0xFF5C7590),
      const ui.Color(0xFFA8BCCB),
    ]);
  canvas.drawRect(ui.Offset.zero & size, sky);

  final random = math.Random(20241221);
  final flake = ui.Paint()..color = const ui.Color(0xE6FFFFFF);

  for (var i = 0; i < 90; i++) {
    final position = ui.Offset(random.nextDouble() * size.width, random.nextDouble() * size.height);
    flake.color = ui.Color.fromARGB(0x50 + random.nextInt(0x90), 255, 255, 255);
    canvas.drawCircle(position, 0.8 + random.nextDouble() * 2.2, flake);
  }
}

/// 浪漫爱情: rose light with drifting hearts.
void paintRomanceSkin(ui.Canvas canvas, Size size) {
  final glow = ui.Paint()
    ..shader = ui.Gradient.linear(ui.Offset.zero, ui.Offset(0, size.height), <ui.Color>[
      const ui.Color(0xFFE77BA4),
      const ui.Color(0xFFB14A80),
    ]);
  canvas.drawRect(ui.Offset.zero & size, glow);

  final random = math.Random(20240214);

  for (var i = 0; i < 14; i++) {
    final center = ui.Offset(random.nextDouble() * size.width, random.nextDouble() * size.height);
    final scale = 5.0 + random.nextDouble() * 7.0;
    final heart = ui.Paint()..color = ui.Color.fromARGB(0x30 + random.nextInt(0x40), 255, 235, 245);
    final path = ui.Path()
      ..moveTo(center.dx, center.dy + scale * 0.55)
      ..cubicTo(
        center.dx - scale * 1.35,
        center.dy - scale * 0.45,
        center.dx - scale * 0.45,
        center.dy - scale * 1.15,
        center.dx,
        center.dy - scale * 0.45,
      )
      ..cubicTo(
        center.dx + scale * 0.45,
        center.dy - scale * 1.15,
        center.dx + scale * 1.35,
        center.dy - scale * 0.45,
        center.dx,
        center.dy + scale * 0.55,
      );
    canvas.drawPath(path, heart);
  }
}

/// 森林清晨: fresh green light, mist, fir silhouettes along the floor.
void paintForestSkin(ui.Canvas canvas, Size size) {
  final morning = ui.Paint()
    ..shader = ui.Gradient.linear(ui.Offset.zero, ui.Offset(0, size.height), <ui.Color>[
      const ui.Color(0xFF9FCB8F),
      const ui.Color(0xFF2F6B44),
    ]);
  canvas.drawRect(ui.Offset.zero & size, morning);

  // Morning mist: two soft horizontal veils the trees rise out of.
  final mist = ui.Paint()..color = const ui.Color(0x26FFFFFF);
  canvas.drawRect(ui.Offset(0, size.height * 0.55) & ui.Size(size.width, size.height * 0.2), mist);

  final fir = ui.Paint()..color = const ui.Color(0x52143820);
  final random = math.Random(20240410);

  for (var i = 0; i < 7; i++) {
    final baseX = size.width * (0.06 + i * 0.15) + random.nextDouble() * 12;
    final height = size.height * (0.22 + random.nextDouble() * 0.16);
    final half = height * 0.34;
    final baseY = size.height * 0.94;
    final path = ui.Path()
      ..moveTo(baseX, baseY - height)
      ..lineTo(baseX - half, baseY)
      ..lineTo(baseX + half, baseY)
      ..close();
    canvas.drawPath(path, fir);
  }
}

/// The settings-gallery painter: the same scene at the gallery tile's size.
final class DesktopLyricSkinPreviewPainter extends CustomPainter {
  /// Creates a preview for [skinId].
  const DesktopLyricSkinPreviewPainter(this.skinId);

  /// Which skin to paint; an unknown id paints nothing.
  final String skinId;

  @override
  void paint(Canvas canvas, Size size) {
    desktopLyricSkinPainters[skinId]?.call(canvas, size);
  }

  @override
  bool shouldRepaint(covariant DesktopLyricSkinPreviewPainter oldDelegate) => oldDelegate.skinId != skinId;
}
