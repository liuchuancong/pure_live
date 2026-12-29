import 'dart:async' show Timer, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_net/live_net.dart' show ClientProfile;
import 'package:live_sites/live_sites.dart' show SiteIds;
import 'package:live_vod/live_vod.dart' show BilibiliTvLogin, TvLoginResult, VodTvLoginFailure;
import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:pure_live/app/app.dart' show networkFactoryProvider;
import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/features/account/account.dart' show showBilibiliWebLoginPage;
import 'package:pure_live/features/account/bilibili/bilibili_web_cookies.dart' show bilibiliWebLoginAvailable;
import 'package:pure_live/features/account/core/account_providers.dart' show accountsProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/vod/login/vod_app_login.dart';
import 'package:pure_live/shared/network/failure_text.dart';
import 'package:pure_live/shared/shared.dart';

/// Opens the TV sign-in dialog; the app interface's token is stored when the
/// phone confirms the scan.
Future<void> showVodAppLogin(BuildContext context) =>
    showAppDialog<void>(context: context, builder: (context) => const _VodAppLoginDialog());

/// Offers every sign-in door this platform can actually open — web cookie
/// sign-in where a WebView exists and the Bilibili App QR scan everywhere —
/// so a guest asked for a write (like, coin, favourite, danmaku, subtitles or
/// B站 collection) is never stranded with a toast-only dead end.
Future<void> showVodSignInPrompt(BuildContext context) async {
  final choice = await showAppDialog<String>(
    context: context,
    builder: (dialogContext) => AppDialog(
      title: Text(dialogContext.t.vod.signInToActTitle),
      description: Text(dialogContext.t.vod.signInChooseHint),
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          leading: const DsIcon(DsIcons.qrCode, size: 16),
          onPressed: () => Navigator.of(dialogContext).pop('app'),
          child: Text(dialogContext.t.vod.signInAppQr),
        ),
        if (bilibiliWebLoginAvailable)
          DsButton(
            variant: DsButtonVariant.primary,
            leading: const DsIcon(DsIcons.globe, size: 16),
            onPressed: () => Navigator.of(dialogContext).pop('web'),
            child: Text(dialogContext.t.vod.signInWeb),
          ),
        DsButton(
          variant: DsButtonVariant.secondary,
          onPressed: () => Navigator.of(dialogContext).pop('cancel'),
          child: Text(dialogContext.t.common.cancel),
        ),
      ],
    ),
  );
  if (!context.mounted) return;
  if (choice == 'web' && bilibiliWebLoginAvailable) {
    await showBilibiliWebLoginPage(context);
  } else if (choice == 'app') {
    await showVodAppLogin(context);
  }
}

/// The Bilibili app's own scan-to-sign-in: a QR from the TV login endpoint,
/// polled until the phone confirms.
final class _VodAppLoginDialog extends ConsumerStatefulWidget {
  const _VodAppLoginDialog();

  @override
  ConsumerState<_VodAppLoginDialog> createState() => _VodAppLoginDialogState();
}

final class _VodAppLoginDialogState extends ConsumerState<_VodAppLoginDialog> {
  static const Duration _pollInterval = Duration(seconds: 2);

  late final BilibiliTvLogin _login;
  late final String _deviceId;
  Timer? _timer;
  String? _url;
  String? _authCode;
  String? _failure;
  bool _expired = false;
  bool _scanned = false;
  bool _completing = false;
  bool _polling = false;
  int _attempt = 0;

  /// The polls that came back unanswered in a row: a run of them is a
  /// network that is down, not a scan still pending.
  int _pollMisses = 0;

  @override
  void initState() {
    super.initState();
    _deviceId = ref.read(vodAppSessionProvider)?.deviceId ?? BilibiliTvLogin.newDeviceId();
    _login = BilibiliTvLogin(ref.read(networkFactoryProvider).create(profile: ClientProfile.api));
    _start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    final attempt = ++_attempt;
    _timer?.cancel();
    _polling = false;
    _pollMisses = 0;
    setState(() {
      _url = null;
      _authCode = null;
      _failure = null;
      _expired = false;
      _scanned = false;
      _completing = false;
    });
    unawaited(_issue(attempt));
    _timer = Timer.periodic(_pollInterval, (_) => unawaited(_poll(attempt)));
  }

  /// The failure's viewer line: the login's own verdicts speak for
  /// themselves, and a transport failure gets the network's sentence — not
  /// the diagnostic its `toString` wears (the failure-text layer's rule;
  /// `failureText`'s raw fallback is for logs).
  String _failureLine(Object error) => error is VodTvLoginFailure ? error.message : networkFailureText(error);

  /// Signs the web account in with the cookies the TV login answered.
  ///
  /// The scan is the same account the app interface's token belongs to, and
  /// the answer carries the web cookies the site granted it; storing them
  /// signs the web interface in too. A login without those cookies, or one
  /// the verifier refuses, leaves the app session standing.
  Future<void> _signWebAccountIn(TvLoginResult result) async {
    if ((result.cookies['SESSDATA'] ?? '').isEmpty) return;
    try {
      final failure = await ref.read(accountsProvider.notifier).signInWithCookie(SiteIds.bilibili, result.cookieLine);
      if (failure != null) {
        appLog
            .forCategory('vod.login')
            .warning('the app login did not sign the web account in', fields: {'error': '$failure'});
      }
    } on Object catch (error) {
      appLog
          .forCategory('vod.login')
          .warning('the app login did not sign the web account in', fields: {'error': '$error'});
    }
  }

  Future<void> _issue(int attempt) async {
    try {
      final qr = await _login.requestQr(deviceId: _deviceId);
      if (!mounted || attempt != _attempt || _completing) return;
      setState(() {
        _url = qr.url;
        _authCode = qr.authCode;
      });
    } on Object catch (error) {
      if (!mounted || attempt != _attempt) return;
      // No code ever arrived to poll: the timer would only spin on a null
      // answer until the dialog closed. The retry button re-arms it.
      _timer?.cancel();
      setState(() => _failure = _failureLine(error));
    }
  }

  Future<void> _poll(int attempt) async {
    final authCode = _authCode;
    if (authCode == null || _polling || _completing || !mounted || attempt != _attempt) return;
    _polling = true;
    try {
      final poll = await _login.poll(authCode: authCode, deviceId: _deviceId);
      if (!mounted || attempt != _attempt || _completing) return;
      _pollMisses = 0;
      if (poll.state == 0 && poll.result != null) {
        _completing = true;
        _timer?.cancel();
        try {
          await ref.read(vodAppSessionProvider.notifier).save(poll.result!, deviceId: _deviceId);
        } on Object catch (error) {
          // The scan landed but the session would not store: speak the
          // failure and step back to the code — silence here strands the
          // dialog on the scanned veil for good, the timer being cancelled
          // above and the guard below never letting another poll through.
          if (!mounted || attempt != _attempt) return;
          setState(() {
            _completing = false;
            // The scan did land, but the session is not stored: the green
            // veil claims success over a failing square. Dropping the flag
            // hands the field to the failure veil — the step back the words
            // above promise.
            _scanned = false;
            _failure = _failureLine(error);
          });
          return;
        }
        if (!mounted) return;
        // One scan signs both interfaces in, the way the reference client
        // stores them: the TV login's answer carries the site's web cookies
        // beside the app token, and the web interface's play ladder and
        // account endpoints read that cookie. Best effort — a web sign-in
        // the account verifier refuses leaves the app session standing.
        await _signWebAccountIn(poll.result!);
        if (!mounted) return;
        showDsToast(context: context, title: context.t.vod.appLoginDone, status: DsStatus.success);
        Navigator.of(context).pop();
        return;
      }
      if (poll.state == 86038) {
        _timer?.cancel();
        setState(() => _expired = true);
        return;
      }
      setState(() => _scanned = poll.state == 86090);
    } on Object catch (error) {
      // A slow poll is retried by the timer; a run of them is a network
      // that is down, and silence here would spin the code forever — the
      // words and the way back step in instead.
      if (!mounted || attempt != _attempt) return;
      _pollMisses++;
      if (_pollMisses >= 5) {
        _timer?.cancel();
        setState(() => _failure = _failureLine(error));
      }
    } finally {
      if (attempt == _attempt) _polling = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return AppDialog(
      title: Text(t.vod.appLoginTitle),
      description: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s12,
        children: [
          Center(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final side = constraints.maxWidth.clamp(0.0, 184.0);
                // The code is a picture to a reader that cannot paint it:
                // the square speaks its purpose so the dialog is not just a
                // title and two buttons to them.
                return Semantics(
                  image: true,
                  label: t.vod.appLoginHint,
                  child: SizedBox.square(
                    dimension: side,
                    child: DecoratedBox(
                      decoration: DsBoxDecoration(
                        color: const Color(0xFFFFFFFF),
                        borderRadius: theme.radii.controlCorners(null, 16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(DsSpace.s8),
                        child: Center(child: _qrState(context, t)),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Text(
            _expired ? t.vod.appLoginExpired : (_scanned ? t.vod.appLoginScanned : t.vod.appLoginHint),
            textAlign: TextAlign.center,
            style: theme.typography.body.copyWith(color: colors.textMuted),
          ),
          if (_failure case final failure?)
            Text(
              t.vod.appLoginFailed(message: failure),
              textAlign: TextAlign.center,
              // The veil's copy has the same ceiling: a long transport line
              // must not push the dialog past a small window.
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.small.copyWith(color: colors.danger.text),
            ),
          if (_expired || _failure != null)
            Center(
              child: DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.sm,
                onPressed: _start,
                child: Text(t.common.retry),
              ),
            ),
        ],
      ),
    );
  }

  Widget _qrState(BuildContext context, Translations t) {
    final url = _url;
    if (url != null && _scanned && !_expired) {
      // The phone has confirmed: the code's work is done — a veil and
      // the word say so while the session lands.
      final colors = DsTheme.colorsOf(context);
      return Stack(
        fit: StackFit.expand,
        children: [
          PrettyQrView.data(data: url),
          DecoratedBox(
            decoration: BoxDecoration(color: const Color(0xCCFFFFFF), borderRadius: BorderRadius.circular(12)),
            // The veil's words stand at the square's middle, not its top:
            // StackFit.expand hands the box the square's full height, and a
            // min Column under tight constraints would pin the pair to the
            // top edge with all the rest left blank.
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s8,
                children: [
                  DsIcon(DsIcons.circleCheck, size: 40, color: colors.success.signal),
                  Text(
                    t.vod.appLoginScanned,
                    textAlign: TextAlign.center,
                    // The veil is always white — the code's field — so its ink
                    // is fixed dark, the theme's never reaching this square.
                    style: DsTheme.of(context).typography.caption.copyWith(color: InkOnColor.ink),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    if (url == null) {
      return _expired
          // The same fixed-ink word the veil says: this square is white in
          // every theme, so the theme's ink would vanish on it in the dark.
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s8,
                children: [
                  const DsIcon(DsIcons.clock, size: 40, color: InkOnColor.inkMuted),
                  Text(
                    t.vod.appLoginExpired,
                    textAlign: TextAlign.center,
                    style: DsTheme.of(context).typography.caption.copyWith(color: InkOnColor.ink),
                  ),
                ],
              ),
            )
          : _failure != null
          // The code never arrived: a spinner here would promise a fetch that
          // already failed — the words and the way back sit under the square.
          ? const Center(child: DsIcon(DsIcons.cloudOff, size: 40, color: InkOnColor.inkMuted))
          : const SizedBox(width: 28, height: 28, child: DsSpinner());
    }
    if (_expired || _failure != null) {
      // The code aged out — or the polls gave up under it — while it is
      // still on the field: a veil says so, the way the scanned veil does.
      // The stale picture never invites a scan, because nothing polls
      // behind it any more: a phone's confirmation would silently do
      // nothing. The expiry's word wins when both stand.
      final failure = _failure;
      final expired = _expired;
      return Stack(
        fit: StackFit.expand,
        children: [
          PrettyQrView.data(data: url),
          DecoratedBox(
            decoration: BoxDecoration(color: const Color(0xCCFFFFFF), borderRadius: BorderRadius.circular(12)),
            // Centered for the same reason the scanned veil is: the tight
            // square would otherwise read the pair from its top edge.
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s8,
                children: [
                  if (expired || failure == null)
                    const DsIcon(DsIcons.clock, size: 40, color: InkOnColor.inkMuted)
                  else
                    const DsIcon(DsIcons.cloudOff, size: 40, color: InkOnColor.inkMuted),
                  Text(
                    expired || failure == null ? t.vod.appLoginExpired : t.vod.appLoginFailed(message: failure),
                    textAlign: TextAlign.center,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: DsTheme.of(context).typography.caption.copyWith(color: InkOnColor.ink),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return PrettyQrView.data(data: url);
  }
}
