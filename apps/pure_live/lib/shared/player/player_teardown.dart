import 'package:media_core/media_core.dart';

/// Silences a handle the moment its page lets it go, bypassing a slow open's
/// command queue so its audio cannot continue over the next page.
Future<void> silencePlayer(PlayerHandle handle) async {
  try {
    await handle.silenceNow();
    await handle.pause();
  } on Object {
    // Already gone.
  }
}
