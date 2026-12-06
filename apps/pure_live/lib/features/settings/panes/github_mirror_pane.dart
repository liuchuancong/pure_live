import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_platform/live_platform.dart' show FormFactor;

import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/surface/settings_widgets.dart' show SettingsChoiceRow, SettingsConfigRow;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// The value the route picker uses for "the viewer's own endpoint".
const String _kCustomOption = 'custom';

/// The GitHub acceleration card and the mirror list under it.
///
/// The card picks the route (direct, a listed mirror, or the viewer's own
/// domain); the list shows every address the app knows — the built-in
/// presets, the published list and the viewer's additions — with a refresh
/// from the project's feed and a delete per row.
final class GithubMirrorSection extends ConsumerStatefulWidget {
  /// Creates the section.
  const GithubMirrorSection({super.key});

  @override
  ConsumerState<GithubMirrorSection> createState() => _GithubMirrorSectionState();
}

final class _GithubMirrorSectionState extends ConsumerState<GithubMirrorSection> {
  // The custom-domain row reads the stored endpoint once at section birth
  // and owns its typing afterwards — the same contract the uncontrolled
  // field had, in a form the TV branch's display can show.
  late final TextEditingController _customUrl = TextEditingController(text: ref.read(githubMirrorProvider).customUrl);

  @override
  void dispose() {
    _customUrl.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // The published list is fetched once, the first time the page is opened;
    // after that the refresh row is the viewer's call.
    final state = ref.read(githubMirrorProvider);
    if (state.remote.isEmpty && state.updatedAt == null && !state.loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(ref.read(githubMirrorProvider.notifier).refresh());
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final state = ref.watch(githubMirrorProvider);
    final controller = ref.read(githubMirrorProvider.notifier);
    final mirrors = state.mirrors;
    final value = switch (state.mode) {
      GithubMirrorMode.direct => '',
      GithubMirrorMode.custom => _kCustomOption,
      GithubMirrorMode.mirror => mirrors.any((mirror) => mirror.url == state.mirrorUrl) ? state.mirrorUrl : '',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        DsListSection(
          header: Text(t.settings.githubMirrorTitle),
          children: [
            SettingsChoiceRow<String>(
              leading: const DsIcon(DsIcons.download),
              title: t.settings.githubMirrorMode,
              description: t.settings.githubMirrorModeDesc,
              value: value,
              options: [
                DsSelectOption(value: '', label: t.settings.githubMirrorOff, detail: t.settings.githubMirrorOfficial),
                for (final mirror in mirrors)
                  DsSelectOption(value: mirror.url, label: mirror.url, detail: _sourceLabel(t, mirror.source)),
                DsSelectOption(
                  value: _kCustomOption,
                  label: t.settings.githubMirrorCustom,
                  detail: t.settings.githubMirrorCustomDetail,
                ),
              ],
              onChanged: (next) {
                if (next.isEmpty) {
                  controller.useDirect();
                  return;
                }
                if (next == _kCustomOption) {
                  controller.useCustom();
                  return;
                }
                controller.useMirror(next);
              },
            ),
            if (state.mode == GithubMirrorMode.custom)
              SettingsConfigRow(
                leading: const DsIcon(DsIcons.link2),
                title: t.settings.githubMirrorCustomDomain,
                description: t.settings.githubMirrorCustomDesc,
                controlWidth: 260,
                // The TV branch takes the edit step, like the settings
                // dialogs' rows.
                control: ref.watch(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv
                    ? TvInputField(
                        controller: _customUrl,
                        clearable: true,
                        placeholder: 'https://your-proxy.example/',
                        semanticLabel: t.settings.githubMirrorCustomDomain,
                        onChanged: controller.setCustomUrl,
                      )
                    : DsTextField(
                        controller: _customUrl,
                        clearable: true,
                        placeholder: 'https://your-proxy.example/',
                        semanticLabel: t.settings.githubMirrorCustomDomain,
                        onChanged: controller.setCustomUrl,
                      ),
              ),
          ],
        ),
        DsListSection(
          header: Text(t.settings.githubMirrorList),
          children: [
            DsListRow(
              leading: const DsIcon(DsIcons.refreshCw),
              title: Text(t.settings.githubMirrorRefresh),
              description: Text(_statusText(t, state)),
              trailing: state.loading ? const SizedBox.square(dimension: 16, child: DsSpinner()) : null,
              onPressed: state.loading ? null : () => unawaited(controller.refresh()),
            ),
            for (final mirror in mirrors)
              DsListRow(
                leading: const DsIcon(DsIcons.link2),
                title: Text(mirror.url),
                description: Text('${_sourceLabel(t, mirror.source)} · ${_strategyLabel(t, mirror.strategy)}'),
                trailing: DsButton(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  leading: const DsIcon(DsIcons.trash2, size: 14),
                  // Removing a mirror is the one destructive verb here: the
                  // address leaves the list for good — a custom one has to be
                  // typed again — so it asks first, like every other "put a
                  // stored value away" row.
                  onPressed: () async {
                    final confirmed = await showAppConfirm(
                      context: context,
                      title: t.settings.githubMirrorRemoveTitle,
                      description: t.settings.githubMirrorRemoveDesc(url: mirror.url),
                      confirmLabel: t.common.delete,
                      cancelLabel: t.common.cancel,
                      destructive: true,
                    );
                    if (!confirmed || !context.mounted) return;
                    controller.removeMirror(mirror.url);
                  },
                  child: Text(t.common.delete),
                ),
              ),
            if (mirrors.isEmpty)
              DsListRow(leading: const DsIcon(DsIcons.info), title: Text(t.settings.githubMirrorEmpty)),
            DsListRow(
              leading: const DsIcon(DsIcons.plus),
              title: Text(t.settings.githubMirrorAdd),
              showChevron: true,
              onPressed: () => unawaited(_addMirror()),
            ),
            if (kBuiltinGithubMirrors.any((mirror) => state.hidden.contains(mirror.url)))
              DsListRow(
                leading: const DsIcon(DsIcons.rotateCcw),
                title: Text(t.settings.githubMirrorRestore),
                onPressed: controller.restoreBuiltins,
              ),
          ],
        ),
      ],
    );
  }

  /// The refresh row's second line: progress, failure, or when the list
  /// last landed.
  String _statusText(Translations t, GithubMirrorState state) {
    if (state.loading) return t.settings.githubMirrorRefreshing;
    final error = state.error;
    if (error != null) return t.settings.githubMirrorFailed(error: error);
    final updated = state.updatedAt;
    if (updated == null) return t.settings.githubMirrorNever;
    return t.settings.githubMirrorUpdated(time: _formatTime(updated));
  }

  static String _formatTime(DateTime time) =>
      '${time.year}-${_pad(time.month)}-${_pad(time.day)} ${_pad(time.hour)}:${_pad(time.minute)}';

  static String _pad(int value) => value.toString().padLeft(2, '0');

  static String _sourceLabel(Translations t, GithubMirrorSource source) => switch (source) {
    GithubMirrorSource.builtin => t.settings.githubMirrorSourceBuiltin,
    GithubMirrorSource.remote => t.settings.githubMirrorSourceRemote,
    GithubMirrorSource.custom => t.settings.githubMirrorSourceCustom,
  };

  static String _strategyLabel(Translations t, GithubMirrorStrategy strategy) => switch (strategy) {
    GithubMirrorStrategy.prefix => t.settings.githubMirrorStrategyPrefix,
    GithubMirrorStrategy.replaceRawPrefix => t.settings.githubMirrorStrategyRaw,
    GithubMirrorStrategy.jsdelivrGh => t.settings.githubMirrorStrategyJsdelivr,
  };

  /// Asks for an endpoint and adds it to the list.
  Future<void> _addMirror() async {
    final t = context.t;
    // The typed text rides a closure variable, not a controller here: the
    // dialog's future resolves when the pop starts, with the route's exit
    // transition still holding the field mounted, and a controller disposed
    // at that moment hands a corpse to the field it still drives. The pane's
    // notifier is captured before the await, like data_cache_panes' gate.
    var address = '';
    final mirrors = ref.read(githubMirrorProvider.notifier);
    final value = await showAppDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          // An empty confirm must not close the dialog silently reading as
          // an ignored tap (the music module's filled gate): the confirm
          // button waits for a word, and every keystroke rebuilds the whole
          // dialog through the builder's setter so the button re-arms.
          // The form factor is read once — a dialog does not live across a
          // surface change.
          final tv = ref.read(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv;
          void heard(String text) {
            address = text;
            setDialogState(() {});
          }

          return AppDialog(
            title: Text(t.settings.githubMirrorAddTitle),
            description: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s8,
              children: [
                Text(t.settings.githubMirrorAddDesc),
                if (tv)
                  TvInputField(
                    autofocus: true,
                    placeholder: 'https://your-proxy.example/',
                    semanticLabel: t.settings.githubMirrorAddTitle,
                    onChanged: heard,
                  )
                else
                  DsTextField(
                    autofocus: true,
                    placeholder: 'https://your-proxy.example/',
                    semanticLabel: t.settings.githubMirrorAddTitle,
                    onChanged: heard,
                  ),
              ],
            ),
            style: const DsDialogStyle(width: 480),
            actions: [
              DsButton(
                variant: DsButtonVariant.secondary,
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(t.common.cancel),
              ),
              DsButton(
                onPressed: address.trim().isEmpty ? null : () => Navigator.of(dialogContext).pop(address),
                child: Text(t.common.confirm),
              ),
            ],
          );
        },
      ),
    );
    if (value == null || value.trim().isEmpty) return;
    final added = mirrors.addMirror(value);
    if (!added && mounted) {
      showDsToast(context: context, title: t.settings.githubMirrorAddInvalid, status: DsStatus.danger);
    }
  }
}
