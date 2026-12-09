import 'dart:typed_data';

import 'package:brotli_neo/brotli_neo.dart';

/// Decodes one complete Brotli stream (RFC 7932).
///
/// Throws [FormatException] when the input is invalid or the decompressed
/// output exceeds [maxOutput].
///
/// The bound is enforced by the decoder itself, so the buffer it allocates
/// never exceeds [maxOutput] — unlike the v2 codec, which only checked the
/// length after decompressing.
Uint8List brotliDecode(List<int> data, {int? maxOutput}) {
  if (maxOutput != null) {
    RangeError.checkNotNegative(maxOutput, 'maxOutput');
  }

  try {
    return const BrotliCodec().decode(data, maxOutputLength: maxOutput);
  } on FormatException {
    rethrow;
  } on Object catch (error) {
    throw FormatException('Invalid Brotli stream: $error');
  }
}
