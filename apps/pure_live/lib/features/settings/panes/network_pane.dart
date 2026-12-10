import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_device/live_device.dart' show SystemProxyEndpoint, SystemProxyStatus;
import 'package:live_platform/live_platform.dart' show FormFactor;

import 'package:pure_live/app/app.dart' show platformRuntimeProvider;
import 'package:pure_live/app/providers/network/network/network_providers.dart' show ProxyMode, proxySettingsProvider;
import 'package:pure_live/app/providers/network/proxy/system_proxy_provider.dart' show systemProxyProvider;
import 'package:pure_live/features/settings/panes/github_mirror_pane.dart' show GithubMirrorSection;
import 'package:pure_live/features/settings/surface/settings_widgets.dart' show SettingsChoiceRow, SettingsConfigRow;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;

enum NetworkTab {
  /// The proxy the shared transport factory applies to every module's
  /// requests — vod, the IPTV guide, backups.
  app,

  /// The acceleration card and the mirror list GitHub downloads go through.
  github,
}

/// The network pane (the reference's custom network proxy), its two faces on
/// a segmented control: the app proxy and the GitHub acceleration used to be
/// one scroll where the second buried the first. The tools order moved to the
/// navigation pane.
final class NetworkPane extends ConsumerStatefulWidget {
  const NetworkPane({super.key});

  @override
  ConsumerState<NetworkPane> createState() => NetworkPaneState();
}

final class NetworkPaneState extends ConsumerState<NetworkPane> {
  NetworkTab _tab = NetworkTab.app;

  /// The port row's own complaint; null keeps the neutral description.
  String? _portError;

  // The endpoint rows read stored values once at pane birth and own their
  // typing afterwards — the same contract the old uncontrolled fields had,
  // in a form the TV branch's display can show.
  late final TextEditingController _host = TextEditingController(text: ref.read(proxySettingsProvider).host);
  late final TextEditingController _port = TextEditingController(text: '${ref.read(proxySettingsProvider).port}');
  late final TextEditingController _username = TextEditingController(text: ref.read(proxySettingsProvider).username);

  @override
  void dispose() {
    _host.dispose();
    _port.dispose();
    _username.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        // Two names fit any pane, but the control keeps the same frame as the
        // longer category controls beside it.
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DsSegmentedControl<NetworkTab>(
              value: _tab,
              semanticLabel: t.settings.navNetwork,
              segments: [
                DsSegment(
                  value: NetworkTab.app,
                  label: Text(t.settings.proxy),
                  icon: const DsIcon(DsIcons.globe, size: 16),
                ),
                DsSegment(
                  value: NetworkTab.github,
                  label: Text(t.settings.githubMirrorTitle),
                  icon: const DsIcon(DsIcons.download, size: 16),
                ),
              ],
              onChanged: (value) => setState(() => _tab = value),
            ),
          ),
        ),
        switch (_tab) {
          NetworkTab.app => _appProxy(context),
          NetworkTab.github => const GithubMirrorSection(),
        },
      ],
    );
  }

  /// The app proxy: the mode, the endpoint it types, and the system reading
  /// under it. The segment labels the group, so the section carries no header.
  Widget _appProxy(BuildContext context) {
    final t = context.t;
    final proxy = ref.watch(proxySettingsProvider);
    final controller = ref.read(proxySettingsProvider.notifier);
    final system = ref.watch(systemProxyProvider);
    // Only the manual mode types an endpoint; the other two answer from the
    // platform or from nothing at all.
    final manual = proxy.mode == ProxyMode.manual;
    // What the vault holds, as opposed to what is typed in the field beside it:
    // the secret is read back on its own clock, so a plain text field would
    // claim "nothing saved" for the moment before it lands.
    final passwordSaved = proxy.password.isNotEmpty;
    // A TV box may never raise a soft keyboard and a live field eats the
    // remote's arrows: the endpoint rows go through the TV field's edit step
    // (the settings dialogs' rows take the same branch).
    final tv = ref.watch(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv;
    final muted = DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textMuted);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s16,
      children: [
        DsListSection(
          children: [
            SettingsChoiceRow<ProxyMode>(
              leading: const DsIcon(DsIcons.globe),
              title: t.settings.proxy,
              description: switch (proxy.mode) {
                ProxyMode.off => t.settings.proxyModeOffDesc,
                ProxyMode.system => t.settings.proxyModeSystemDesc,
                ProxyMode.manual => t.settings.proxyModeManualDesc,
              },
              value: proxy.mode,
              options: [
                DsSelectOption(value: ProxyMode.off, label: t.settings.proxyModeOff),
                DsSelectOption(value: ProxyMode.system, label: t.settings.proxyModeSystem),
                DsSelectOption(value: ProxyMode.manual, label: t.settings.proxyModeManual),
              ],
              onChanged: (mode) {
                // A complaint about a port the field no longer accepts edits
                // from cannot outlive the manual mode that earned it: a
                // disabled row wearing 代理端口无效 reads as an error the
                // viewer is expected to fix but cannot reach.
                if (mode != ProxyMode.manual && _portError != null) setState(() => _portError = null);
                unawaited(controller.setMode(mode));
              },
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.server),
              title: t.settings.proxyHost,
              description: t.settings.proxyHostDesc,
              controlWidth: 220,
              // The endpoint stays on screen with the proxy off, greyed out:
              // a row that vanishes reads as a setting that went missing.
              control: tv
                  ? TvInputField(
                      controller: _host,
                      clearable: true,
                      enabled: manual,
                      placeholder: t.settings.proxyHost,
                      onChanged: (value) => unawaited(controller.setHost(value)),
                      semanticLabel: t.settings.proxyHost,
                    )
                  : DsTextField(
                      controller: _host,
                      clearable: true,
                      enabled: manual,
                      placeholder: t.settings.proxyHost,
                      onChanged: (value) => unawaited(controller.setHost(value)),
                      semanticLabel: t.settings.proxyHost,
                    ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.hash),
              title: t.settings.proxyPort,
              // An out-of-range entry answers on the row instead of silently
              // storing the default behind a field still showing the typing.
              description: _portError ?? t.settings.proxyPortDesc,
              controlWidth: 220,
              control: tv
                  ? TvInputField(
                      controller: _port,
                      enabled: manual,
                      placeholder: t.settings.proxyPort,
                      keyboardType: TextInputType.number,
                      onChanged: (value) {
                        final port = int.tryParse(value.trim());
                        // A half-typed or emptied field is an edit on its way
                        // somewhere, not a wrong port: the complaint only names an
                        // out-of-range number, and it clears while typing so it
                        // cannot outlive the entry that earned it.
                        if (port == null) {
                          if (_portError != null) setState(() => _portError = null);
                          return;
                        }
                        if (port < 1 || port > 65535) {
                          setState(() => _portError = t.settings.proxyPortInvalid);
                          return;
                        }
                        if (_portError != null) setState(() => _portError = null);
                        unawaited(controller.setPort(port));
                      },
                      semanticLabel: t.settings.proxyPort,
                    )
                  : DsTextField(
                      controller: _port,
                      enabled: manual,
                      placeholder: t.settings.proxyPort,
                      keyboardType: TextInputType.number,
                      onChanged: (value) {
                        final port = int.tryParse(value.trim());
                        // A half-typed or emptied field is an edit on its way
                        // somewhere, not a wrong port: the complaint only names an
                        // out-of-range number, and it clears while typing so it
                        // cannot outlive the entry that earned it.
                        if (port == null) {
                          if (_portError != null) setState(() => _portError = null);
                          return;
                        }
                        if (port < 1 || port > 65535) {
                          setState(() => _portError = t.settings.proxyPortInvalid);
                          return;
                        }
                        if (_portError != null) setState(() => _portError = null);
                        unawaited(controller.setPort(port));
                      },
                      semanticLabel: t.settings.proxyPort,
                    ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.user),
              title: t.settings.proxyUsername,
              description: t.settings.proxyUsernameDesc,
              controlWidth: 220,
              control: tv
                  ? TvInputField(
                      controller: _username,
                      clearable: true,
                      enabled: manual,
                      placeholder: t.settings.proxyUsername,
                      onChanged: (value) => unawaited(controller.setUsername(value)),
                      semanticLabel: t.settings.proxyUsername,
                    )
                  : DsTextField(
                      controller: _username,
                      clearable: true,
                      enabled: manual,
                      placeholder: t.settings.proxyUsername,
                      onChanged: (value) => unawaited(controller.setUsername(value)),
                      semanticLabel: t.settings.proxyUsername,
                    ),
            ),
            SettingsConfigRow(
              leading: const DsIcon(DsIcons.key),
              title: t.settings.proxyPassword,
              detail: Text(passwordSaved ? t.settings.proxyPasswordSaved : t.settings.proxyPasswordNone),
              description: t.settings.proxyPasswordDesc,
              controlWidth: 220,
              // The stored secret is never put into this field: from here on it
              // is write-only, and typing is what replaces it.
              control: tv
                  ? TvInputField(
                      obscure: true,
                      revealable: true,
                      enabled: manual,
                      placeholder: passwordSaved ? t.settings.proxyPasswordReplace : t.settings.proxyPassword,
                      onChanged: (value) {
                        if (value.isEmpty) return;
                        unawaited(controller.setPassword(value));
                      },
                      semanticLabel: t.settings.proxyPassword,
                    )
                  : DsTextField(
                      obscureText: true,
                      revealable: true,
                      enabled: manual,
                      placeholder: passwordSaved ? t.settings.proxyPasswordReplace : t.settings.proxyPassword,
                      onChanged: (value) {
                        if (value.isEmpty) return;
                        unawaited(controller.setPassword(value));
                      },
                      semanticLabel: t.settings.proxyPassword,
                    ),
            ),
            if (passwordSaved)
              DsListRow(
                leading: const DsIcon(DsIcons.trash2),
                title: Text(t.settings.proxyPasswordClear),
                description: Text(t.settings.proxyPasswordClearDesc),
                destructive: true,
                // The field is write-only — once cleared, retyping is the
                // only way back. A destructive row asks first, like every
                // other "put a stored value away" row.
                onPressed: () async {
                  final confirmed = await showAppConfirm(
                    context: context,
                    title: t.settings.proxyPasswordClear,
                    description: t.settings.proxyPasswordClearDesc,
                    confirmLabel: t.settings.proxyPasswordClear,
                    cancelLabel: t.common.cancel,
                    destructive: true,
                  );
                  if (!confirmed || !context.mounted) return;
                  unawaited(controller.setPassword(''));
                },
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(DsSpace.s20, DsSpace.s4, DsSpace.s20, DsSpace.s12),
              child: Text(_systemProxyStatusText(t, system), style: muted),
            ),
            // The recheck belongs with the reading it refreshes; a lone
            // section under it would read as a separate feature.
            DsListRow(
              leading: const DsIcon(DsIcons.refresh),
              title: Text(t.settings.proxySystemRecheck),
              description: Text(t.settings.proxySystemRecheckDesc),
              onPressed: () => unawaited(ref.read(systemProxyProvider.notifier).refresh()),
            ),
          ],
        ),
      ],
    );
  }
}

/// What the system-proxy reading amounts to, in the words the network page
/// prints under the mode row.
///
/// A PAC script or a SOCKS-only setting says so rather than reporting "none":
/// the difference is what tells a viewer to type the endpoint instead.
String _systemProxyStatusText(Translations t, SystemProxyEndpoint endpoint) => switch (endpoint.status) {
  SystemProxyStatus.probing => t.settings.proxySystemProbing,
  SystemProxyStatus.resolved => t.settings.proxySystemResolved(host: endpoint.authority),
  SystemProxyStatus.notConfigured => t.settings.proxySystemNone,
  SystemProxyStatus.notExpressible => t.settings.proxySystemNotExpressible,
  SystemProxyStatus.unsupported => t.settings.proxySystemUnsupported,
  SystemProxyStatus.failed => t.settings.proxySystemFailed,
};
