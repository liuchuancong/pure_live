import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/widgets/app_panel.dart';

/// The player panels' list section: DsList's own border hairline and ink,
/// moved to an inner ring so the scroll viewport cannot clip the card's outer
/// ring at its left and right edges.
DsListSectionStyle _playerListSectionStyle(DsThemeData theme, BuildContext context) {
  final base = DsListSection.defaultStyle(theme);
  final shadows = <DsShadow>[
    for (final shadow in base.shadows ?? const <DsShadow>[])
      if (!shadow.inset && shadow.blur == 0 && shadow.offset == Offset.zero && !shadow.isOutline)
        DsShadow.innerRing(shadow.color, hairline: true)
      else
        shadow,
  ];
  if (shadows.isEmpty) {
    shadows.add(DsShadow.innerRing(DsTheme.colorsOf(context).border, hairline: true));
  }
  return base.merge(DsListSectionStyle(shadows: shadows));
}

/// Builds the container's content: [labeled] is true where the groups need
/// their names; the panel keeps them on.
typedef PlayerMoreContent = Widget Function(BuildContext context, {required bool labeled});

/// Opens a player's more container on the component library's own panel
/// ([DsPanel] through [showDsPanel]): the library brings the chrome, the
/// header, the scroll and the escape, so no page hand-writes a second glass
/// box. The host brings its tiles and its rows ([PlayerMoreTiles],
/// [PlayerMoreRow]); the container is an index of the homes that have no bar,
/// not a second copy of the verbs the bars already carry.
///
/// The live room's panel is the shape every player's answers to: the round
/// action tiles over one list section of settings, a switch on the row of a
/// setting that is on or off, the choice's current word and a chevron on the
/// row of one that is picked — the pick itself on a panel of its own
/// ([showPlayerChoicePanel]).
Future<void> showPlayerMoreContainer(BuildContext context, {required PlayerMoreContent content, String? title}) {
  return showAppPanel<void>(
    context: context,
    builder: (context) {
      final theme = DsTheme.of(context);
      return AppPanel(
        title: Text(title ?? context.t.common.more),
        child: DsListRowTheme(
          // The player's lists run at the library's own measure — the same
          // rule the choice panel below keeps: the app's settings-sized rows
          // and flat sections stop at this subtree, and the settings group
          // reads as the card the library draws it as.
          data: DsListRowThemeData(style: DsListRow.defaultStyle(theme)),
          child: DsListSectionTheme(
            data: DsListSectionThemeData(style: _playerListSectionStyle(theme, context)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DsSpace.s8,
              children: [content(context, labeled: true)],
            ),
          ),
        ),
      );
    },
  );
}

/// A group's name over its rows, quiet enough to read as a heading and not
/// another setting — the component library's own section-header measure.
Widget playerMoreSectionLabel(BuildContext context, String label) {
  final theme = DsTheme.of(context);
  final colors = DsTheme.colorsOf(context);
  return Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s4, DsSpace.s8, DsSpace.s4, DsSpace.s4),
    child: Text(
      label,
      style: theme.typography.caption.copyWith(color: colors.textMuted, fontWeight: FontWeight.w700),
    ),
  );
}

/// A settings row, drawn with the component library's own list row — the
/// room's more panel reads the same part — so a row carries its [leading]
/// icon, its title at the list's height and its value as a muted detail
/// before the chevron. Where the verb is a choice between known values
/// ([trailing]), the choices stand at the row's end instead.
final class PlayerMoreRow extends StatelessWidget {
  /// The row for one setting or verb.
  const PlayerMoreRow({
    required this.label,
    required this.value,
    required this.onTap,
    this.leading,
    this.trailing,
    super.key,
  });

  final String label;

  /// The row's own icon, the room list's 16 px glyph; null draws none.
  final DsIconData? leading;

  /// The value's word before the chevron; null draws the chevron alone.
  final String? value;

  /// Runs the verb; null leaves the row inert.
  final VoidCallback? onTap;

  /// A control drawn at the row's end instead of the value-plus-chevron:
  /// the segment choices.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final hasDetail = value != null && trailing == null;
    final icon = leading;
    return DsListRow(
      title: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      leading: icon == null ? null : DsIcon(icon),
      detail: hasDetail ? Text(value!) : null,
      trailing: trailing,
      showChevron: trailing == null && onTap != null,
      onPressed: onTap,
    );
  }
}

/// The more panel's verb hues: a verb wears one colour on every player, the
/// share sheet's own rule — the hue says which verb it is before its word is
/// read. Each sits deep enough for the white glyph's 3:1; a palette's lighter
/// originals fell under. Only the hues a tile draws today are named: a verb
/// that gains a tile brings its own, beside these.
abstract final class PlayerMoreHues {
  /// Handing the picture out: a share, a link.
  static const share = Color(0xFF1F9D63);

  /// The like pair's one-tap three — coin, like and favourite together.
  /// The station's own pink, deep enough for the white glyph's 3:1.
  static const triple = Color(0xFFC2325E);

  /// The address on the clipboard.
  static const copyLink = Color(0xFF4F8CFF);

  /// The same picture in another app, another player.
  static const openExternal = Color(0xFFB45309);

  /// To a receiver elsewhere in the room.
  static const cast = Color(0xFF8B5CF6);

  /// Somewhere else for the picture: another stream, the small window, the
  /// layout turned over.
  static const switchOver = Color(0xFF0284C7);

  /// Sound without the picture.
  static const audio = Color(0xFFE11D48);

  /// The page's own facts, read in one sheet.
  static const info = Color(0xFF64748B);

  /// A copy kept on the disk.
  static const download = Color(0xFF0F766E);

  /// Kept for later on the account's own shelf — 稍后再看.
  static const watchLater = Color(0xFF4338CA);

  /// Where the files are.
  static const folder = Color(0xFFA16207);

  /// The list to choose from — a channel list, a programme guide.
  static const guide = Color(0xFF1D4ED8);

  /// The stream's own measurements.
  static const stats = Color(0xFF475569);

  /// From the top again.
  static const loop = Color(0xFF0E7490);
}

/// One action of the more panel: a round tile, its glyph over its word —
/// the share sheet's shape. [color] is the verb's hue ([PlayerMoreHues]);
/// null keeps the tile neutral — the theme's own ground under the theme's
/// ink, the station's sheet's quiet circle. [lit] wears the theme's accent
/// whatever the hue: the on state of a verb that toggles.
final class PlayerMoreTile extends StatelessWidget {
  /// The tile for one verb.
  const PlayerMoreTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
    this.lit = false,
    super.key,
  });

  /// The verb's hue ([PlayerMoreHues]); null keeps the tile neutral.
  final Color? color;

  /// The verb's glyph.
  final DsIconData icon;

  /// The verb's word under the circle.
  final String label;

  /// Runs the verb; null greys the tile out.
  final VoidCallback? onTap;

  /// Whether the verb is on.
  final bool lit;

  @override
  Widget build(BuildContext context) {
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final enabled = onTap != null;
    final neutral = color == null;
    return DsPressable(
      semanticLabel: label,
      selected: enabled && lit,
      onPressed: onTap,
      builder: (context, states, _) => Column(
        mainAxisSize: MainAxisSize.min,
        spacing: DsSpace.s4,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: !enabled
                  ? colors.border
                  : lit
                  ? colors.accent
                  : (neutral ? colors.hover : color),
            ),
            child: DsIcon(
              icon,
              size: 20,
              color: !enabled ? colors.textMuted : (neutral ? colors.text : const Color(0xFFFFFFFF)),
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.typography.caption.copyWith(color: enabled ? colors.text : colors.textMuted),
          ),
        ],
      ),
    );
  }
}

/// The more panel's action tiles, [perRow] to a row and each an equal share of
/// it, the rows wrapping as the verbs need — what the panel does, over what it
/// sets.
final class PlayerMoreTiles extends StatelessWidget {
  /// Lays [tiles] out, three to a row unless [perRow] says otherwise.
  const PlayerMoreTiles({required this.tiles, this.perRow = 3, super.key});

  /// The verbs, in the order they are read.
  final List<Widget> tiles;

  /// How many tiles stand on one row.
  final int perRow;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final share = (constraints.maxWidth - (perRow - 1) * DsSpace.s12) / perRow;
          return Wrap(
            spacing: DsSpace.s12,
            runSpacing: DsSpace.s12,
            children: [for (final tile in tiles) SizedBox(width: share, child: tile)],
          );
        },
      ),
    );
  }
}

/// One choice in a choice panel: its words, whether it is the live one, and
/// the verb that applies it.
final class PlayerChoiceOption {
  /// One choice.
  const PlayerChoiceOption({required this.label, required this.selected, required this.onPick, this.detail});

  /// The choice's words.
  final String label;

  /// A muted second line — a rendition's codec, a line's format.
  final String? detail;

  /// Whether this is the current choice; its row carries the check.
  final bool selected;

  /// Applies the choice; null on a choice this session cannot make — a rung
  /// the ladder lists but hands no stream for. Its row stays in the list as
  /// a muted word, its [detail] saying why.
  final VoidCallback? onPick;
}

/// One choice's row: a live one carries its check and applies itself; one
/// this session cannot make stays in the list, muted, with its reason.
Widget _choiceRow(BuildContext sheetContext, PlayerChoiceOption option, DsColors colors) {
  final pick = option.onPick;
  return DsListRow(
    title: Text(option.label, style: pick == null ? TextStyle(color: colors.textMuted) : null),
    detail: option.detail == null ? null : Text(option.detail!),
    trailing: option.selected ? DsIcon(DsIcons.check, size: 16, color: colors.accent) : null,
    onPressed: pick == null
        ? null
        : () {
            Navigator.of(sheetContext).pop();
            pick();
          },
  );
}

/// Opens [title]'s own choice panel: the component library's panel — a side
/// panel on a wide window, a bottom sheet on a narrow one — listing [options]
/// in one list, the live one check-marked. A pick applies itself and puts the
/// panel away; a choice with nothing to pick stays listed and muted.
///
/// Opened from inside the more container — the usual case, a settings row
/// handing over to its own list — it closes that container first, the
/// sheet's own traffic rule; that is [closeOver]. A page opening the list
/// straight from its own chrome passes false: with nothing over the page to
/// close, the pop would take the page itself.
Future<void> showPlayerChoicePanel(
  BuildContext context, {
  required String title,
  required List<PlayerChoiceOption> options,
  bool closeOver = true,
  DsPanelPresentation presentation = DsPanelPresentation.auto,
}) {
  if (closeOver) Navigator.of(context).pop();
  return showAppPanel<void>(
    context: context,
    presentation: presentation,
    builder: (sheetContext) {
      final colors = DsTheme.colorsOf(sheetContext);
      // The player's lists run at the library's own measure: the app's
      // settings-sized rows and paddings stop at this subtree.
      final theme = DsTheme.of(sheetContext);
      return AppPanel(
        title: Text(title),
        child: DsListRowTheme(
          data: DsListRowThemeData(style: DsListRow.defaultStyle(theme)),
          child: DsListSectionTheme(
            data: DsListSectionThemeData(style: _playerListSectionStyle(theme, sheetContext)),
            child: DsListSection(children: [for (final option in options) _choiceRow(sheetContext, option, colors)]),
          ),
        ),
      );
    },
  );
}
