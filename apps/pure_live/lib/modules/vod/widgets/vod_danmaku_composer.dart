import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_vod/live_vod.dart' show VodFailure;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/modules/vod/widgets/vod_app_login_dialog.dart' show showVodSignInPrompt;
import 'package:pure_live/shared/player/overlay/on_video_colors.dart' show OnVideoColors;
import 'package:pure_live/shared/widgets/app_panel.dart' show AppPanel, showAppPanel;

/// The one real danmaku send box: posts through the station's `x/v2/dm/post`
/// endpoint for the part actually playing (`cid`) at [position]. A guest or a
/// session without `bili_jct` gets the sign-in door rather than a fake
/// success; a refusal speaks its failure and never clears the draft.
///
/// In the player's dock the bar sits in one line with the transport and the
/// catalogues: a slot too narrow for the worded verb keeps the glyph, the
/// field's focus is reported so the dock can hold itself up while the viewer
/// types, and with [onEscape] the first Escape is the field's own — the
/// page's exit key stands down while a field edits, so without it the key
/// would do nothing there at all. The blur comes first, then the callback
/// hands the focus on.
final class VodDanmakuSendBar extends ConsumerStatefulWidget {
  const VodDanmakuSendBar({
    required this.cid,
    required this.aid,
    required this.bvid,
    required this.position,
    this.dark = true,
    this.autofocus = false,
    this.onFocusChange,
    this.onEscape,
    this.onSent,
    super.key,
  });

  final int cid;
  final int aid;
  final String bvid;
  final Duration Function() position;
  final bool dark;
  final bool autofocus;

  /// Reports whether the field holds the focus.
  final ValueChanged<bool>? onFocusChange;

  /// Runs after an Escape press blurred the field. Null lets the key go on
  /// to the page's own bindings untouched.
  final VoidCallback? onEscape;

  /// Runs after a send the station accepted, with the message — the host
  /// shows its own comment at once, on the picture and in its list, the way
  /// the station's own player does. Null leaves the send silent.
  final ValueChanged<String>? onSent;

  @override
  ConsumerState<VodDanmakuSendBar> createState() => _VodDanmakuSendBarState();
}

/// The slot's width under which the send verb drops its word for the glyph.
const double _kWordedSendFrom = 280;

final class _VodDanmakuSendBarState extends ConsumerState<VodDanmakuSendBar> {
  final TextEditingController _text = TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_reportFocus);
  }

  @override
  void dispose() {
    _focus.removeListener(_reportFocus);
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _reportFocus() => widget.onFocusChange?.call(_focus.hasFocus);

  /// Escape's first work is the field: the blur, and the key with it. What
  /// follows is the owner's — the dock hands the focus to a control whose own
  /// keys answer, so the page's shortcuts are back at once. The press after
  /// that is the page's.
  void _leaveField() {
    _focus.unfocus();
    widget.onEscape?.call();
  }

  Future<void> _send() async {
    final message = _text.text.trim();
    if (message.isEmpty || _sending) return;
    final t = context.t;
    final client = ref.read(vodClientProvider);
    final cookie = client.cookie;
    final hasSession = client.canWrite && cookie.contains('SESSDATA') && cookie.contains('bili_jct');
    if (!hasSession || widget.cid <= 0 || widget.aid <= 0) {
      if (widget.cid <= 0 || widget.aid <= 0) {
        showDsToast(context: context, title: t.vod.danmakuSendFailed, status: DsStatus.warning);
        return;
      }
      await showVodSignInPrompt(context);
      return;
    }
    setState(() => _sending = true);
    try {
      await client.sendDanmaku(
        cid: widget.cid,
        aid: widget.aid,
        bvid: widget.bvid,
        text: message,
        progress: widget.position(),
      );
      if (!mounted) return;
      _text.clear();
      setState(() => _sending = false);
      widget.onSent?.call(message);
      showDsToast(context: context, title: t.vod.danmakuSent, status: DsStatus.success);
    } on VodFailure catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      final text = error.message.toLowerCase();
      if (text.contains('bili_jct') || text.contains('csrf') || text.contains('cookie')) {
        await showVodSignInPrompt(context);
        return;
      }
      showDsToast(
        context: context,
        title: t.vod.danmakuSendFailed,
        description: error.message,
        status: DsStatus.danger,
      );
    } on Object {
      if (!mounted) return;
      setState(() => _sending = false);
      showDsToast(context: context, title: t.vod.danmakuSendFailed, status: DsStatus.danger);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    // The station's own composer: two capsules of one height — the words
    // sit in a pill the width the row gives, the send is a pill beside it
    // that lights when there is something to send. A dark stage wears the
    // pill translucent over the picture; a lit page wears the field's own
    // ground. The ink is set per side so the pill reads on either.
    final pill = DsTextFieldStyle(
      height: 36,
      borderRadius: BorderRadius.circular(18),
      background: widget.dark ? OnVideoColors.foreground.withValues(alpha: 0.12) : colors.field,
      borderColor: widget.dark ? OnVideoColors.foreground.withValues(alpha: 0.28) : colors.border,
      foreground: widget.dark ? OnVideoColors.foreground : colors.text,
      placeholderColor: widget.dark ? OnVideoColors.foreground.withValues(alpha: 0.65) : colors.textMuted,
      textStyle: theme.typography.body.copyWith(color: widget.dark ? OnVideoColors.foreground : colors.text),
    );
    final field = DsTextField(
      controller: _text,
      focusNode: _focus,
      autofocus: widget.autofocus,
      enabled: !_sending,
      placeholder: t.vod.danmakuInputHint,
      semanticLabel: t.vod.danmakuInputHint,
      onSubmitted: (_) => unawaited(_send()),
      style: pill,
    );
    final send = _sending ? null : () => unawaited(_send());
    const pillShape = DsButtonStyle(borderRadius: BorderRadius.all(Radius.circular(18)));
    final bar = LayoutBuilder(
      builder: (context, constraints) => Row(
        spacing: DsSpace.s8,
        children: [
          Expanded(child: field),
          // The dock's slot, where the word would cost the field its line:
          // the glyph alone in its capsule.
          if (constraints.maxWidth < _kWordedSendFrom)
            DsButton.icon(
              variant: DsButtonVariant.primary,
              size: DsSize.sm,
              style: pillShape,
              loading: _sending,
              icon: const DsIcon(DsIcons.send, size: 15),
              semanticLabel: t.vod.danmakuSend,
              onPressed: send,
            )
          else
            DsButton(
              variant: DsButtonVariant.primary,
              size: DsSize.sm,
              style: pillShape,
              loading: _sending,
              onPressed: send,
              child: Text(t.vod.danmakuSend),
            ),
        ],
      ),
    );
    if (widget.onEscape == null) return bar;
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{const SingleActivator(LogicalKeyboardKey.escape): _leaveField},
      child: bar,
    );
  }
}

/// Opens the danmaku composer in an app panel — the bar's door on narrow
/// docks where an inline box would squeeze the transport verbs out.
Future<void> showVodDanmakuSendPanel(
  BuildContext context, {
  required int cid,
  required int aid,
  required String bvid,
  required Duration Function() position,
}) {
  return showAppPanel<void>(
    context: context,
    builder: (panelContext) => AppPanel(
      title: Text(panelContext.t.vod.danmakuSend),
      minChildHeight: 0,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(top: DsSpace.s8, bottom: DsSpace.s16),
        child: VodDanmakuSendBar(
          cid: cid,
          aid: aid,
          bvid: bvid,
          position: position,
          dark: false,
          autofocus: true,
          onSent: (_) {
            if (panelContext.mounted) Navigator.of(panelContext).pop();
          },
        ),
      ),
    ),
  );
}
