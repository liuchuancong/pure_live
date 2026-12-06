import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/l10n/translations.dart';

import 'package:pure_live/shared/widgets/chrome_icon_button.dart';

/// A pushed page's own head on a touch shell: the back verb on the start
/// side, the page's name beside it, the page's actions on the end — the pane
/// header's one-row shape, so a page opened over the shell reads like the
/// narrow shell's own head line (back and a one-line title). The shell keeps
/// drawing the heads of its branch pages; a page pushed as its own route
/// wears this one.
///
/// The top safe area is the header's own business: a page hosts it as the
/// first row of its body and keeps its scaffold bare of an app bar.
final class PageHeader extends StatelessWidget {
  /// The header for a page titled [title], its [caption] after the title,
  /// its [actions] on the end side.
  const PageHeader({required this.title, this.caption, this.actions = const [], this.onBack, super.key});

  /// What the page is called; one line, ellipsized.
  final String title;

  /// A short word after the title ("抖音"): the page's platform, when the
  /// name alone could come from several — the followed cards name theirs,
  /// so a page opened from one reads the same.
  final String? caption;

  /// The page's own verbs, in the order they stand at the header's end.
  final List<Widget> actions;

  /// Steps back; null pops the route. A page whose back means something
  /// else — the import page's preview step returns to its source pane —
  /// hands that verb here.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final caption = this.caption;
    return SafeArea(
      bottom: false,
      child: DsPaneHeader(
        title: Row(
          children: [
            ChromeIconButton(
              icon: DsIcons.arrowLeft,
              semanticLabel: t.common.back,
              tooltip: t.common.back,
              onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: DsSpace.s8),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.title.copyWith(color: colors.text),
                        ),
                      ),
                      if (caption != null && caption.isNotEmpty) ...[
                        const SizedBox(width: DsSpace.s8),
                        // The caption keeps its own width: it is not a flex
                        // child, so it is laid out first (capped at a safe
                        // share of the row) and only then does the title
                        // take the rest — two loose flex children would
                        // each cap at half the row and clip a long title
                        // even with a one-word caption beside it.
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.6),
                          child: Text(
                            caption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.caption.copyWith(color: colors.textMuted),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
        actions: actions,
      ),
    );
  }
}
