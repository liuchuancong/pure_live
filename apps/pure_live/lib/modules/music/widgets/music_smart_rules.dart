import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/library/smart/music_smart_playlists.dart';
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart' show musicBrowseSourceLabel;
import 'package:pure_live/shared/widgets/app_dialog.dart' show AppDialog, showAppDialog;

/// The smart playlist's surfaces: the dialog that writes a rule set, the card
/// that rides the mine tab's rail, and the way into a list's page.
///
/// A smart list owns no songs of its own — it is a question the library
/// answers afresh — so the card shows the rules it asks, not a cover, and the
/// page it opens is the live answer, not a copy.

/// Opens the smart list's page — the library's live answer to its rules.
void openMusicSmartList(BuildContext context, {required String id}) {
  unawaited(context.push(RouteNames.musicCollectionFor(kind: 'smart', key: id)));
}

/// Asks for a smart playlist's name and rules — [existing] present edits that
/// list, absent creates a new one. The returned playlist is the one written;
/// null means the viewer backed out or the write failed.
Future<MusicSmartPlaylist?> showSmartPlaylistDialog(
  BuildContext context,
  WidgetRef ref, {
  MusicSmartPlaylist? existing,
}) async {
  final t = context.t;
  final nameController = TextEditingController(text: existing?.name ?? '');
  var match = existing?.match ?? MusicSmartMatch.all;
  final rules = <MusicSmartRule>[
    if (existing case final smart?) ...smart.rules,
  ];
  if (rules.isEmpty) rules.add(const MusicSmartRule(kind: MusicSmartRuleKind.text));
  var saved = false;
  final written = await showAppDialog<MusicSmartPlaylist>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AppDialog(
        title: Text(existing == null ? t.music.smartCreate : t.music.smartEdit),
        description: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            DsTextField(
              controller: nameController,
              clearable: true,
              autofocus: existing == null,
              placeholder: t.music.smartNameHint,
              onSubmitted: (_) => _save(context, ref, nameController, rules, match, existing, () => saved = true),
            ),
            // The rules join with and or with or — the one switch the list's
            // meaning turns on.
            DsSegmentedControl<MusicSmartMatch>(
              value: match,
              onChanged: (value) => setState(() => match = value),
              segments: [
                DsSegment(value: MusicSmartMatch.all, label: Text(t.music.smartMatchAll)),
                DsSegment(value: MusicSmartMatch.any, label: Text(t.music.smartMatchAny)),
              ],
            ),
            // A rule per line; the list is capped at its own height and
            // scrolls there — the dialog already scrolls as a whole, so a
            // longer rule set grows the card until this ceiling and then
            // takes over.
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: DsSpace.s4,
                  children: [
                    for (var index = 0; index < rules.length; index++)
                      _RuleLine(
                        rule: rules[index],
                        onRule: (rule) => setState(() => rules[index] = rule),
                        onRemove: rules.length <= 1 ? null : () => setState(() => rules.removeAt(index)),
                      ),
                  ],
                ),
              ),
            ),
            DsButton(
              variant: DsButtonVariant.ghost,
              size: DsSize.sm,
              leading: const DsIcon(DsIcons.plus, size: 16),
              onPressed: () => setState(() {
                rules.add(const MusicSmartRule(kind: MusicSmartRuleKind.text));
              }),
              child: Text(t.music.smartAddRule),
            ),
          ],
        ),
        actions: [
          DsButton(
            variant: DsButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.t.common.cancel),
          ),
          DsButton(
            onPressed: () => _save(context, ref, nameController, rules, match, existing, () => saved = true),
            child: Text(existing == null ? context.t.common.save : context.t.common.save),
          ),
        ],
      ),
    ),
  );
  nameController.dispose();
  // The pop-only paths (cancel, scrim, escape) wrote nothing and answer null;
  // the save path hands back the written list so the caller can open it.
  if (!saved || written == null) return null;
  return written;
}

Future<void> _save(
  BuildContext context,
  WidgetRef ref,
  TextEditingController nameController,
  List<MusicSmartRule> rules,
  MusicSmartMatch match,
  MusicSmartPlaylist? existing,
  void Function() markSaved,
) async {
  final t = context.t;
  final name = nameController.text.trim();
  if (name.isEmpty) {
    showDsToast(context: context, title: t.music.smartNameRequired, status: DsStatus.warning);
    return;
  }
  final kept = rules.where(_ruleComplete).toList();
  if (kept.isEmpty) {
    showDsToast(context: context, title: t.music.smartRulesRequired, status: DsStatus.warning);
    return;
  }
  final controller = ref.read(musicSmartPlaylistsProvider.notifier);
  final written = existing == null
      ? await controller.create(name, kept, match: match)
      : await controller.update(existing.id, name: name, rules: kept, match: match).then(
          (ok) => ok ? controller.find(existing.id) : null,
        );
  if (!context.mounted) return;
  if (written == null) {
    final atLimit = ref.read(musicSmartPlaylistsProvider).length >= kMusicSmartPlaylistLimit;
    showDsToast(
      context: context,
      title: atLimit ? t.music.playlistLimitReached : t.music.smartWriteFailed,
      status: atLimit ? DsStatus.warning : DsStatus.danger,
    );
    return;
  }
  markSaved();
  Navigator.of(context).pop(written);
}

/// Whether a rule says enough to be saved: a text rule carries words, a
/// duration rule names at least one bound.
bool _ruleComplete(MusicSmartRule rule) => switch (rule.kind) {
  MusicSmartRuleKind.text => rule.text.trim().isNotEmpty,
  MusicSmartRuleKind.duration => rule.minSeconds != null || rule.maxSeconds != null,
  MusicSmartRuleKind.source => rule.sourceId.isNotEmpty,
  MusicSmartRuleKind.liked => true,
};

/// One rule's line: its kind, the controls that kind takes, and the remove
/// verb — the last rule stays while it is the only one, since a list with no
/// rules answers no songs.
final class _RuleLine extends ConsumerWidget {
  const _RuleLine({required this.rule, required this.onRule, required this.onRemove});

  final MusicSmartRule rule;

  final ValueChanged<MusicSmartRule> onRule;

  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final controls = switch (rule.kind) {
      MusicSmartRuleKind.text => <Widget>[
        DsSelect<MusicSmartField>(
          value: rule.field,
          semanticLabel: t.music.smartFieldLabel,
          options: [
            DsSelectOption(value: MusicSmartField.title, label: t.music.smartFieldTitle),
            DsSelectOption(value: MusicSmartField.artist, label: t.music.smartFieldArtist),
            DsSelectOption(value: MusicSmartField.album, label: t.music.smartFieldAlbum),
            DsSelectOption(value: MusicSmartField.genre, label: t.music.smartFieldGenre),
          ],
          onChanged: (field) {
            if (field != null) onRule(MusicSmartRule(kind: rule.kind, field: field, text: rule.text));
          },
        ),
        Expanded(
          child: DsTextField(
            initialValue: rule.text,
            clearable: true,
            placeholder: t.music.smartTextHint,
            onChanged: (text) => onRule(MusicSmartRule(kind: rule.kind, field: rule.field, text: text)),
          ),
        ),
      ],
      MusicSmartRuleKind.liked => <Widget>[Expanded(child: Text(t.music.smartRuleLiked))],
      MusicSmartRuleKind.duration => <Widget>[
        DsSelect<int?>(
          value: rule.minSeconds,
          semanticLabel: t.music.smartDurationMin,
          options: [
            DsSelectOption<int?>(value: null, label: t.music.smartDurationAny),
            for (final minutes in const [1, 2, 3, 4, 5])
              DsSelectOption<int?>(value: minutes * 60, label: t.music.smartMinutes(count: minutes)),
          ],
          onChanged: (seconds) =>
              onRule(MusicSmartRule(kind: rule.kind, minSeconds: seconds, maxSeconds: rule.maxSeconds)),
        ),
        DsSelect<int?>(
          value: rule.maxSeconds,
          semanticLabel: t.music.smartDurationMax,
          options: [
            DsSelectOption<int?>(value: null, label: t.music.smartDurationAny),
            for (final minutes in const [2, 3, 4, 5, 6, 8, 10])
              DsSelectOption<int?>(value: minutes * 60, label: t.music.smartMinutes(count: minutes)),
          ],
          onChanged: (seconds) =>
              onRule(MusicSmartRule(kind: rule.kind, minSeconds: rule.minSeconds, maxSeconds: seconds)),
        ),
      ],
      MusicSmartRuleKind.source => <Widget>[
        Expanded(
          child: DsSelect<String>(
            value: rule.sourceId,
            semanticLabel: t.music.smartRuleSource,
            options: [
              for (final source in ref.watch(musicSourceListProvider))
                DsSelectOption(value: source.id, label: musicBrowseSourceLabel(ref, t, source.id)),
            ],
            onChanged: (sourceId) =>
                onRule(MusicSmartRule(kind: rule.kind, sourceId: sourceId ?? rule.sourceId)),
          ),
        ),
      ],
    };
    return Row(
      spacing: DsSpace.s8,
      children: [
        DsSelect<MusicSmartRuleKind>(
          value: rule.kind,
          semanticLabel: t.music.smartKindLabel,
          options: [
            DsSelectOption(value: MusicSmartRuleKind.text, label: t.music.smartRuleText),
            DsSelectOption(value: MusicSmartRuleKind.liked, label: t.music.smartRuleLiked),
            DsSelectOption(value: MusicSmartRuleKind.duration, label: t.music.smartRuleDuration),
            DsSelectOption(value: MusicSmartRuleKind.source, label: t.music.smartRuleSource),
          ],
          onChanged: (kind) {
            if (kind == null) return;
            onRule(MusicSmartRule(
              kind: kind,
              field: rule.field,
              text: kind == MusicSmartRuleKind.text ? rule.text : '',
              minSeconds: kind == MusicSmartRuleKind.duration ? rule.minSeconds : null,
              maxSeconds: kind == MusicSmartRuleKind.duration ? rule.maxSeconds : null,
              sourceId: kind == MusicSmartRuleKind.source ? rule.sourceId : '',
            ));
          },
        ),
        ...controls,
        DsTooltip(
          excludeFromSemantics: true,
          message: t.music.smartRemoveRule,
          child: DsButton.icon(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            semanticLabel: t.music.smartRemoveRule,
            onPressed: onRemove,
            icon: const DsIcon(DsIcons.trash2, size: 15),
          ),
        ),
      ],
    );
  }
}

/// One smart list's card on the mine tab's rail: the rules it asks, not a
/// cover — the wand tile, the name, and the counts line.
final class MusicSmartCard extends ConsumerWidget {
  /// Draws the card.
  const MusicSmartCard({required this.playlist, required this.onOpen, required this.onEdit, required this.onDelete, super.key});

  /// The list the card names.
  final MusicSmartPlaylist playlist;

  /// Opens the list's page.
  final VoidCallback onOpen;

  /// Opens the rules dialog again.
  final VoidCallback onEdit;

  /// Deletes the list, behind the caller's own confirm.
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    // The live count, so the card answers like the page would today.
    final count = ref.watch(musicSmartTracksProvider(playlist.id)).length;
    return DsPressable(
      semanticLabel: playlist.name,
      onPressed: onOpen,
      builder: (context, states, _) {
        final hovered = states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed);
        return Container(
        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
        decoration: DsBoxDecoration(
          color: hovered ? Color.alphaBlend(colors.hover, colors.surface) : colors.surface,
          borderRadius: BorderRadius.circular(theme.radii.card),
          shadows: [DsShadow.innerRing(hovered ? colors.accentText.withValues(alpha: 0.45) : colors.border)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 1,
          children: [
            Row(
              spacing: DsSpace.s8,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: colors.accentTint,
                    borderRadius: BorderRadius.circular(theme.radii.control(8)),
                  ),
                  child: Center(child: DsIcon(DsIcons.wand, size: 15, color: colors.accentText)),
                ),
                Expanded(
                  child: Text(
                    playlist.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.label.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                  ),
                ),
                DsMenuAnchor(
                  semanticLabel: t.music.moreActions,
                  items: [
                    DsMenuItem(
                      leading: const DsIcon(DsIcons.pencil, size: 15),
                      label: Text(t.music.smartEdit),
                      onPressed: onEdit,
                    ),
                    DsMenuItem(
                      leading: const DsIcon(DsIcons.trash2, size: 15),
                      label: Text(t.music.smartDelete),
                      onPressed: onDelete,
                    ),
                  ],
                  builder: (context, controller, _) => DsButton.icon(
                    variant: DsButtonVariant.ghost,
                    size: DsSize.xs,
                    semanticLabel: t.music.moreActions,
                    onPressed: controller.toggle,
                    icon: const DsIcon(DsIcons.ellipsisVertical, size: 14),
                  ),
                ),
              ],
            ),
            Text(
              '${t.music.smartSummary(match: playlist.match == MusicSmartMatch.all ? t.music.smartMatchAll : t.music.smartMatchAny, count: playlist.rules.length)} · ${t.music.songsCount(count: count)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(color: colors.textMuted),
            ),
          ],
        ),
        );
      },
    );
  }
}
