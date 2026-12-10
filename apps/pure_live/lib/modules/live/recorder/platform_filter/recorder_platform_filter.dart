import 'package:pure_live/shared/shared.dart' show kAllPlatforms;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'recorder_platform_filter.g.dart';

/// The platform the recorder centre's lists are cut to: the subscriptions and
/// the recorded files both read this one choice, and the picker offers the
/// union of the sites the two hold, so a site either page holds is pickable
/// from either page. 'all' is every site. Only the centre answers to it — a
/// module's own recordings page (IPTV) reads it nowhere.
@Riverpod(keepAlive: true, name: 'recorderPlatformFilterProvider')
final class RecorderPlatformFilterController extends _$RecorderPlatformFilterController {
  @override
  String build() => kAllPlatforms;

  /// Shows one site's rows.
  // ignore: use_setters_to_change_properties
  void select(String id) => state = id;
}
