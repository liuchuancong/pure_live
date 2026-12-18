import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:desen_ui/desen_ui.dart';

import 'package:pure_live/app/logging/app_log.dart';
import 'package:pure_live/app/routing/navigation/root_navigator.dart' show rootNavigatorKey;
import 'package:pure_live/modules/music/deeplink/music_deeplink.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'music_deeplink_binding.g.dart';

/// Delivers `lxmusic://` links from the operating system to the music
/// dispatcher (see [MusicDeeplinkBinding] below).
///
/// The OS hands the app one link at cold start and any number while running;
/// app_links folds both into one stream, which this binding forwards to
/// `handleMusicDeeplink`. A failed link says why when there is a window to
/// say it in (the messages are viewer sentences, the same localized ink the
/// pages toast) and logs either way — a cold start has no overlay yet, so
/// the log is all it gets.
final class MusicDeeplinkBinding {
  /// Creates the binding; the ref lives for the process (the app root starts
  /// this once and never disposes it).
  MusicDeeplinkBinding(this._ref);

  final Ref _ref;
  StreamSubscription<Uri>? _links;

  /// Arms the listener. Safe to call again; the first call wins.
  void start() {
    _links ??= AppLinks().uriLinkStream.listen(
      _handle,
      onError: (Object error) {
        appLog.forCategory('music.deeplink').warning('the link stream failed', fields: {'error': '$error'});
      },
    );
  }

  Future<void> _handle(Uri link) async {
    // The stream is every scheme the app registers: purelive:// and the
    // auth callback ride it too, and a link the module does not speak is
    // simply not the module's to answer — the parser would toast its
    // invalid-link verdict at every purelive:// room otherwise.
    if (link.scheme != 'lxmusic') return;
    final message = await handleMusicDeeplink(_ref, link.toString());

    if (message != null) {
      appLog.forCategory('music.deeplink').warning('the link was rejected', fields: {'reason': message});
      // A tap in a running app that ends in silence reads as a dead link;
      // the message exists precisely so something can show it.
      final context = rootNavigatorKey.currentContext;
      if (context != null && context.mounted) {
        showDsToast(context: context, title: message, status: DsStatus.danger);
      }
    }
  }

  /// Releases the stream; the process root calls this on shutdown only.
  void dispose() {
    unawaited(_links?.cancel());
    _links = null;
  }
}

/// The process-wide deeplink binding, started by the app root.
@Riverpod(keepAlive: true)
MusicDeeplinkBinding musicDeeplinkBinding(Ref ref) {
  final binding = MusicDeeplinkBinding(ref);
  ref.onDispose(binding.dispose);
  return binding;
}
