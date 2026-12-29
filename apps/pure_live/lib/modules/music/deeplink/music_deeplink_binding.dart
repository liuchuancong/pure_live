import 'dart:async' show StreamSubscription, unawaited;

import 'package:app_links/app_links.dart';
import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart' show BuildContext;
import 'package:go_router/go_router.dart' show GoRouter;
import 'package:pure_live/app/logging/app_log.dart';
import 'package:pure_live/app/navigation/shell_navigation.dart'
    show resolveModuleNavItem, shellSelectionBridgeProvider;
import 'package:pure_live/app/providers/providers.dart' show selectedModuleProvider, selectedNavItemProvider;
import 'package:pure_live/app/routing/navigation/root_navigator.dart' show rootNavigatorKey;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/modules/music/deeplink/music_deeplink.dart';
import 'package:pure_live/shared/shared.dart' show AppModule, NavigationItem;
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

  /// Mirrors `openModuleLanding` with this long-lived [Ref] (which is not a
  /// `WidgetRef`): switches the shell selection and brings the shell route to
  /// the front when a pushed route currently covers it.
  void _openMusicLandingInShell(BuildContext context, NavigationItem item) {
    final target = resolveModuleNavItem(AppModule.music, item);
    _ref.read(selectedModuleProvider.notifier).select(AppModule.music);
    _ref.read(selectedNavItemProvider.notifier).select(target);
    _ref.read(shellSelectionBridgeProvider).select(AppModule.music, target);
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    if (router.routeInformationProvider.value.uri.path != RouteNames.popular) {
      router.go(RouteNames.popular);
    }
  }

  Future<void> _handle(Uri link) async {
    // The stream is every scheme the app registers: purelive:// and the
    // auth callback ride it too, and a link the module does not speak is
    // simply not the module's to answer — the parser would toast its
    // invalid-link verdict at every purelive:// room otherwise.
    if (link.scheme != 'lxmusic') return;
    MusicDeeplinkAction? parsed;
    try {
      parsed = parseMusicDeeplink(link.toString());
    } on Object {
      parsed = null;
    }
    final message = await handleMusicDeeplink(_ref, link.toString());

    if (message != null) {
      appLog.forCategory('music.deeplink').warning('the link was rejected', fields: {'reason': message});
      // A tap in a running app that ends in silence reads as a dead link;
      // the message exists precisely so something can show it.
      final context = rootNavigatorKey.currentContext;
      if (context != null && context.mounted) {
        showDsToast(context: context, title: message, status: DsStatus.danger);
      }
      return;
    }

    final action = parsed;
    final context = rootNavigatorKey.currentContext;
    if (action == null || context == null || !context.mounted) return;
    switch (action) {
      case MusicDeeplinkSearch():
        // `executeMusicDeeplink` already handed the word to
        // `musicSearchHandoffProvider`; land on the library search view that
        // consumes it (`NavigationItem.music` maps to `MusicView.library`).
        _openMusicLandingInShell(context, NavigationItem.music);
      case MusicDeeplinkOpenSonglist(:final sourceId, :final id):
        // Open the songlist detail route carrying its own sourceId — never a
        // stub on the default source — and keep the songlists shelf beneath it.
        _openMusicLandingInShell(context, NavigationItem.musicSonglist);
        final router = GoRouter.maybeOf(context);
        if (router != null) {
          unawaited(router.push(RouteNames.musicPlaylistFor(sourceId: sourceId, playlistId: id)));
        }
      case MusicDeeplinkPlay():
      case MusicDeeplinkSearchPlay():
      case MusicDeeplinkPlaySonglist():
      case MusicDeeplinkPlayer():
        // Playback links act on the engine in place and stay where they are.
        break;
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
