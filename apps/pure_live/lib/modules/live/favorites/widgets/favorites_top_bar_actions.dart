import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_head_actions.dart' show HeadVerb;
import 'package:pure_live/modules/live/favorites/data/favorite_rules.dart';
import 'package:pure_live/modules/live/favorites/data/favorites_view.dart';
import 'package:pure_live/shared/shared.dart';

final class FavoritesPlatformChoice extends ConsumerWidget {
  const FavoritesPlatformChoice({required this.rooms, required this.view, required this.onChanged, super.key});

  final List<LiveRoom> rooms;
  final FavoritesView view;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final tabs = followPlatformTabs(rooms, ref.read(sitesDisplayProvider.notifier).visibleIds());
    final current = tabs.contains(view.platform) ? view.platform : kAllPlatforms;
    return HeadVerb(
      icon: DsIcons.antenna,
      label: t.common.switchPlatform,
      onPressed: () => unawaited(
        showPlatformPickerPanel(
          context,
          platforms: [kAllPlatforms, ...tabs],
          current: current,
          iconOf: (id) => id == kAllPlatforms ? null : localizedSiteIcon(ref.read(sitesProvider).getById(id), size: 32),
          nameOf: (id) {
            if (id == kAllPlatforms) return t.favorites.statusAll;
            final site = ref.read(sitesProvider).getById(id);
            return site == null ? id : localizedSiteName(site);
          },
          onChanged: onChanged,
          onManagePlatforms: () => openSettingsSectionStandalone(context, ref, SettingsSection.sitesDisplay),
          countOf: (id) => followCount(rooms, platform: id == kAllPlatforms ? null : id, group: view.group),
        ),
      ),
    );
  }
}
