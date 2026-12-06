/// Asks for a position in a list and answers it; an empty or unknown answer
/// leaves the caller where it was. The two player pages' 跳转 dialogs were
/// one shape drawn twice — the parts' `P` numbers here, the episodes' index
/// numbers there — and are one dialog now: the caller keeps its own parse.
library;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/shared/shared.dart';

/// The ask: a number field over `1–[count]`, cancelled or confirmed. The
/// parse runs on the caller's terms — a `P` number, an episode index, a
/// plain row position are each their own reading. An answer the parse
/// refuses keeps the ask open with a word of why: a dialog that closes and
/// does nothing reads as a broken button.
///
/// The field's controller belongs to the content widget, not to this
/// function: the future completes at pop, while the route's exit animation
/// keeps the field alive for a few hundred milliseconds more, and a
/// controller disposed under a mounted field is an exception away.
Future<int?> showVodJumpDialog(
  BuildContext context, {
  required String title,
  required int count,
  required int? Function(String typed) parse,
}) {
  return showAppDialog<int>(
    context: context,
    builder: (dialogContext) => _JumpAsk(title: title, count: count, parse: parse),
  );
}

final class _JumpAsk extends StatefulWidget {
  const _JumpAsk({required this.title, required this.count, required this.parse});

  final String title;
  final int count;
  final int? Function(String typed) parse;

  @override
  State<_JumpAsk> createState() => _JumpAskState();
}

final class _JumpAskState extends State<_JumpAsk> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(BuildContext dialogContext) {
    final position = widget.parse(_controller.text);
    if (position == null) {
      showDsToast(
        context: dialogContext,
        title: dialogContext.t.vod.jumpRangeInvalid(count: widget.count),
        status: DsStatus.danger,
      );
      return;
    }
    Navigator.of(dialogContext).pop(position);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return AppDialog(
      title: Text(widget.title),
      // The TV shape: the field reads as one run of text until OK, since a
      // live field would eat the remote's arrows for caret moves. Off a TV
      // build this is the same DsTextField as before.
      description: TvInputField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        placeholder: '1–${widget.count}',
        semanticLabel: widget.title,
        onSubmitted: (_) => _submit(context),
      ),
      actions: [
        DsButton(
          variant: DsButtonVariant.ghost,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.common.cancel),
        ),
        DsButton(onPressed: () => _submit(context), child: Text(t.common.confirm)),
      ],
    );
  }
}
