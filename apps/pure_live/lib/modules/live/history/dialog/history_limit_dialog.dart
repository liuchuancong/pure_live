import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:flutter/widgets.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart';
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// Asks for the history cap, the number of watch records the history keeps;
/// [save] writes the choice through. Returns the saved cap, or null when
/// the dialog was dismissed. [current] is how many records the history
/// holds now, so a lowered cap can say how many leaves on save — the page's
/// other destructive flows name their count, and this one deletes the most.
Future<int?> showHistoryLimitDialog(
  BuildContext context, {
  required int limit,
  required int current,
  required Future<void> Function(int limit) save,
}) => showAppDialog<int>(
  context: context,
  // The save's await must not be escaped by the scrim or system back: a
  // dialog that vanishes mid-save reads as "nothing saved" while the cap
  // has already taken effect.
  dismissible: false,
  builder: (_) => HistoryLimitDialog(limit: limit, current: current, save: save),
);

/// The history cap dialog: the 不设上限 choice, the preset caps, and a custom
/// number the viewer may type freely — only a positive whole number is asked
/// for, no range. A draft below [current] says how many records the save
/// deletes, the way the page's clear does before it deletes.
final class HistoryLimitDialog extends StatefulWidget {
  /// Creates the dialog for the current [limit], saving through [save].
  const HistoryLimitDialog({required this.limit, required this.current, required this.save, super.key});

  /// The cap now.
  final int limit;

  /// How many records the history holds while the dialog is open.
  final int current;

  /// Stores a chosen cap.
  final Future<void> Function(int limit) save;

  /// The preset caps the chips offer, beside the unlimited choice.
  static const presets = <int>[100, 200, 500, 1000];

  @override
  State<HistoryLimitDialog> createState() => _HistoryLimitDialogState();
}

final class _HistoryLimitDialogState extends State<HistoryLimitDialog> {
  late int _draft = widget.limit;
  final _custom = TextEditingController();

  /// Whether the custom field holds text right now. While it does, the
  /// field is what the viewer is aiming at, valid or not — an invalid
  /// number leaves the draft undecided, and the old chip's count must not
  /// speak for it.
  bool _customLive = false;
  bool _invalid = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // A cap that is neither the unlimited choice nor a preset is the custom
    // field's starting text.
    if (widget.limit != HistoryLimitController.unlimited && !HistoryLimitDialog.presets.contains(widget.limit)) {
      _custom.text = '${widget.limit}';
      _customLive = true;
    }
  }

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  void _select(int value) {
    // A chosen preset is what the user means; a typed number gives way.
    _custom.clear();
    setState(() {
      _draft = value;
      _customLive = false;
      _invalid = false;
    });
  }

  /// Any positive whole number becomes the draft at once; a partial or
  /// nonsensical one waits for the save, which explains it.
  void _customChanged(String text) {
    final word = text.trim();
    final value = int.tryParse(word);
    setState(() {
      if (word.isEmpty) {
        // An emptied field takes the typing back: the draft returns to the
        // cap the dialog opened with and the chips say so again — a confirm
        // on the emptied field must not quietly save the deleted number
        // while nothing on the dialog reads as chosen.
        _customLive = false;
        _draft = widget.limit;
        _invalid = false;
        return;
      }
      _customLive = true;
      if (value != null && value > 0) {
        _draft = value;
        _invalid = false;
      } else if (_invalid) {
        _invalid = false;
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final custom = _custom.text.trim();
    if (custom.isNotEmpty) {
      final value = int.tryParse(custom);
      if (value == null || value <= 0) {
        setState(() => _invalid = true);
        return;
      }
      _draft = value;
    }
    setState(() => _saving = true);
    try {
      await widget.save(_draft);
      if (mounted) Navigator.of(context).pop(_draft);
    } on Object {
      if (!mounted) return;
      showDsToast(context: context, title: context.t.history.changeFailed, status: DsStatus.danger);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    // The save trims at once (the page's own rule), so a draft under the
    // held count deletes on confirm — said here, in the count, before it
    // happens rather than only as the static "past the limit" line. The
    // count stays quiet only while the field holds undecided text (a
    // partial or nonsensical one): a parsed number is the draft — a valid
    // custom value speaks its own deletion, and staying quiet there would
    // hide the biggest delete behind the one field with no selected chip.
    final custom = int.tryParse(_custom.text.trim());
    final decided = !_customLive || (custom != null && custom > 0);
    final drop = decided && _draft != HistoryLimitController.unlimited ? widget.current - _draft : 0;
    return AppDialog(
      title: Text(t.history.limitTitle),
      description: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s12,
        children: [
          Text(t.history.limitDescription, style: theme.typography.body.copyWith(color: colors.textMuted)),
          if (drop > 0)
            Text(
              t.history.limitDropHint(count: drop),
              style: theme.typography.body.copyWith(color: colors.danger.text),
            ),
          Text(t.history.limitPresetsLabel, style: theme.typography.small.copyWith(color: colors.textMuted)),
          DsChoiceChips<int>(
            value: _draft,
            onChanged: _saving ? null : _select,
            options: [
              for (final preset in HistoryLimitDialog.presets) DsChipOption(value: preset, label: Text('$preset')),
              // The exception last: the history keeps everything and trims
              // nothing, which is what a zero cap means to the repository.
              DsChipOption(value: HistoryLimitController.unlimited, label: Text(t.history.limitUnlimited)),
            ],
          ),
          DsField(
            label: Text(t.history.limitCustomLabel),
            errorText: _invalid ? t.history.limitInvalid : null,
            // The TV shape, like the filter panel's field above: a live
            // field under the focus eats the remote's arrow keys for caret
            // moves and traps the dialog. The digit gate and the number
            // pad ride along; `_customChanged`/`_save` still parse and
            // refuse anything that slips past.
            child: TvInputField(
              controller: _custom,
              enabled: !_saving,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              placeholder: t.history.limitCustomHint,
              semanticLabel: t.history.limitCustomLabel,
              onChanged: _customChanged,
              onSubmitted: (_) => unawaited(_save()),
            ),
          ),
        ],
      ),
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          autofocus: true,
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(t.common.cancel),
        ),
        DsButton(loading: _saving, onPressed: _saving ? null : () => unawaited(_save()), child: Text(t.common.confirm)),
      ],
    );
  }
}
