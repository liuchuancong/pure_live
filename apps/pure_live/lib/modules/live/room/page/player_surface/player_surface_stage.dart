part of 'player_surface.dart';

/// The room's own cover behind a picture that is not there.
///
/// It is the same image the feed and the follow list show, so a viewer who
/// opened this room recognises it; its extracted colour washes keep the
/// state's text legible without a second dark card on top of it.
final class _RoomCoverBackdrop extends StatelessWidget {
  const _RoomCoverBackdrop({required this.room});

  final LiveRoom room;

  @override
  Widget build(BuildContext context) {
    final cover = room.content.coverUrl.trim();
    if (cover.isEmpty) return const SizedBox.shrink();
    return _AmbientBackdrop(art: cover);
  }
}

/// The art a portrait frame sits over: the room's cover, else the streamer's
/// avatar (the reference's chain after its one platform's blurred frame, which
/// no site here sends). Empty when the room has neither.
String _ambientArtOf(LiveRoom? room) {
  if (room == null) return '';
  final cover = room.content.coverUrl.trim();
  if (cover.isNotEmpty) return cover;
  return (room.anchor?.avatarUrl ?? '').trim();
}

/// The largest box of [ratio] (width over height) inside [box]: where a frame
/// fitted whole lands.
Size _containedSize(double ratio, Size box) {
  final byHeight = box.height * ratio;
  return byHeight <= box.width ? Size(byHeight, box.height) : Size(box.width, box.width / ratio);
}

/// The picture, over the room's own art when [art] is given (the reference's
/// ambient presentation of a portrait stream).
///
/// The engine paints its own black around a fitted frame, so art stacked
/// behind a view the size of the stage would never be seen. The view is sized
/// to the frame's own shape instead — the engine then has no bars left to
/// paint — and the art takes the stage around it. Without art, or before the
/// engine reports a shape, the view keeps the stage's full size, so the
/// viewer's fit decides how the frame meets it exactly as before.
///
/// The tree keeps one shape whichever of the two it draws: a view that moved
/// in and out of a wrapper would rebuild the engine's surface every time the
/// frame's shape arrived or changed.
final class _AmbientPicture extends StatelessWidget {
  const _AmbientPicture({required this.player, required this.art, required this.child});

  /// The player whose frame's shape the view follows.
  final PlayerHandle player;

  /// The art behind the frame; empty for none.
  final String art;

  /// The view itself.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final geometry = player.geometryController;
    // The stream only says when to look again; the shape is read from the
    // controller itself, so a player handed over mid-subscription is never
    // drawn with the previous player's shape.
    return StreamBuilder<GeometryState>(
      stream: geometry.state,
      builder: (context, _) {
        final state = geometry.current;
        final ratio = state.hasVideo ? state.aspectRatio : 0.0;
        final framed = art.isNotEmpty && ratio > 0 && ratio.isFinite;
        return Stack(
          fit: StackFit.expand,
          children: [
            _AmbientBackdrop(art: framed ? art : ''),
            LayoutBuilder(
              builder: (context, constraints) {
                final box = constraints.biggest;
                final size = framed ? _containedSize(ratio, box) : box;
                return Center(
                  child: SizedBox(width: size.width, height: size.height, child: child),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

/// The room's own art behind a portrait/landscape frame.
///
/// Measured once per art URL into a 7×7 colour grid: the stage paints those
/// 49 spatial tones as a smooth vertex-colour mesh (darkened toward the
/// stage) under the shared veil, instead of blowing a tiny blurred image
/// across the whole area.
final class _AmbientBackdrop extends StatefulWidget {
  const _AmbientBackdrop({required this.art});

  /// The image's address; empty leaves the stage its own black.
  final String art;

  @override
  State<_AmbientBackdrop> createState() => _AmbientBackdropState();
}

final class _AmbientBackdropState extends State<_AmbientBackdrop> {
  static const Color _base = Color(0xFF0B0D10);

  late Future<List<Color>?> _palette = _ambientPaletteFor(widget.art);

  @override
  void didUpdateWidget(covariant _AmbientBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.art != widget.art) _palette = _ambientPaletteFor(widget.art);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.art.isEmpty) return const SizedBox.shrink();
    // Clipped to the stage: the mesh must never paint over the chat column or
    // the room card beside it.
    return RepaintBoundary(
      child: ClipRect(
        child: FutureBuilder<List<Color>?>(
          future: _palette,
          builder: (context, snapshot) {
            final colors = snapshot.data;
            if (colors == null || colors.length < _kAmbientGrid * _kAmbientGrid) {
              return const ColoredBox(color: _base);
            }
            return Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(painter: _AmbientMeshPainter(colors)),
                const ColoredBox(color: OnVideoColors.veil),
              ],
            );
          },
        ),
      ),
    );
  }
}

const int _kAmbientGrid = 7;
final Map<String, Future<List<Color>?>> _ambientPaletteCache = <String, Future<List<Color>?>>{};

Future<List<Color>?> _ambientPaletteFor(String art) {
  if (art.isEmpty) return Future<List<Color>?>.value();
  final cached = _ambientPaletteCache[art];
  if (cached != null) return cached;
  if (_ambientPaletteCache.length >= 48) {
    _ambientPaletteCache.remove(_ambientPaletteCache.keys.first)?.ignore();
  }
  final future = _analyzeAmbientPalette(art);
  _ambientPaletteCache[art] = future;
  return future;
}

Future<List<Color>?> _analyzeAmbientPalette(String art) async {
  final provider = ResizeImage.resizeIfNeeded(64, null, cachedImage(art, policy: ImageCachePolicies.albumCover));
  final stream = provider.resolve(ImageConfiguration.empty);
  final completer = Completer<ui.Image>();
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      if (!completer.isCompleted) completer.complete(info.image);
    },
    onError: (error, stack) {
      if (!completer.isCompleted) completer.completeError(error, stack);
    },
  );
  stream.addListener(listener);
  try {
    final image = await completer.future.timeout(const Duration(seconds: 4));
    final data = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    if (data == null) return null;
    return _ambientGridFromBytes(data, image.width, image.height);
  } on Object {
    // A picture that will not load leaves the stage its base dark tone; the
    // cached failure is dropped so a later visit can retry it.
    _ambientPaletteCache.remove(art)?.ignore();
    return null;
  } finally {
    stream.removeListener(listener);
  }
}

/// Averages straight-alpha RGBA pixels into a 7×7 grid of darkened tones,
/// composited over the stage's base colour first.
List<Color> _ambientGridFromBytes(ByteData data, int width, int height) {
  const n = _kAmbientGrid;
  const base = _AmbientBackdropState._base;
  const baseR = 11.0;
  const baseG = 13.0;
  const baseB = 16.0;
  final colors = <Color>[];
  for (var row = 0; row < n; row++) {
    final y0 = row * height ~/ n;
    final y1 = math.min(height, math.max(y0 + 1, (row + 1) * height ~/ n));
    for (var col = 0; col < n; col++) {
      final x0 = col * width ~/ n;
      final x1 = math.min(width, math.max(x0 + 1, (col + 1) * width ~/ n));
      var r = 0.0;
      var g = 0.0;
      var b = 0.0;
      var count = 0;
      for (var y = y0; y < y1; y++) {
        for (var x = x0; x < x1; x++) {
          final offset = (y * width + x) * 4;
          final alpha = data.getUint8(offset + 3) / 255;
          r += data.getUint8(offset) * alpha + baseR * (1 - alpha);
          g += data.getUint8(offset + 1) * alpha + baseG * (1 - alpha);
          b += data.getUint8(offset + 2) * alpha + baseB * (1 - alpha);
          count++;
        }
      }
      if (count == 0) {
        colors.add(base);
        continue;
      }
      final average = Color.from(
        alpha: 1,
        red: (r / count).clamp(0, 255) / 255,
        green: (g / count).clamp(0, 255) / 255,
        blue: (b / count).clamp(0, 255) / 255,
      );
      colors.add(Color.lerp(average, base, 0.45)!);
    }
  }
  return colors;
}

/// Paints the 7×7 tones as one smooth interpolated mesh across the stage.
final class _AmbientMeshPainter extends CustomPainter {
  const _AmbientMeshPainter(this.colors);

  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    const n = _kAmbientGrid;
    if (colors.length < n * n || size.isEmpty) return;
    final positions = <Offset>[
      for (var row = 0; row < n; row++)
        for (var col = 0; col < n; col++) Offset(col * size.width / (n - 1), row * size.height / (n - 1)),
    ];
    final indices = <int>[];
    for (var row = 0; row < n - 1; row++) {
      for (var col = 0; col < n - 1; col++) {
        final i = row * n + col;
        indices.addAll(<int>[i, i + 1, i + n, i + 1, i + n + 1, i + n]);
      }
    }
    final vertices = ui.Vertices(ui.VertexMode.triangles, positions, colors: colors, indices: indices);
    // BlendMode.dst keeps the per-vertex colours only.
    canvas.drawVertices(vertices, BlendMode.dst, Paint());
  }

  @override
  bool shouldRepaint(covariant _AmbientMeshPainter oldDelegate) => oldDelegate.colors != colors;
}

/// What a vertical drag on the picture changes, decided where it began.
enum _PictureDrag {
  /// The volume, or on the left half the screen's brightness.
  adjust,

  /// The portrait full screen's middle third: the next or the previous room.
  switchRoom,

  /// The portrait full screen's lowest band: back to the page's own layout.
  restore,
}

extension _PlayerSurfaceStageParts on _PlayerSurfaceState {
  /// The TV room's key scope: the one stop that holds the keyboard when no
  /// control does, so the remote's Up and Down switch rooms instead of
  /// dying on the picture. The pointer builds pass through.
  Widget _tvScope(Widget child) {
    if (!widget.keepControls) return child;
    return Focus(focusNode: _scopeFocus, autofocus: true, onKeyEvent: _onScopeKey, child: child);
  }
}

/// The veil over a picture state's backdrop.
///
/// `cover` normally means "this state has the room's picture to show", so the
/// veil is lighter when the cover is actually drawn — otherwise the image would
/// be there only to be hidden. Every other level is the same dark the state has
/// always used.
Color _veilOf(RoomPictureDim dim, {required bool withCover}) => switch (dim) {
  RoomPictureDim.none => OnVideoColors.clear,
  RoomPictureDim.light => OnVideoColors.dimLight,
  RoomPictureDim.heavy => OnVideoColors.scrim,
  RoomPictureDim.cover => withCover ? OnVideoColors.paneGlass : OnVideoColors.coverDimHeavy,
};
