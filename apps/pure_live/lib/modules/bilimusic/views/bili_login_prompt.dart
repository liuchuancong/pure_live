import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart' show LiveAuthCapability, SiteIds;
import 'package:pure_live/app/providers/browse/sites/sites_providers.dart' show sitesProvider;
import 'package:pure_live/features/account/account.dart'
    show
        AccountQrExit,
        bilibiliWebLoginAvailable,
        showAccountSignInAlternative,
        showBilibiliWebLoginPage,
        showQrLoginDialog;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/modules/vod/widgets/vod_app_login_dialog.dart' show showVodAppLogin;
import 'package:pure_live/shared/widgets/app_dialog.dart' show AppDialog, showAppDialog;

/// Whether the current Bilibili session can call the web write endpoints
/// (like, coin, favourite, follow, comment). Reads the client in this
/// context's `ProviderScope` container so per-window overrides are honored.
bool biliMusicCanWrite(BuildContext context) =>
    ProviderScope.containerOf(context, listen: false).read(vodClientProvider).canWrite;

/// The one B站 login guide for B站音乐: explains what signing in unlocks and
/// offers **web QR login** (which writes the web cookies `canWrite` needs) and
/// **web browser login** when a WebView exists. On a host without WebView the
/// Web button is never drawn — QR login always works. When account writes are
/// already available the guide is skipped.
Future<bool> showBiliMusicLoginPrompt(BuildContext context, {String? reason}) async {
  if (biliMusicCanWrite(context)) return true;
  final t = context.t;
  final container = ProviderScope.containerOf(context, listen: false);
  final choice = await showAppDialog<String>(
    context: context,
    builder: (dialogContext) => AppDialog(
      title: Text(t.bilimusic.loginGuideTitle),
      description: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s8,
        children: [
          if (reason != null && reason.trim().isNotEmpty)
            Text(reason, style: DsTheme.of(dialogContext).typography.bodyStrong),
          Text(t.bilimusic.loginGuideDesc, style: DsTheme.of(dialogContext).typography.body),
        ],
      ),
      actions: [
        DsButton(
          variant: DsButtonVariant.ghost,
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(t.common.cancel),
        ),
        if (bilibiliWebLoginAvailable)
          DsButton(
            variant: DsButtonVariant.secondary,
            onPressed: () => Navigator.of(dialogContext).pop('web'),
            child: Text(t.bilimusic.loginWithWeb),
          ),
        DsButton(
          variant: DsButtonVariant.primary,
          leading: const DsIcon(DsIcons.user, size: 16),
          onPressed: () => Navigator.of(dialogContext).pop('qr'),
          child: Text(t.bilimusic.loginWithQr),
        ),
      ],
    ),
  );
  if (choice == null || !context.mounted) return false;

  if (choice == 'web' && bilibiliWebLoginAvailable) {
    unawaited(showBilibiliWebLoginPage(context));
    return true;
  }

  final sites = container.read(sitesProvider);
  final site = sites.getById(SiteIds.bilibili);
  final auth = site?.capability<LiveAuthCapability>();
  if (site != null && auth != null) {
    final exit = await showQrLoginDialog(context, site: site, auth: auth);
    if (!context.mounted || exit == AccountQrExit.closed) {
      return context.mounted && biliMusicCanWrite(context);
    }
    await showAccountSignInAlternative(context, siteId: SiteIds.bilibili, exit: exit);
  } else {
    // Registry fallback: the VOD App QR dialog never depends on a WebView.
    await showVodAppLogin(context);
  }
  if (!context.mounted) return false;
  return biliMusicCanWrite(context);
}
