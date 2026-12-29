import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/shared.dart';

/// The detail pages' blurb, folded to [maxLines] until the viewer asks for
/// the rest: the 展开 verb only appears when the words actually run past the
/// fold, measured the same way on both pages so neither invents its own.
final class AppFoldedText extends StatefulWidget {
  const AppFoldedText({required this.text, this.maxLines = 6, super.key});

  /// The blurb's words.
  final String text;

  /// The lines the fold holds; the archive keeps six, the season two.
  final int maxLines;

  @override
  State<AppFoldedText> createState() => _AppFoldedTextState();
}

final class _AppFoldedTextState extends State<AppFoldedText> {
  bool _expanded = false;

  @override
  void didUpdateWidget(covariant AppFoldedText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text || oldWidget.maxLines != widget.maxLines) {
      _expanded = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = DsTheme.colorsOf(context);
    final style = DsTheme.of(context).typography.body.copyWith(color: colors.textMuted);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          maxLines: widget.maxLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final overflows = painter.didExceedMaxLines;
        painter.dispose();
        if (!overflows) return Text(widget.text, style: style);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: DsSpace.s4,
          children: [
            AnimatedSize(
              // An expand/collapse is a size change, but desen_ui's own
              // accordion draws it on the tone spring — a bouncing text
              // block reads as wobble, so the no-bounce spring wins.
              duration: PlMotion.of(context).tone,
              curve: PlMotion.of(context).toneCurve,
              alignment: AlignmentDirectional.topStart,
              child: Text(
                widget.text,
                maxLines: _expanded ? null : widget.maxLines,
                overflow: _expanded ? null : TextOverflow.ellipsis,
                style: style,
              ),
            ),
            DsButton(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              semanticExpanded: _expanded,
              onPressed: () => setState(() => _expanded = !_expanded),
              child: Text(_expanded ? t.common.collapse : t.common.expand),
            ),
          ],
        );
      },
    );
  }
}
