import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/layout/adaptive_layout_scope.dart' show AdaptiveLayoutScope;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;

/// The words this device searched before: the reference's 搜索历史 — one
/// caption title, the wall's clear beside the words it clears, and one chip
/// per word. A chip presses into asking again, and its remove glyph rides
/// inside it, dimmed-but-there for the touch that has no hover to reveal it
/// — two verbs in one mark instead of a delete button drifting beside every
/// chip (the live cover corners' reveal idiom).
///
/// The wall carries no state of its own: the words, the removal and the
/// clear belong to the page's history store, handed in as callbacks. It
/// answers empty and silent when the store is — the page keeps its own idle
/// face where it wants one.
final class SearchHistoryWall extends StatelessWidget {
  /// Builds the wall under [title]; [clearLabel] names the clear verb and
  /// the whole-wall ask runs before [onClear] fires.
  const SearchHistoryWall({
    required this.title,
    required this.clearLabel,
    required this.removeLabel,
    required this.words,
    required this.onPick,
    required this.onRemove,
    required this.onClear,
    this.maxWidth,
    super.key,
  });

  /// The caption above the wall.
  final String title;

  /// The clear verb's own words — the button's label and the confirm's verb.
  final String clearLabel;

  /// One word's way out, named for the reader: the tooltip and the remove
  /// button's semantic label both say the word leaving.
  final String Function(String word) removeLabel;

  /// The words, newest first, as the store keeps them.
  final List<String> words;

  /// Runs the word's search again.
  final ValueChanged<String> onPick;

  /// Forgets one word.
  final ValueChanged<String> onRemove;

  /// Forgets the whole wall, after the confirm said so.
  final VoidCallback onClear;

  /// The wall's own breadth under a wide window; null lets it fill the
  /// column it stands in (the inline walls under the field).
  final double? maxWidth;

  /// Asks before the whole wall goes: a full clear cannot be undone, and
  /// the button sits beside chips a slip of the finger can reach.
  Future<void> _confirmClear(BuildContext context) async {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.common.clearSearchHistoryTitle,
      description: t.common.clearSearchHistoryBody,
      confirmLabel: clearLabel,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    onClear();
  }

  @override
  Widget build(BuildContext context) {
    if (words.isEmpty) return const SizedBox.shrink();
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final caption = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.typography.caption.copyWith(color: colors.textMuted),
    );
    final clear = DsButton(
      size: DsSize.sm,
      variant: DsButtonVariant.ghost,
      onPressed: () => unawaited(_confirmClear(context)),
      child: Text(clearLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
    final wall = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The clear verb stays beside the words it clears: one line on a
        // roomy window, its own stacked line under a narrow one or a large
        // text scale, where a squeezed row would clip both.
        LayoutBuilder(
          builder: (context, constraints) {
            final roomy = constraints.maxWidth >= 520 && AdaptiveLayoutScope.textScalerOf(context).scale(14) <= 21;
            if (roomy) {
              return Row(
                spacing: DsSpace.s8,
                children: [
                  Expanded(child: caption),
                  clear,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s4,
              children: [
                caption,
                Align(alignment: AlignmentDirectional.centerEnd, child: clear),
              ],
            );
          },
        ),
        const SizedBox(height: DsSpace.s8),
        Wrap(
          spacing: DsSpace.s8,
          runSpacing: DsSpace.s8,
          children: [
            for (final word in words)
              _SearchHistoryChip(
                word: word,
                removeLabel: removeLabel(word),
                onPick: () => onPick(word),
                onRemove: () => onRemove(word),
              ),
          ],
        ),
      ],
    );
    if (maxWidth == null) return wall;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth!),
      child: wall,
    );
  }
}

/// One searched word as its own mark: the chip presses into asking again,
/// and its remove glyph rides inside it, revealed while the pointer or the
/// focus rests — two verbs in one mark instead of a delete button drifting
/// beside every chip (the live cover corners' reveal idiom).
final class _SearchHistoryChip extends StatelessWidget {
  const _SearchHistoryChip({
    required this.word,
    required this.removeLabel,
    required this.onPick,
    required this.onRemove,
  });

  final String word;
  final String removeLabel;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = theme.colors;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: DsPressable(
        semanticLabel: word,
        onPressed: onPick,
        builder: (context, states, _) {
          final rested = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
          return Container(
            height: theme.sizes.sm,
            padding: const EdgeInsetsDirectional.only(start: DsSpace.s12, end: DsSpace.s4),
            decoration: BoxDecoration(
              color: rested ? colors.hover : const Color(0x00000000),
              borderRadius: BorderRadius.circular(theme.sizes.sm / 2),
              border: Border.all(color: colors.borderChip),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: DsSpace.s4,
              children: [
                Flexible(
                  child: Text(
                    word,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.labelStrong.copyWith(color: rested ? colors.text : colors.textMuted),
                  ),
                ),
                AnimatedOpacity(
                  opacity: rested ? 1 : 0.6,
                  duration: theme.motion.toneDuration,
                  curve: theme.motion.toneCurve,
                  child: DsTooltip(
                    message: removeLabel,
                    excludeFromSemantics: true,
                    child: DsButton.icon(
                      variant: DsButtonVariant.ghost,
                      size: DsSize.xs,
                      semanticLabel: removeLabel,
                      onPressed: onRemove,
                      icon: const DsIcon(DsIcons.x, size: 14),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
