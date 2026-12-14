import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:pure_live/l10n/translations.dart' show Translations;

/// The app's content types: one shell, one navigation per type. The app
/// switcher ("Pure Live" at the sidebar's head) lists them; choosing one
/// swaps the sidebar's business menu and the content area for that type's
/// own — the window and its chrome stay.
enum AppModule {
  /// Live streaming: the first module, the one every other waits on.
  live(DsIcons.tv, Color(0xFF0B84F3), 'assets/modules/live.png'),

  /// IPTV: channels, the guide and the channel library.
  iptv(DsIcons.tvMinimalPlay, Color(0xFF7C5CFC), 'assets/modules/iptv.png'),

  /// Video on demand (bilibili and friends).
  vod(DsIcons.clapperboardPlay, Color(0xFFFB7299), 'assets/modules/vod.png'),

  /// The Huya video site, its own module beside the Bilibili station.
  huya(DsIcons.videoSparkle, Color(0xFFFF9600), 'assets/modules/huya.png'),

  /// The music module.
  music(DsIcons.discMusic, Color(0xFFFF9F2E), 'assets/modules/music.png'),

  /// The Bilibili music library module, coexisting beside lx-music.
  biliMusic(DsIcons.headphones, Color(0xFF00A1D6), 'assets/modules/bilimusic.png'),

  /// The hongguo station (短剧 · 漫剧 · AI短剧), served by its companion
  /// service.
  hongguo(DsIcons.clapperboardHeart, Color(0xFFED4054), 'assets/modules/hongguo.png');

  AppModule(this.icon, this.tile, this.iconAsset);

  /// The module's glyph: the breadcrumb's small mark, and the mark the
  /// switcher falls back to when the brand icon cannot be read.
  final DsIconData icon;

  /// The tint of the module's fallback tile in the app switcher.
  final Color tile;

  /// The brand's own icon (the Pure Live television for live, the station's
  /// mark for the rest), as the app switcher shows it.
  final String iconAsset;

  /// The module's localized name.
  String label(Translations t) => switch (this) {
    AppModule.live => t.common.moduleLive,
    AppModule.iptv => t.common.moduleIptv,
    AppModule.vod => t.common.moduleVod,
    AppModule.huya => t.common.moduleHuya,
    AppModule.music => t.common.moduleMusic,
    AppModule.biliMusic => t.common.moduleBiliMusic,
    AppModule.hongguo => t.common.moduleHongguo,
  };
}
