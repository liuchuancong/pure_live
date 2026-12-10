import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/live/favorites/repository/follow_repository.dart' show followsProvider;
import 'package:pure_live/modules/live/favorites/tags/follow_tags.dart';
import 'package:pure_live/shared/widgets/app_dialog.dart';
import 'package:pure_live/shared/widgets/app_panel.dart';

/// Opens the tags of one followed [room]: the tags it belongs to, a tap to
/// join or leave one, an inline field for a new tag, and a remove action per
/// tag that also strips it from every follow. Everything writes through the
/// follows store at once, so the page behind the panel is already right
/// when it closes.
///
/// The panel follows the kit's own sheet: a title and close in the header,
/// labelled sections for the tags and the new one, and the closing action in
/// the footer.
Future<void> showFollowTagPicker(BuildContext context, LiveRoom room) => showAppPanel<void>(
  context: context,
  builder: (context) => AppPanel(
    title: Text(context.t.favorites.setTags),
    footer: DsButton(onPressed: () => Navigator.of(context).pop(), child: Text(context.t.common.close)),
    child: _FollowTagPicker(room: room),
  ),
);

final class _FollowTagPicker extends ConsumerStatefulWidget {
  const _FollowTagPicker({required this.room});

  final LiveRoom room;

  @override
  ConsumerState<_FollowTagPicker> createState() => _FollowTagPickerState();
}

final class _FollowTagPickerState extends ConsumerState<_FollowTagPicker> {
  final TextEditingController _field = TextEditingController();

  /// One store write at a time: two rapid checkbox taps each computing
  /// "next" from the same snapshot would let the second overwrite the
  /// first's pick.
  bool _busy = false;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  /// The room's tag ids from a rooms snapshot — the room's own copy until
  /// the store answers. The snapshot comes in from the call site: build
  /// watches it, a callback reads it, and the read never rides `watch`
  /// outside the build's dependency cycle.
  Set<String> _selectedOf(List<LiveRoom> rooms) {
    final followed = rooms.where((room) => room.ref.identityKey == widget.room.ref.identityKey).firstOrNull;
    return {...(followed ?? widget.room).local.tagIds};
  }

  /// Runs one store write inside the busy window; a write that throws —
  /// or one that answers false, the word a never-opened store no-ops
  /// into — says so here once, and the checkboxes snap back with the
  /// store. The guard lives here, not at the entries: the remove row's
  /// confirm can resolve while a toggle write is still in flight, and two
  /// writes interleaved would write a removed tag back from a stale
  /// snapshot.
  Future<void> _write(Future<bool> Function() change) async {
    if (_busy) return;
    setState(() => _busy = true);
    var ok = false;
    try {
      ok = await change();
    } on Object {
      ok = false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!ok && mounted) showDsToast(context: context, title: context.t.settings.tagSaveFailed, status: DsStatus.danger);
  }

  /// The write side of a toggle, for a caller already inside the busy
  /// window (adding a tag joins the room to it in the same window). The
  /// verb's bool rides out to the busy window's speak.
  Future<bool> _join(String tagId) async {
    final current = _selectedOf(ref.read(followsProvider).rooms);
    final next = current.contains(tagId) ? (current..remove(tagId)) : (current..add(tagId));
    return await ref.read(followsProvider.notifier).setTags(widget.room.ref.identityKey, next.toList());
  }

  Future<void> _toggle(String tagId) async {
    if (_busy) return;
    await _write(() => _join(tagId));
  }

  Future<void> _add() async {
    final t = context.t;
    final word = _field.text.trim();
    if (word.isEmpty) {
      showDsToast(context: context, title: t.favorites.tagInvalid, status: DsStatus.danger);
      return;
    }
    if (_busy) return;
    await _write(() async {
      var tag = await ref.read(followTagsProvider.notifier).add(word);
      if (!mounted) return true;
      // The name is taken: this picker is the join surface, so the room
      // lands on the existing tag instead — refusing with words only would
      // break the block's own one-step promise (name it, room follows it).
      // The lookup compares the name [add] kept — its clip, not the paste —
      // or a paste past the limit would miss the very tag it clipped into.
      final kept = FollowTagsController.clip(word, kFollowTagNameMaxLength);
      tag ??= [
        for (final candidate in ref.read(followTagsProvider))
          if (candidate.name.toLowerCase() == kept.toLowerCase()) candidate,
      ].firstOrNull;
      if (tag == null) {
        showDsToast(context: context, title: t.favorites.tagExists);
        return true;
      }
      // Already on the room: the word asked for membership, not a toggle —
      // naming it again must not pull the tag off (the checkbox's verb is
      // the toggle, this field's verb is "the room carries it after this").
      if (_selectedOf(ref.read(followsProvider).rooms).contains(tag.id)) {
        _field.clear();
        return true;
      }
      // The typed name survives a failed join: the danger toast tells the
      // viewer the join refused, so emptying the field would make them retype
      // what never landed.
      final joined = await _join(tag.id);
      if (joined && mounted) _field.clear();
      return joined;
    });
  }

  Future<void> _removeTag(FollowTag tag) async {
    final t = context.t;
    // The same count the management pane's confirm carries: deleting a tag
    // is global, and the picker is where rooms are being tagged — the
    // wording says what the removal does to the room in hand.
    final rooms = ref.read(followsProvider).rooms.where((room) => room.local.tagIds.contains(tag.id)).length;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.favorites.deleteTagTitle(name: tag.name),
      description: rooms > 0 ? t.settings.tagDeleteRoomsHint(count: rooms) : t.favorites.deleteTagBody,
      confirmLabel: t.favorites.deleteTag,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _write(() async {
      await ref.read(followTagsProvider.notifier).remove(tag.id);
      return true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final tags = ref.watch(followTagsProvider);
    final selected = _selectedOf(ref.watch(followsProvider).rooms);
    final sectionLabel = theme.typography.fieldLabel.copyWith(color: colors.textMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s20,
      children: [
        // The tags the room may carry: each one its own check, so several
        // can be on at once.
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            Text(t.favorites.tagsTitle, style: sectionLabel),
            if (tags.isEmpty)
              Text(t.favorites.tagsEmpty, style: theme.typography.body.copyWith(color: colors.textMuted))
            else
              for (final tag in tags)
                Row(
                  spacing: DsSpace.s8,
                  children: [
                    Expanded(
                      child: DsCheckbox(
                        value: selected.contains(tag.id),
                        // The busy window answers every verb the same way:
                        // visibly out of reach, not silently swallowed.
                        onChanged: _busy ? null : (_) => unawaited(_toggle(tag.id)),
                        label: Text(tag.name),
                      ),
                    ),
                    DsTooltip(
                      // Hover-reveal: the semantic label alone never
                      // reaches a pointer. The tip reads as the verb's
                      // name, not the confirm dialog's question, and the
                      // button already says it — no second thing to hear.
                      excludeFromSemantics: true,
                      message: t.favorites.deleteTagTip(name: tag.name),
                      child: DsButton.icon(
                        variant: DsButtonVariant.ghost,
                        size: DsSize.sm,
                        semanticLabel: t.favorites.deleteTagTip(name: tag.name),
                        // Disabled inside the busy window like the pane's
                        // menu verbs: a confirm resolving while a toggle
                        // write is still in flight would otherwise drop
                        // the confirmed removal silently.
                        onPressed: _busy ? null : () => unawaited(_removeTag(tag)),
                        icon: const DsIcon(DsIcons.trash2, size: 16),
                      ),
                    ),
                  ],
                ),
          ],
        ),
        // A new tag, beside the list: naming it adds it and joins the room
        // to it in one step.
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            Text(t.favorites.newTag, style: sectionLabel),
            Row(
              spacing: DsSpace.s8,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TvInputField(
                    controller: _field,
                    clearable: true,
                    maxLength: kFollowTagNameMaxLength,
                    placeholder: t.favorites.tagFieldHint,
                    onSubmitted: _busy ? null : (_) => unawaited(_add()),
                  ),
                ),
                DsButton(
                  variant: DsButtonVariant.tinted,
                  leading: const DsIcon(DsIcons.plus, size: 16),
                  onPressed: _busy ? null : () => unawaited(_add()),
                  child: Text(t.favorites.addTag),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
