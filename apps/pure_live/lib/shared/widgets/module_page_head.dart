import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;

/// The app's one in-place page head: the 44px line a module page opens
/// with — the title, a muted description beside it, and the page's verbs at
/// the end. The live module's screens draw this row in their own file; this
/// is the shared contract for every module that wants the same line without
/// importing another module's views.
///
/// A page applies its own inset padding around it and draws its own control
/// lines under it; the row never folds the verbs — the title and description
/// give way first, so the verbs stay visible to the width the page already
/// supports — and a page whose verbs ride the shell's head instead passes
/// none.
///
/// A narrow page is named by the shell's head line — its bar names the tab,
/// its breadcrumb the page — so there the head drops the title and answers
/// with what the shell cannot say: the description as one muted line, and
/// the verbs. With neither it draws nothing.
/// The content tabs a module page wears under its head: the head line's own
/// 44, flush with the page's inset, the hairline running under the row. One
/// style for every station's list — the video station's feed toolbar keeps
/// its own copy beside the verbs that share its row.
const DsTabsStyle kModuleTabsStyle = DsTabsStyle(height: 44, padding: EdgeInsets.zero);

final class ModulePageHead extends StatelessWidget {
  const ModulePageHead({required this.title, this.description, this.actions = const <Widget>[], super.key});

  /// The page's name, in the head's strong label.
  final String title;

  /// The muted facts beside the name — the counts, a refresh's stamp. Null
  /// leaves the title alone on the line.
  final String? description;

  /// The page's verbs, laid out at the row's end.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final narrow = PageLayoutScope.isNarrow(context);
    if (narrow && description == null && actions.isEmpty) return const SizedBox.shrink();
    return Semantics(
      // The narrow line carries facts, not the page's name.
      header: !narrow,
      child: ConstrainedBox(
        // A facts line takes the height of its text; only a titled head
        // holds the 44px line.
        constraints: BoxConstraints(minHeight: narrow ? 0 : 44),
        child: Row(
          spacing: DsSpace.s8,
          children: [
            Expanded(
              child: narrow
                  ? (description == null
                        ? const SizedBox.shrink()
                        : Text(
                            description!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.small.copyWith(color: colors.textMuted),
                          ))
                  : Text.rich(
                      TextSpan(
                        children: [
                          // The page declares itself at the heading's voice: the
                          // label's 13px line read as a row caption, and the page
                          // — the hottest thing in the window — opened smaller
                          // than the cards it lists.
                          TextSpan(
                            text: title,
                            style: theme.typography.heading.copyWith(color: colors.text),
                          ),
                          if (description != null) ...[
                            TextSpan(
                              text: '  ·  ',
                              style: theme.typography.small.copyWith(color: colors.textSubtle),
                            ),
                            TextSpan(
                              text: description,
                              style: theme.typography.small.copyWith(color: colors.textMuted),
                            ),
                          ],
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}
