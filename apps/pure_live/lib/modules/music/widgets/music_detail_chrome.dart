import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/module_route_chrome.dart';
import 'package:pure_live/modules/music/widgets/music_now_playing_bar.dart' show MusicNowPlayingBar;
import 'package:pure_live/shared/shared.dart' show AppModule, NavigationItem;

/// The single chrome wrapper for a pushed LX music detail/sub page: one
/// `ModuleRouteChrome` bar, one scrolling body, and the mini now-playing bar
/// docked below it (with `publishTray: false` because the shell's bar beneath
/// this route already owns tray publishing). Never wraps another
/// `WindowChromeFrame` or `PageHeader`.
Widget buildMusicDetailRouteShell({
  required String title,
  required Widget body,
  NavigationItem navItem = NavigationItem.musicSonglist,
  VoidCallback? onBack,
  List<Widget> actions = const <Widget>[],
}) {
  return ModuleRouteChrome(
    module: AppModule.music,
    navItem: navItem,
    title: title,
    onBack: onBack,
    actions: actions,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: body),
        const MusicNowPlayingBar(publishTray: false),
      ],
    ),
  );
}

/// Centers [child] in the available viewport when it fits and scrolls it
/// safely when the window is short (phone landscape, keyboard open).
Widget musicScrollableCenter(Widget child) {
  return LayoutBuilder(
    builder: (context, constraints) {
      final minH = constraints.maxHeight.isFinite
          ? (constraints.maxHeight - DsSpace.s32 > 0 ? constraints.maxHeight - DsSpace.s32 : 0.0)
          : 0.0;
      return SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minH),
          child: Center(child: child),
        ),
      );
    },
  );
}

/// An unsupported-capability state with one-tap switch buttons to sources
/// that really carry the capability (or [extraActions] when no source switch
/// applies).
Widget musicCapabilityUnsupportedState({
  required BuildContext context,
  required DsIconData icon,
  required String title,
  String? description,
  List<Widget> sourceActions = const <Widget>[],
  List<Widget> extraActions = const <Widget>[],
}) {
  final t = context.t;
  return musicScrollableCenter(
    DsEmptyState(
      icon: DsIcon(icon),
      title: Text(title),
      description: Text(description ?? t.music.capabilitySwitchHint),
      actions: [...sourceActions, ...extraActions],
    ),
  );
}
