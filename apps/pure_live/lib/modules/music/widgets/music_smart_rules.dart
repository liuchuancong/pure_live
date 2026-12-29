import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/app/navigation/shell_navigation.dart' show pushFromOverlay;
import 'package:pure_live/app/routing/navigation/route_names.dart' show RouteNames;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/library/smart/music_smart_playlists.dart';
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/modules/music/widgets/music_browse_widgets.dart' show musicBrowseSourceLabel;
import 'package:pure_live/shared/widgets/app_panel.dart';

/// The smart playlist's surfaces: the panel that writes a rule set, the card
/// that rides the mine tab's rail, and the way into a list's page.
///
/// A smart list owns no songs of its own — it is a question the library
/// answers afresh — so the card shows the rules it asks, not a cover, and the
/// page it opens is the live answer, not a copy.

/// Opens the smart list's page — the library's live answer to its rules.
void openMusicSmartList(BuildContext context, {required String id}) {
  pushFromOverlay(context, RouteNames.musicCollectionFor(kind: 'smart', key: id));
}

/// Asks for a smart playlist's name and rules — [existing] present edits that
/// list, absent creates a new one — in the kit's panel: a side sheet on a
/// wide window and a bottom sheet on a narrow one, since a rule set is a list
/// to work through, not a quick answer for a dialog. The returned playlist is
/// the one written; null means the viewer backed out or the write failed.
Future<MusicSmartPlaylist?> showSmartPlaylistPanel(BuildContext context, {MusicSmartPlaylist? existing}) {
  return showAppPanel<MusicSmartPlaylist>(context: context, builder: (context) => _SmartPlaylistPanel(existing: existing));
}

final class _SmartPlaylistPanel extends ConsumerStatefulWidget {
  const _SmartPlaylistPanel({required this.existing});

  final MusicSmartPlaylist? existing;

  @override
  ConsumerState<_SmartPlaylistPanel> createState() => _SmartPlaylistPanelState();
}

final class _SmartPlaylistPanelState extends ConsumerState<_SmartPlaylistPanel> {
  late final TextEditingController _name = TextEditingController(text: widget.existing?.name ?? '');
  late MusicSmartMatch _match = widget.existing?.match ?? MusicSmartMatch.all;
  late final List<MusicSmartRule> _rules = [if (widget.existing case final smart?) ...smart.rules];

  @override
  void initState() {
    super.initState();
    if (_rules.isEmpty) _rules.add(const MusicSmartRule(kind: MusicSmartRuleKind.text));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Writes the list — a new one, or the edited one under its own id — and
  /// hands it back to the caller; a nameless list, a rule set with nothing
  /// complete in it, or a failed write answers with a toast and stays open.
  Future<void> _save() async {
    final t = context.t;
    final name = _name.text.trim();
    if (name.isEmpty) {
      showDsToast(context: context, title: t.music.smartNameRequired, status: DsStatus.warning);
      return;
    }
    final kept = _rules.where(_ruleComplete).toList();
    if (kept.isEmpty) {
      showDsToast(context: context, title: t.music.smartRulesRequired, status: DsStatus.warning);
      return;
    }
    final controller = ref.read(musicSmartPlaylistsProvider.notifier);
    final existing = widget.existing;
    final written = existing == null
        ? await controller.create(name, kept, match: _match)
        : await controller.update(existing.id, name: name, rules: kept, match: _match).then(
            (ok) => ok ? controller.find(existing.id) : null,
          );
    if (!mounted) return;
    if (written == null) {
      final atLimit = ref.read(musicSmartPlaylistsProvider).length >= kMusicSmartPlaylistLimit;
      showDsToast(
        context: context,
        title: atLimit ? t.music.playlistLimitReached : t.music.smartWriteFailed,
        status: atLimit ? DsStatus.warning : DsStatus.danger,
      );
      return;
    }
    Navigator.of(context).pop(written);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return AppPanel(
      title: Text(widget.existing == null ? t.music.smartCreate : t.music.smartEdit),
      footer: Row(
        spacing: DsSpace.s8,
        children: [
          Expanded(
            child: DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(t.common.cancel),
            ),
          ),
          Expanded(
            child: DsButton(
              onPressed: () => unawaited(_save()),
              child: Text(t.common.save),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s8,
        children: [
          DsTextField(
            controller: _name,
            clearable: true,
            autofocus: widget.existing == null,
            placeholder: t.music.smartNameHint,
            onSubmitted: (_) => unawaited(_save()),
          ),
          // The rules join with and or with or — the one switch the list's
          // meaning turns on.
          DsSegmentedControl<MusicSmartMatch>(
            value: _match,
            onChanged: (value) => setState(() => _match = value),
            segments: [
              DsSegment(value: MusicSmartMatch.all, label: Text(t.music.smartMatchAll)),
              DsSegment(value: MusicSmartMatch.any, label: Text(t.music.smartMatchAny)),
            ],
          ),
          // A rule per line; the panel scrolls the set as a whole, so a
          // longer rule set grows the sheet and then travels.
          for (var index = 0; index < _rules.length; index++)
            _RuleLine(
              rule: _rules[index],
              onRule: (rule) => setState(() => _rules[index] = rule),
              onRemove: _rules.length <= 1 ? null : () => setState(() => _rules.removeAt(index)),
            ),
          DsButton(
            variant: DsButtonVariant.ghost,
            size: DsSize.sm,
            leading: const DsIcon(DsIcons.plus, size: 16),
            onPressed: () => setState(() {
              _rules.add(const MusicSmartRule(kind: MusicSmartRuleKind.text));
            }),
            child: Text(t.music.smartAddRule),
          ),
        ],
      ),
    );
  }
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
    final kindSelect = DsSelect<MusicSmartRuleKind>(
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
    );
    final removeButton = DsTooltip(
      excludeFromSemantics: true,
      message: t.music.smartRemoveRule,
      child: DsButton.icon(
        variant: DsButtonVariant.ghost,
        size: DsSize.sm,
        semanticLabel: t.music.smartRemoveRule,
        onPressed: onRemove,
        icon: const DsIcon(DsIcons.trash2, size: 15),
      ),
    );
    final textInput = DsTextField(
      initialValue: rule.text,
      clearable: true,
      placeholder: t.music.smartTextHint,
      onChanged: (text) => onRule(MusicSmartRule(kind: rule.kind, field: rule.field, text: text)),
    );
    final fieldSelect = DsSelect<MusicSmartField>(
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
    );
    final minDurationSelect = DsSelect<int?>(
      value: rule.minSeconds,
      semanticLabel: t.music.smartDurationMin,
      options: [
        DsSelectOption<int?>(value: null, label: t.music.smartDurationAny),
        for (final minutes in const [1, 2, 3, 4, 5])
          DsSelectOption<int?>(value: minutes * 60, label: t.music.smartMinutes(count: minutes)),
      ],
      onChanged: (seconds) => onRule(MusicSmartRule(kind: rule.kind, minSeconds: seconds, maxSeconds: rule.maxSeconds)),
    );
    final maxDurationSelect = DsSelect<int?>(
      value: rule.maxSeconds,
      semanticLabel: t.music.smartDurationMax,
      options: [
        DsSelectOption<int?>(value: null, label: t.music.smartDurationAny),
        for (final minutes in const [2, 3, 4, 5, 6, 8, 10])
          DsSelectOption<int?>(value: minutes * 60, label: t.music.smartMinutes(count: minutes)),
      ],
      onChanged: (seconds) =>
          onRule(MusicSmartRule(kind: rule.kind, minSeconds: rule.minSeconds, maxSeconds: seconds)),
    );
    final sourceSelect = DsSelect<String>(
      value: rule.sourceId,
      semanticLabel: t.music.smartRuleSource,
      options: [
        for (final source in ref.watch(musicSourceListProvider))
          DsSelectOption(value: source.id, label: musicBrowseSourceLabel(ref, t, source.id)),
      ],
      onChanged: (sourceId) => onRule(MusicSmartRule(kind: rule.kind, sourceId: sourceId ?? rule.sourceId)),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 460) {
          // Narrow panel: stack controls at full width so no input is squeezed.
          final bodyControls = switch (rule.kind) {
            MusicSmartRuleKind.text => <Widget>[fieldSelect, textInput],
            MusicSmartRuleKind.liked => <Widget>[Text(t.music.smartRuleLiked)],
            MusicSmartRuleKind.duration => <Widget>[minDurationSelect, maxDurationSelect],
            MusicSmartRuleKind.source => <Widget>[sourceSelect],
          };
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s8,
            children: [
              Row(spacing: DsSpace.s8, children: [Expanded(child: kindSelect), removeButton]),
              ...bodyControls,
            ],
          );
        }
        return switch (rule.kind) {
          MusicSmartRuleKind.text => Row(
            spacing: DsSpace.s8,
            children: [
              SizedBox(width: 112, child: kindSelect),
              SizedBox(width: 96, child: fieldSelect),
              Expanded(child: textInput),
              removeButton,
            ],
          ),
          MusicSmartRuleKind.liked => Row(
            spacing: DsSpace.s8,
            children: [
              SizedBox(width: 112, child: kindSelect),
              Expanded(child: Text(t.music.smartRuleLiked)),
              removeButton,
            ],
          ),
          MusicSmartRuleKind.duration => Row(
            spacing: DsSpace.s8,
            children: [
              SizedBox(width: 112, child: kindSelect),
              Expanded(child: minDurationSelect),
              Expanded(child: maxDurationSelect),
              removeButton,
            ],
          ),
          MusicSmartRuleKind.source => Row(
            spacing: DsSpace.s8,
            children: [
              SizedBox(width: 112, child: kindSelect),
              Expanded(child: sourceSelect),
              removeButton,
            ],
          ),
        };
      },
    );
  }
}
