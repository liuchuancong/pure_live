import 'dart:async' show Timer, unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pure_live/app/providers/boot/environment/environment_providers.dart' show adaptiveDeviceProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/hongguo/account/hongguo_account_state.dart'
    show hongguoAccountProvider, hongguoLoginSessionProvider;
import 'package:pure_live/modules/hongguo/client/hongguo_client.dart' show hongguoFailureText;

/// The account's second way in: a phone number and the code the website
/// passport sends it. The session behind it is the same one the QR code
/// uses, so a settled code signs the account in exactly as a scanned code
/// does.
final class HongguoPhoneSignIn extends ConsumerStatefulWidget {
  /// Creates the form.
  const HongguoPhoneSignIn({super.key});

  @override
  ConsumerState<HongguoPhoneSignIn> createState() => _HongguoPhoneSignInState();
}

final class _HongguoPhoneSignInState extends ConsumerState<HongguoPhoneSignIn> {
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _code = TextEditingController();
  Timer? _ticker;
  int _wait = 0;
  bool _sending = false;
  bool _verifying = false;
  String? _error;
  String _sentTo = '';

  @override
  void dispose() {
    _ticker?.cancel();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_wait <= 1) {
        timer.cancel();
        setState(() => _wait = 0);
        return;
      }
      setState(() => _wait--);
    });
  }

  Future<void> _send() async {
    final number = _phone.text.trim();
    if (number.isEmpty || _sending || _wait > 0) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final sent = await ref.read(hongguoLoginSessionProvider.notifier).sendCode(number);
      if (!mounted) return;
      setState(() {
        _sentTo = sent.maskedMobile;
        _wait = sent.retrySeconds.clamp(0, 600);
      });
      _startTicker();
    } on Object catch (error) {
      if (mounted) setState(() => _error = hongguoFailureText(error));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _verify() async {
    final code = _code.text.trim();
    if (code.isEmpty || _verifying) return;
    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      await ref.read(hongguoLoginSessionProvider.notifier).verifyCode(code);
      if (!mounted) return;
      if (ref.read(hongguoAccountProvider).signedIn) {
        // The session change rebuilds the account view into the signed-in one.
        _code.clear();
      } else {
        // A settle that did not sign in — the QR poll's in-flight gate, or a
        // sign-in that failed inside (its word lands on the account state) —
        // must not pass for a dead tap: the layer's own word goes up.
        final word = ref.read(hongguoLoginSessionProvider).error ?? ref.read(hongguoAccountProvider).error;
        if (word != null) setState(() => _error = word);
      }
    } on Object catch (error) {
      if (mounted) setState(() => _error = hongguoFailureText(error));
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    // Off a TV the fields keep their keyboard's next-step affordance; on a
    // TV build the display-then-edit field keeps the remote's arrows from
    // being eaten for caret moves (the episode shelf's jump field rule).
    final tv = ref.watch(adaptiveDeviceProvider).isTv;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s8,
      children: [
        Row(
          spacing: DsSpace.s8,
          children: [
            Expanded(
              child: tv
                  ? TvInputField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      placeholder: t.hongguo.phonePlaceholder,
                      semanticLabel: t.hongguo.phonePlaceholder,
                    )
                  : DsTextField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      placeholder: t.hongguo.phonePlaceholder,
                      semanticLabel: t.hongguo.phonePlaceholder,
                    ),
            ),
            // The send verb waits for a number: an empty field's tap (or a
            // remote's OK on the focused button) must not read as a dead
            // tap — the disabled state is the answer (the music module's
            // filled gates keep the same shape).
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _phone,
              builder: (context, value, _) => DsButton(
                variant: DsButtonVariant.secondary,
                onPressed: value.text.trim().isEmpty || _sending || _wait > 0 ? null : () => unawaited(_send()),
                child: Text(_wait > 0 ? '${_wait}s' : t.hongguo.phoneSend),
              ),
            ),
          ],
        ),
        Row(
          spacing: DsSpace.s8,
          children: [
            Expanded(
              child: tv
                  ? TvInputField(
                      controller: _code,
                      keyboardType: TextInputType.number,
                      placeholder: t.hongguo.phoneCodePlaceholder,
                      semanticLabel: t.hongguo.phoneCodePlaceholder,
                      onSubmitted: (_) => unawaited(_verify()),
                    )
                  : DsTextField(
                      controller: _code,
                      keyboardType: TextInputType.number,
                      placeholder: t.hongguo.phoneCodePlaceholder,
                      semanticLabel: t.hongguo.phoneCodePlaceholder,
                      onSubmitted: (_) => unawaited(_verify()),
                    ),
            ),
            // The same rule the send button keeps: no code, no lit verb.
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _code,
              builder: (context, value, _) => DsButton(
                variant: DsButtonVariant.primary,
                onPressed: value.text.trim().isEmpty || _verifying ? null : () => unawaited(_verify()),
                child: Text(t.hongguo.phoneVerify),
              ),
            ),
          ],
        ),
        if (_sentTo.isNotEmpty)
          Text('${t.hongguo.phoneSent} $_sentTo', style: theme.typography.caption.copyWith(color: colors.textMuted)),
        if (_error != null) Text(_error!, style: theme.typography.caption.copyWith(color: colors.danger.text)),
      ],
    );
  }
}
