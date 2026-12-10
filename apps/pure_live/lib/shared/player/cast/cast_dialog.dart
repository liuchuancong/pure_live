import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart' show LivePlayLine;
import 'package:media_core/media_core.dart' show CastController, CastDevice, CastMedia;
import 'package:media_core_cast_dlna/media_core_cast_dlna.dart' show DlnaCastBackend;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/widgets/app_dialog.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'cast_dialog.g.dart';

/// The app's one DLNA casting controller: SSDP discovery and the AVTransport
/// commands behind media_core's [CastController]. Discovery starts on first
/// use and stops with the provider.
@Riverpod(keepAlive: true)
CastController castController(Ref ref) => createCastController(ref);

/// Builds one window's DLNA controller.
CastController createCastController(Ref ref) {
  final backend = DlnaCastBackend();
  final controller = CastController(backend: backend);
  unawaited(backend.startDiscovery());
  ref.onDispose(() {
    unawaited(controller.dispose());
    unawaited(backend.dispose());
  });
  return controller;
}

/// Opens the cast picker for [line]: the devices discovered on the local
/// network, a tap to send the stream to one, and a stop action while a
/// session runs.
///
/// The receiver fetches the line itself, so only a line it can reach works —
/// a signed header the TV cannot send surfaces as a cast failure, never as a
/// fake success.
Future<void> showCastDialog(BuildContext context, {required LivePlayLine line, required String? title}) =>
    showCastUriDialog(context, url: line.url, title: title, headers: line.headers.toMap());

/// The same picker for any address a renderer can be pointed at: a stream line,
/// or a file on this machine's disk.
///
/// A local path is not a dead end — the DLNA backend rewrites one through its
/// own `MediaHttpServer` (bound to this machine's LAN address, byte ranges
/// answered, the registration dropped when the next cast replaces it), because
/// a TV cannot read this computer's filesystem. The caller names the file; the
/// serving is the package's.
Future<void> showCastUriDialog(
  BuildContext context, {
  required String url,
  required String? title,
  Map<String, String> headers = const {},
}) {
  return showAppDialog<void>(
    context: context,
    builder: (context) => _CastDialog(url: url, title: title ?? context.t.player.castTitle, headers: headers),
  );
}

final class _CastDialog extends ConsumerWidget {
  const _CastDialog({required this.url, required this.title, this.headers = const {}});

  /// What the renderer is pointed at.
  final String url;

  /// The name the receiver shows.
  final String title;

  /// Headers the source needs; empty for a file this machine serves.
  final Map<String, String> headers;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final controller = ref.watch(castControllerProvider);
    return AppDialog(
      title: Text(t.player.castTitle),
      description: SizedBox(
        width: 380,
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final devices = controller.devices;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: DsSpace.s8,
              children: [
                if (controller.isCasting)
                  DsListRow(
                    leading: const DsIcon(DsIcons.cast),
                    title: Text(controller.device?.name ?? ''),
                    description: Text(t.player.casting),
                    trailing: DsButton(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      onPressed: () => unawaited(controller.stopCasting()),
                      child: Text(t.player.castStop),
                    ),
                  ),
                if (devices.isEmpty)
                  Center(
                    child: DsEmptyState(
                      icon: const DsIcon(DsIcons.cast),
                      title: Text(t.player.castSearching),
                      description: Text(t.player.castSearchingHint),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 320),
                    child: SingleChildScrollView(
                      child: DsListSection(
                        header: Text(t.player.castDevices),
                        children: [
                          for (final device in devices)
                            DsListRow(
                              leading: const DsIcon(DsIcons.tv),
                              title: Text(device.name),
                              description: Text(device.modelName ?? device.typeName ?? device.backendId),
                              onPressed: () => unawaited(_cast(context, controller, device)),
                              trailing: const DsIcon(DsIcons.chevronRight),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.common.close),
        ),
      ],
    );
  }

  Future<void> _cast(BuildContext context, CastController controller, CastDevice device) async {
    final room = context.t.room;
    try {
      await controller.cast(device, CastMedia(url: url, title: title, headers: headers));
      if (!context.mounted) return;
      // The toast lands before the pop, the pairing dialog's way: a toast
      // raised off a popped route's context only survives on timing.
      showDsToast(context: context, title: room.castStarted);
      Navigator.of(context).pop();
    } on Object {
      if (!context.mounted) return;
      showDsToast(context: context, title: room.castFailed);
    }
  }
}
