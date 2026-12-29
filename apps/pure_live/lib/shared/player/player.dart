/// Shared playback pieces: the background-playback gate, the fullscreen
/// orientation rule, the bundled emoticon atlas, the DLNA cast picker and
/// the overlay pieces every player draws over its picture.
library;

export 'background/background_playback_gate.dart';
export 'cast/cast_dialog.dart';
export 'control_bar/media_bar_button.dart';
export 'control_bar/player_bar_choice.dart';
export 'control_bar/player_bar_tier.dart';
export 'control_bar/player_control_bar.dart';
export 'control_bar/player_rate_label.dart';
export 'danmaku/barrage_config.dart';
export 'danmaku/compact_danmaku_metrics.dart' show CompactDanmakuMetrics;
export 'danmaku/emoji_atlas_loader.dart' show loadEmojiAtlas, registerDanmakuEmoji;
export 'danmaku/player_danmaku_quick_controls.dart';
export 'gestures/player_picture_gestures.dart';
export 'layout/playback_layout.dart';
export 'overlay/chrome_auto_hide.dart';
export 'overlay/on_video_colors.dart';
export 'overlay/player_gesture_tip.dart';
export 'overlay/player_glass_card.dart';
export 'overlay/player_more_container.dart';
export 'overlay/player_overlay.dart';
export 'overlay/player_rail_drawer.dart';
export 'overlay/player_rail_head.dart';
export 'overlay/player_stage_top_bar.dart';
export 'overlay/player_title_strip.dart';
export 'pip/floating_video.dart';
export 'pip/fullscreen_orientation.dart';
export 'pip/player_pip_chrome.dart';
export 'pip/player_small_window.dart';
export 'recording/recording_indicator.dart';
export 'scene/player_ambient_backdrop.dart';
export 'scene/player_picture_notice.dart';
export 'scene/player_stage_scene.dart';
export 'screenshot/player_screenshot.dart';
export 'seek/player_seek_bar.dart';
export 'seek/player_seek_layer.dart';
export 'shortcuts/player_shortcuts_sheet.dart';
export 'shortcuts/player_shortcuts_table.dart';
export 'stats/player_stats_overlay.dart';
export 'teardown/player_teardown.dart';
export 'transport/player_transport_edges.dart';
export 'volume/player_volume_hud.dart';
