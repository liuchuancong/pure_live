import 'dart:typed_data' show Uint8List;

import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'background_frames.g.dart';

/// The last frame the wallpaper video decoded, so the tone can be read off
/// it. Keyed by uri: a frame of the previous clip says nothing about the one
/// playing now.
@Riverpod(keepAlive: true)

final class BackgroundVideoFrame extends _$BackgroundVideoFrame {
  @override
  ({String uri, Uint8List bytes})? build() => null;

  /// Publishes [bytes] as the frame of [uri].
  void publish(String uri, Uint8List bytes) => state = (uri: uri, bytes: bytes);
}
