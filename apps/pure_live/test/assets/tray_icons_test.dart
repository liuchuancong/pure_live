/// The tray wears the launcher's mark: `assets/icon/app_icon.png` at tray
/// size, with a status light on the screen where the play cut-out sits.
///
/// Every file in `assets/tray/` is derived here from that one master, and
/// this test derives it again and fails when a shipped file disagrees. The
/// last time the master changed, every launcher icon was regenerated and the
/// tray kept the old mark: nothing tied the two together.
///
/// To regenerate after the master changes:
///
///     flutter test test/assets/tray_icons_test.dart --dart-define=tray_icons.write=true
library;

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

/// Whether this run writes the rendered files over the shipped ones.
const _write = bool.fromEnvironment('tray_icons.write');

const _master = 'assets/icon/app_icon.png';
const _folder = 'assets/tray';

/// The master's side, and where the mark sits in it: the antennas' tips down
/// to the body's bottom edge, the body's left edge across to its right.
const _masterSize = 512;
const _markLeft = 72;
const _markTop = 80;
const _markWidth = 372.0;
const _markHeight = 325.0;

/// The composition, as shares of the tray canvas.
///
/// The body runs across the canvas with a pixel of air on each side, because
/// at 16 pixels every column counts. The mark sits a little above centre: its
/// antennas are two thin lines and its body a slab, so a centred bounding box
/// reads as low.
const double _bodyWidth = 20 / 22;
const double _markIndent = 1 / 22;
const double _markLift = 1.9 / 22;

/// The body's centre line inside the mark, and the light's radius.
const double _bodyCentre = 198.5 / _markHeight;
const double _lightRadius = 3.9 / 22;

/// The light's colours are the ones the tray's badges have always worn.
enum _Light {
  none(0x00000000),
  playing(0xFF22DC5E),
  recording(0xFFEF4444),
  attention(0xFFF59E0B);

  _Light(this.argb);

  final int argb;
}

/// The standalone images: one per state at tray size, and a double-size one
/// for shells that ask for more.
const _images = <String, (int size, _Light light)>{
  'pure_live_22.png': (22, _Light.none),
  'pure_live_playing_22.png': (22, _Light.playing),
  'pure_live_recording_22.png': (22, _Light.recording),
  'pure_live_attention_22.png': (22, _Light.attention),
  'pure_live_44.png': (44, _Light.none),
};

/// The multi-size icon: the idle mark at every size a Windows tray asks for.
const _icon = 'pure_live.ico';
const _iconSizes = [16, 20, 24, 32, 48];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Uint8List master;

  setUpAll(() async {
    final codec = await ui.instantiateImageCodec(File(_master).readAsBytesSync());
    final image = (await codec.getNextFrame()).image;
    try {
      expect(image.width, _masterSize, reason: 'the mark is measured in a $_masterSize-pixel master');
      expect(image.height, _masterSize, reason: 'the mark is measured in a $_masterSize-pixel master');
      master = (await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  });

  for (final MapEntry(key: name, value: (size, light)) in _images.entries) {
    test('$name is the master at $size px with a ${light.name} light', () async {
      final rendered = await _render(master, size, light);
      final file = File('$_folder/$name');
      if (_write) {
        file.writeAsBytesSync(rendered.png);
      }
      _expectSamePixels(await _pixels(file.readAsBytesSync()), rendered.rgba, name);
    });
  }

  test('$_icon carries the idle mark at every tray size', () async {
    final frames = [for (final size in _iconSizes) (size: size, rendered: await _render(master, size, _Light.none))];
    final file = File('$_folder/$_icon');
    if (_write) {
      file.writeAsBytesSync(_iconOf([for (final frame in frames) frame.rendered.png]));
    }
    final shipped = _iconFrames(file.readAsBytesSync());
    expect(
      shipped.map((frame) => frame.size).toList(),
      _iconSizes,
      reason: 'the icon offers other sizes than the tray asks for',
    );
    for (final (index, frame) in frames.indexed) {
      _expectSamePixels(await _pixels(shipped[index].png), frame.rendered.rgba, '$_icon at ${frame.size} px');
    }
  });
}

/// The mark resampled into a `size`-pixel square, with the light over the
/// play cut-out unless the state has none.
Future<({Uint8List png, Uint8List rgba})> _render(Uint8List master, int size, _Light light) async {
  final mark = await _imageOf(_mark(master, size), size);
  try {
    final recorder = ui.PictureRecorder();
    final bodyScale = size * _bodyWidth / _markWidth;
    // A state without a light draws one transparent, which is to draw nothing.
    ui.Canvas(recorder)
      ..drawImage(mark, ui.Offset.zero, ui.Paint())
      ..drawCircle(
        ui.Offset(size / 2, size * _markLift + _bodyCentre * _markHeight * bodyScale),
        size * _lightRadius,
        ui.Paint()..color = ui.Color(light.argb),
      );
    final image = await recorder.endRecording().toImage(size, size);
    try {
      final rgba = (await image.toByteData())!.buffer.asUint8List();
      final png = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      return (png: png, rgba: rgba);
    } finally {
      image.dispose();
    }
  } finally {
    mark.dispose();
  }
}

/// The master's mark at tray size, premultiplied RGBA, row by row — the form
/// the engine takes raw pixels in, and the form the sums arrive in.
///
/// The canvas draws a reduced image through its mipmaps, which at a
/// twentyfold reduction reads the antennas a tenth thicker than they are and
/// half a pixel off where they sit. So the reduction is done here instead,
/// pixel by pixel, in premultiplied colour: that is what keeps the cut-out's
/// rim blue instead of black.
Uint8List _mark(Uint8List master, int size) {
  final canvas = Uint8List(size * size * 4);
  final scale = _markWidth / (size * _bodyWidth);
  final columns = [for (var x = 0; x < size; x += 1) _taps((x + 0.5 - size * _markIndent) * scale, scale, _markWidth)];
  for (var y = 0; y < size; y += 1) {
    final rows = _taps((y + 0.5 - size * _markLift) * scale, scale, _markHeight);
    for (var x = 0; x < size; x += 1) {
      var red = 0.0;
      var green = 0.0;
      var blue = 0.0;
      var alpha = 0.0;
      for (final row in rows) {
        for (final column in columns[x]) {
          final pixel = ((_markTop + row.index) * _masterSize + _markLeft + column.index) * 4;
          final coverage = master[pixel + 3] / 255;
          if (coverage == 0) {
            continue;
          }
          final weight = row.weight * column.weight * coverage;
          red += weight * master[pixel];
          green += weight * master[pixel + 1];
          blue += weight * master[pixel + 2];
          alpha += weight;
        }
      }
      final out = (y * size + x) * 4;
      if (alpha <= 1 / 510) {
        continue;
      }
      // Lanczos rings past a hard edge: a rim inside the body comes out a
      // seventh more opaque than opaque. The colour is the sum's ratio, which
      // the ringing cancels out of, scaled back by the alpha a byte can hold.
      final opacity = _channel(alpha * 255);
      canvas[out] = _channel(_channel(red / alpha) * opacity / 255);
      canvas[out + 1] = _channel(_channel(green / alpha) * opacity / 255);
      canvas[out + 2] = _channel(_channel(blue / alpha) * opacity / 255);
      canvas[out + 3] = opacity;
    }
  }
  return canvas;
}

/// The master lines one canvas line averages, with their weights: a Lanczos
/// kernel stretched by the reduction and normalised over its whole support,
/// so the mark's transparent margin fades instead of smearing.
List<({int index, double weight})> _taps(double centre, double scale, double limit) {
  final taps = <({int index, double weight})>[];
  var total = 0.0;
  for (var index = (centre - 3 * scale).floor(); index <= (centre + 3 * scale).ceil(); index += 1) {
    final weight = _lanczos((index + 0.5 - centre) / scale);
    total += weight;
    if (weight != 0 && index >= 0 && index < limit) {
      taps.add((index: index, weight: weight));
    }
  }
  return [for (final tap in taps) (index: tap.index, weight: tap.weight / total)];
}

/// Three lobes of sinc: sharp enough to keep two antennas a pixel and a half
/// wide, quiet enough to leave the gradient alone.
double _lanczos(double x) {
  if (x == 0) {
    return 1;
  }
  if (x.abs() >= 3) {
    return 0;
  }
  final pie = x * math.pi;
  return 3 * math.sin(pie) * math.sin(pie / 3) / (pie * pie);
}

/// One channel out of a resample, rounded and held to what a byte holds.
int _channel(num value) => value.round().clamp(0, 255);

/// A raw RGBA square as an image, so a light can be drawn over it and the
/// result encoded.
Future<ui.Image> _imageOf(Uint8List rgba, int size) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(rgba);
  try {
    final descriptor = ui.ImageDescriptor.raw(buffer, width: size, height: size, pixelFormat: ui.PixelFormat.rgba8888);
    try {
      final codec = await descriptor.instantiateCodec();
      try {
        return (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
    } finally {
      descriptor.dispose();
    }
  } finally {
    buffer.dispose();
  }
}

/// A `.ico` whose entries are PNGs rather than DIBs: Vista onwards reads both,
/// and PNG entries keep the file to one encoder.
Uint8List _iconOf(List<Uint8List> frames) {
  final header = ByteData(6 + 16 * frames.length);
  void u8(int offset, int value) => header.setUint8(offset, value);
  void u16(int offset, int value) => header.setUint16(offset, value, Endian.little);
  void u32(int offset, int value) => header.setUint32(offset, value, Endian.little);
  u16(2, 1);
  u16(4, frames.length);
  var offset = header.lengthInBytes;
  for (final (index, frame) in frames.indexed) {
    final entry = 6 + 16 * index;
    u8(entry, _iconSizes[index]);
    u8(entry + 1, _iconSizes[index]);
    u16(entry + 4, 1);
    u16(entry + 6, 32);
    u32(entry + 8, frame.length);
    u32(entry + 12, offset);
    offset += frame.length;
  }
  final file = BytesBuilder()..add(header.buffer.asUint8List());
  frames.forEach(file.add);
  return file.takeBytes();
}

/// The PNG frames an icon file carries, in directory order.
List<({int size, Uint8List png})> _iconFrames(Uint8List bytes) {
  final header = ByteData.sublistView(bytes);
  expect(header.getUint16(2, Endian.little), 1, reason: 'not an icon file');
  final frames = <({int size, Uint8List png})>[];
  for (var entry = 6; entry < 6 + 16 * header.getUint16(4, Endian.little); entry += 16) {
    final start = header.getUint32(entry + 12, Endian.little);
    final end = start + header.getUint32(entry + 8, Endian.little);
    frames.add((size: header.getUint8(entry), png: Uint8List.sublistView(bytes, start, end)));
  }
  return frames;
}

/// A PNG's pixels, premultiplied, row by row: the colour a tray blends,
/// which is also where a half-transparent pixel counts for what it shows.
Future<Uint8List> _pixels(Uint8List png) async {
  final codec = await ui.instantiateImageCodec(png);
  final image = (await codec.getNextFrame()).image;
  try {
    return (await image.toByteData())!.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

/// Two renders of one recipe differ by the engine's anti-aliasing of the
/// light, and by more than that as soon as the master or the composition
/// moves: the mean keeps the first honest, the count of far-off samples
/// catches a light a pixel over. Both are taken over premultiplied colour,
/// so a rim that turns white where it is a twentieth opaque counts for the
/// twentieth it shows and no more.
void _expectSamePixels(Uint8List shipped, Uint8List rendered, String label) {
  expect(shipped.length, rendered.length, reason: '$label is not the size the recipe renders');
  var total = 0;
  var far = 0;
  for (var index = 0; index < rendered.length; index += 1) {
    final distance = (shipped[index] - rendered[index]).abs();
    total += distance;
    if (distance > 16) {
      far += 1;
    }
  }
  final mean = total / rendered.length;
  final share = far / rendered.length;
  expect(mean, lessThan(2), reason: '$label drifted from the master (mean difference $mean)');
  expect(share, lessThan(0.005), reason: '$label drifted from the master ($share of samples far off)');
}
