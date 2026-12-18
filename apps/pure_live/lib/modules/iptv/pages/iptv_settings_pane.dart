import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:pure_live/app/app.dart' show platformRuntimeProvider;
import 'package:pure_live/features/settings/surface/settings_child_entry.dart' show SettingsChildEntry;
import 'package:pure_live/features/settings/surface/settings_sections.dart';
import 'package:pure_live/features/settings/surface/settings_widgets.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/iptv/browse/iptv_browse_settings.dart';
import 'package:pure_live/modules/iptv/user_agent/iptv_user_agent.dart' show iptvUserAgentProvider;
import 'package:pure_live/modules/iptv/views/iptv_group_rail.dart' show iptvGroupLabel, iptvGroupsListed;
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// The IPTV module's own settings: the network identity its imports and
/// playback use, and the subpages for channel display and group visibility.
/// Subscription imports and update policy live in the source manager.
final class IptvSettingsPane extends ConsumerStatefulWidget {
  /// The pane shown under Settings → IPTV.
  const IptvSettingsPane({super.key});

  @override
  ConsumerState<IptvSettingsPane> createState() => _IptvSettingsPaneState();
}

final class _IptvSettingsPaneState extends ConsumerState<IptvSettingsPane> {
  late final TextEditingController _userAgent = TextEditingController(text: ref.read(iptvUserAgentProvider));

  @override
  void dispose() {
    _userAgent.dispose();
    super.dispose();
  }

  /// The agent is saved on submission, not per keystroke: a half-typed
  /// string must not ride the module's next fetch, and the store does not
  /// need a write per key. Only the emptied field commits at once — the ✕
  /// and a delete-all both land here, and there is nothing left to mistype.
  void _changed(String value) {
    if (value.isEmpty) unawaited(ref.read(iptvUserAgentProvider.notifier).set(''));
  }

  Widget _userAgentField(Translations t) {
    // A TV build reads the field as text until OK: a live field eats the
    // remote's arrows for caret moves and the viewer could not leave it
    // (the sources search's same split).
    if (ref.watch(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv) {
      return TvInputField(
        controller: _userAgent,
        clearable: true,
        placeholder: t.iptv.customUserAgent,
        semanticLabel: t.iptv.customUserAgent,
        onChanged: _changed,
        onSubmitted: (value) => unawaited(ref.read(iptvUserAgentProvider.notifier).set(value)),
      );
    }
    return DsTextField(
      controller: _userAgent,
      clearable: true,
      placeholder: t.iptv.customUserAgent,
      onChanged: _changed,
      onSubmitted: (value) => unawaited(ref.read(iptvUserAgentProvider.notifier).set(value)),
      textInputAction: TextInputAction.done,
      semanticLabel: t.iptv.customUserAgent,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    // The user agent travels with every remote fetch the module makes —
    // playlists as much as guides — so it stands apart from the schedule.
    final networkSection = DsListSection(
      header: Text(t.settings.iptvNetwork),
      children: [
        SettingsConfigRow(
          leading: const DsIcon(DsIcons.user),
          title: t.iptv.customUserAgent,
          description: t.iptv.customUserAgentDesc,
          controlWidth: 280,
          control: _userAgentField(t),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        networkSection,
        DsListSection(
          header: Text(t.settings.iptvSections),
          children: [
            const SettingsChildEntry(child: SettingsSection.iptvBrowse),
            const SettingsChildEntry(child: SettingsSection.iptvGroups),
            // The app's own picture page: this module's player reads the
            // shared shape and the screen's wake, so the row leads to the page
            // carrying them — and it is named for what this module meets there,
            // since the room-only rows are kept out of sight (see PicturePane).
            SettingsChildEntry(
              child: SettingsSection.picture,
              title: t.settings.sharedPictureEntry,
              description: t.settings.sharedPictureEntryDesc,
            ),
            // The mute pair, the background switch and the seed volume are the
            // app's own, read by this module's player.
            SettingsChildEntry(
              child: SettingsSection.quality,
              title: t.settings.sharedSoundEntry,
              description: t.settings.sharedSoundEntryDesc,
            ),
          ],
        ),
      ],
    );
  }
}

/// The reference's own settings dialog, moved up into the module: the dial
/// number beside a channel, the direction the up and down keys walk, the
/// player's clock and the one line about what is on. Every switch lands on
/// the next frame — the pages read it where they paint.
final class IptvBrowsePane extends ConsumerWidget {
  /// The pane shown under Settings → IPTV → 换台与显示.
  const IptvBrowsePane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final browse = ref.watch(iptvBrowseSettingsProvider);
    final controller = ref.read(iptvBrowseSettingsProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        DsListSection(
          header: Text(t.settings.navIptvBrowse),
          children: [
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.hash),
              title: t.iptv.browseChannelNumber,
              description: t.iptv.browseChannelNumberDesc,
              control: DsSwitch(
                semanticLabel: t.iptv.browseChannelNumber,
                value: browse.showChannelNumber,
                onChanged: (value) => unawaited(controller.setShowChannelNumber(value: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.arrowUpDown),
              title: t.iptv.browseReverse,
              description: t.iptv.browseReverseDesc,
              control: DsSwitch(
                semanticLabel: t.iptv.browseReverse,
                value: browse.reverseChannels,
                onChanged: (value) => unawaited(controller.setReverseChannels(value: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.clock),
              title: t.iptv.browseClock,
              description: t.iptv.browseClockDesc,
              control: DsSwitch(
                semanticLabel: t.iptv.browseClock,
                value: browse.showClock,
                onChanged: (value) => unawaited(controller.setShowClock(value: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.tv),
              title: t.iptv.browseEmbeddedPreview,
              description: t.iptv.browseEmbeddedPreviewDesc,
              control: DsSwitch(
                semanticLabel: t.iptv.browseEmbeddedPreview,
                value: browse.embeddedPreview,
                onChanged: (value) => unawaited(controller.setEmbeddedPreview(value: value)),
              ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.list),
              title: t.iptv.browseProgrammeLine,
              description: t.iptv.browseProgrammeLineDesc,
              control: DsSwitch(
                semanticLabel: t.iptv.browseProgrammeLine,
                value: browse.showProgrammeLine,
                onChanged: (value) => unawaited(controller.setShowProgrammeLine(value: value)),
              ),
            ),
          ],
        ),
        DsListSection(
          header: Text(t.settings.resetGroup),
          children: [
            DsListRow(
              leading: const DsIcon(DsIcons.rotateCcw),
              title: Text(t.iptv.browseReset),
              onPressed: () => unawaited(() async {
                final confirmed = await showAppConfirm(
                  context: context,
                  title: t.iptv.browseReset,
                  description: t.iptv.browseResetDesc,
                  confirmLabel: t.common.confirm,
                  cancelLabel: t.common.cancel,
                  destructive: true,
                );
                if (confirmed) await controller.reset();
              }()),
            ),
          ],
        ),
      ],
    );
  }
}

/// Which groups the module leaves out of its lists and its zapping. The
/// library keeps the flag, so un-hiding a group gives back exactly the
/// line-up that was there before it was switched off.
final class IptvGroupsPane extends ConsumerWidget {
  /// The pane shown under Settings → IPTV → 分组显示.
  const IptvGroupsPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final groups = ref.watch(iptvGroupsProvider);
    final controller = ref.read(iptvGroupsProvider.notifier);
    if (groups.isEmpty) {
      return DsListSection(
        header: Text(t.settings.navIptvGroups),
        children: [DsEmptyState(title: Text(t.iptv.groupsEmpty))],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        DsListSection(
          header: Text(t.settings.navIptvGroups),
          children: [
            // The same listed order the channel page's first column and the
            // guide's picker use, and the same one wording — this pane is
            // where a viewer hides a group, so it has to show the groups in
            // the order they will meet them outside here.
            for (final group in [
              for (final name in iptvGroupsListed(groups.map((row) => row.name)))
                groups.firstWhere((row) => row.name == name),
            ])
              SettingsConfigRow(
                leading: DsIcon(group.hidden ? DsIcons.eyeOff : DsIcons.eye),
                title: iptvGroupLabel(t, group.name),
                detail: Text(t.iptv.channelCount(count: group.channels)),
                control: DsSwitch(
                  semanticLabel: iptvGroupLabel(t, group.name),
                  value: !group.hidden,
                  onChanged: (value) => unawaited(controller.setHidden(group.name, hidden: !value)),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
