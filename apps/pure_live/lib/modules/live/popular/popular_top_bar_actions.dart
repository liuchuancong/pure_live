import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_head_actions.dart' show HeadVerb;
import 'package:pure_live/modules/live/popular/popular_controller.dart';
import 'package:pure_live/shared/shared.dart';

final class PopularPlatformChoice extends ConsumerWidget {
  const PopularPlatformChoice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final platform = ref.watch(popularSiteProvider);
    ref
      ..watch(sitesDisplayProvider)
      ..watch(sitesOrderProvider);
    final ids = ref.watch(popularCatalogProvider.notifier).platformIds();
    final names = {for (final site in ref.watch(sitesProvider).all) site.manifest.id: localizedSiteName(site)};
    return HeadVerb(
      icon: DsIcons.antenna,
      label: context.t.common.switchPlatform,
      onPressed: () => unawaited(
        showPlatformPickerPanel(
          context,
          platforms: ids,
          current: platform,
          iconOf: (id) => localizedSiteIcon(ref.read(sitesProvider).getById(id), size: 32),
          nameOf: (id) => names[id] ?? id,
          onChanged: (id) {
            ref.read(popularSiteProvider.notifier).selected = id;
            unawaited(ref.read(popularCatalogProvider.notifier).open(id));
          },
          onManagePlatforms: () => openSettingsSectionStandalone(context, ref, SettingsSection.sitesDisplay),
        ),
      ),
    );
  }
}
