/// The station's trending searches — the billboard its own search page
/// opens with: a caption over ranked rows, the first three in the accent,
/// each a door to its search. One column on a narrow page, two where the
/// width holds them; an empty board answers silent. The board carries no
/// state of its own: the words come from the hot-words provider and the
/// search belongs to the page, handed in as `onPick`.
library;

import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_vod/live_vod.dart' show VodHotWord;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/vod/browse/vod_hot_words.dart' show vodHotWordsProvider;
import 'package:pure_live/shared/images/app_image_cache.dart' show cachedImage;

/// The width from which the board runs in two columns.
const double kVodHotSearchColumnsFrom = 720;

/// The word as the billboard writes it, without any markup the station
/// wraps a campaign word in.
String vodHotWordLabel(VodHotWord word) {
  final shown = word.showName.trim();
  return (shown.isEmpty ? word.keyword : shown).replaceAll(RegExp('<[^>]*>'), '');
}

/// Draws the board; [onPick] searches the word.
final class VodHotSearch extends ConsumerWidget {
  /// The board for the station's trending words.
  const VodHotSearch({required this.onPick, this.maxWidth, super.key});

  /// Runs the word's search.
  final ValueChanged<String> onPick;

  /// The board's own breadth under a wide window; null lets it fill the
  /// column it stands in.
  final double? maxWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final words = ref.watch(vodHotWordsProvider).value ?? const <VodHotWord>[];
    if (words.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s8,
      children: [
        Row(
          spacing: DsSpace.s6,
          children: [
            DsIcon(DsIcons.flame, size: theme.sizes.iconSm, color: colors.accentText),
            Text(t.vod.hotSearchTitle, style: theme.typography.caption.copyWith(color: colors.textMuted)),
          ],
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= kVodHotSearchColumnsFrom ? 2 : 1;
            // The board reads down its ranks and then the next column: the
            // first half, then the second.
            final per = (words.length + columns - 1) ~/ columns;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DsSpace.s16,
              children: [
                for (var column = 0; column < columns; column++)
                  Expanded(
                    child: Column(
                      children: [
                        for (final (index, word) in words.skip(column * per).take(per).indexed)
                          _HotWordRow(
                            rank: column * per + index + 1,
                            label: vodHotWordLabel(word),
                            icon: word.icon,
                            onPick: () => onPick(word.keyword),
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// One ranked word: its number, the word, and the billboard's own mark
/// where it pinned one.
final class _HotWordRow extends StatelessWidget {
  const _HotWordRow({required this.rank, required this.label, required this.onPick, this.icon});

  final int rank;
  final String label;
  final String? icon;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final lead = rank <= 3;
    return DsPressable(
      semanticLabel: label,
      onPressed: () {
        unawaited(HapticFeedback.selectionClick());
        onPick();
      },
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return DsFocusRing(
          focused: states.contains(WidgetState.focused),
          borderRadius: BorderRadius.circular(theme.radii.control(8)),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s8, vertical: DsSpace.s6),
            child: Row(
              spacing: DsSpace.s8,
              children: [
                SizedBox(
                  width: 22,
                  child: Text(
                    '$rank',
                    style: theme.typography.numeric(
                      theme.typography.labelStrong.copyWith(
                        color: lead ? colors.accentText : colors.textSubtle,
                        fontWeight: lead ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.body.copyWith(color: lit ? colors.accentText : colors.text),
                  ),
                ),
                if (icon case final icon? when icon.trim().isNotEmpty)
                  Image(image: cachedImage(icon, policy: ImageCachePolicies.platformIcon), width: 16, height: 16),
              ],
            ),
          ),
        );
      },
    );
  }
}
