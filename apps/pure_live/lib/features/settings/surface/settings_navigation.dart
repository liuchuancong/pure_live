import 'dart:async' show unawaited;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:live_platform/live_platform.dart' show FormFactor;

import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/surface/settings_sections.dart';
import 'package:pure_live/shared/shared.dart' show NavigationItem, isTabletSized, kBottomBarBreakpoint;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'settings_navigation.g.dart';

/// Whether settings navigate as a stack of their own — the categories page,
/// then the category's sections, then a section — rather than swapping the
/// centre pane in place.
///
/// The shell decides, not the platform: the phone shell has no settings
/// sidebar, so a desktop window shrunk under the bottom bar takes the same
/// stack instead of a pane whose siblings it cannot reach. TV keeps the
/// desktop shell, so it keeps the pane.
bool settingsStacksRoutes(BuildContext context, {required FormFactor formFactor, required bool desktopProfile}) {
  if (formFactor == FormFactor.tv) return false;
  final size = MediaQuery.sizeOf(context);
  final tablet = (formFactor == FormFactor.phone || formFactor == FormFactor.tablet) && isTabletSized(size);
  if (tablet) return false;
  if (!desktopProfile) return true;
  return size.width < kBottomBarBreakpoint.breakpoint;
}

/// The pane a `SettingsChildEntry` came from when it opens a shared section
/// that has no declared `parentSection` (e.g. hongguo's `picture`/`quality`
/// rows); per container/window.
@Riverpod(keepAlive: true, name: 'settingsChildOriginProvider')
final class SettingsChildOriginNotifier extends _$SettingsChildOriginNotifier {
  @override
  SettingsSection? build() => null;

  void set(SettingsSection? value) {
    if (state != value) state = value;
  }
}

/// Opens [section] as the surface's page. Its category comes from the
/// registry, so the sidebar, the category page and the breadcrumb agree on
/// where the page sits.
void openSettingsSection(WidgetRef ref, SettingsSection section) {
  ref.read(settingsChildOriginProvider.notifier).set(null);
  final groups = navigationOf(ref.read(selectedModuleProvider)).settingsGroups;
  final group = settingsGroupOf(groups, section);
  if (group != null) ref.read(settingsCategoryProvider.notifier).setCategoryKey(group.labelKey);
  ref.read(settingsSectionProvider.notifier).setSection(section);
  ref.read(settingsSectionOpenProvider.notifier).setOpen(true);
}

/// Shows [categoryKey]'s own page: its list of sections.
void openSettingsCategory(WidgetRef ref, String categoryKey) {
  ref.read(settingsCategoryProvider.notifier).setCategoryKey(categoryKey);
  ref.read(settingsSectionOpenProvider.notifier).setOpen(false);
}

/// Leaves a section page upward: back to its parent section, or back to the
/// pane that opened it via `SettingsChildEntry` when that page is a shared
/// section without a fixed `parentSection`. Only when neither applies does it
/// close the section to the category level.
void closeSettingsSection(WidgetRef ref) {
  final origin = ref.read(settingsChildOriginProvider);
  if (origin != null && ref.read(settingsSectionOpenProvider)) {
    openSettingsSection(ref, origin);
    return;
  }
  ref.read(settingsSectionOpenProvider.notifier).setOpen(false);
}

/// Opens [section] from a page inside a category: a shell without the
/// settings sidebar shows it as a pushed page, the desktop pane switches in
/// place.
void openSettingsChild(BuildContext context, WidgetRef ref, SettingsSection section) {
  final fromOpen = ref.read(settingsSectionOpenProvider);
  final fromSection = fromOpen ? ref.read(settingsSectionProvider).canonical : null;
  openSettingsSection(ref, section);
  if (section.canonical.parentSection == null && fromSection != null && fromSection != section.canonical) {
    ref.read(settingsChildOriginProvider.notifier).set(fromSection);
  }
  final runtime = ref.read(platformRuntimeProvider).environment.runtime;
  final stacked = settingsStacksRoutes(
    context,
    formFactor: runtime.formFactor,
    desktopProfile: ref.read(deviceProfileProvider).isDesktop,
  );
  if (stacked) {
    unawaited(context.push(SettingsSectionRoute(section: section.name).location));
  }
}

/// Opens [section] from a page outside the settings surface: a room's shield
/// gear, a recorder's settings door, a module page's settings row. The pane
/// its selection lands on is behind this page, not in front of it, so the
/// section travels as a pushed page that stands wherever the surface would
/// otherwise retire it — the viewer reads the pane only after stepping back.
void openSettingsSectionStandalone(BuildContext context, WidgetRef ref, SettingsSection section) {
  openSettingsSection(ref, section);
  settingsSectionStandsAlone = true;
  unawaited(context.push(SettingsSectionRoute(section: section.name).location));
}

/// Leaves the settings surface for [item]'s own module page.
///
/// Settings owns the choices a module makes — lanes, quality, the folder — and
/// a pane that also drew the module's list gave one thing two entrances, the
/// weaker one: the page has the table, the filters and the batch verbs, and a
/// settings row cannot hold them. The summary stays here as one line that says
/// how much is queued and names the folder; the press hands the rest to the
/// module, the same way the module's own door hands settings over.
void openModuleItem(BuildContext context, WidgetRef ref, NavigationItem item) {
  ref.read(selectedNavItemProvider.notifier).select(item);
  // Settings closes to its categories on the next visit, rather than reopening
  // on the pane that just sent the viewer away from it.
  ref.read(settingsSectionOpenProvider.notifier).setOpen(false);
  // Settings may sit more than one page above the shell: a child section (the
  // download managers) stacks a category's pane and its own page, and a pane
  // surface can carry one standalone section. The module's page is under all
  // of them, so leaving for it pops everything above the shell — a single pop
  // would land on the settings pane that just sent the viewer away, with the
  // bottom bar already naming the module. With nothing pushed (the desktop
  // pane surface) there is nothing to pop and the content follows the
  // selection on its own.
  if (Navigator.of(context).canPop()) Navigator.of(context).popUntil((route) => route.isFirst);
}
