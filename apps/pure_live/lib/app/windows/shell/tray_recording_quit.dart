import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:live_storage/live_storage.dart' show StoragePrefs;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/widgets/app_dialog.dart';

const _rememberKey = 'tray.recordingQuitConfirmed';

Future<bool> confirmRecordingQuit(BuildContext context, {required int count}) {
  if (StoragePrefs.getBool(_rememberKey) ?? false) return Future<bool>.syncValue(true);
  return showAppDialog<bool>(
    context: context,
    builder: (context) => _RecordingQuitDialog(count: count),
  ).then((confirmed) => confirmed ?? false);
}

final class _RecordingQuitDialog extends StatefulWidget {
  const _RecordingQuitDialog({required this.count});

  final int count;

  @override
  State<_RecordingQuitDialog> createState() => _RecordingQuitDialogState();
}

final class _RecordingQuitDialogState extends State<_RecordingQuitDialog> {
  bool _remember = false;
  bool _answering = false;

  Future<void> _answer({required bool confirmed}) async {
    if (_answering) return;
    _answering = true;
    if (confirmed && _remember) {
      unawaited(StoragePrefs.setBool(_rememberKey, true));
    }
    if (mounted) Navigator.of(context).pop(confirmed);
  }

  @override
  Widget build(BuildContext context) {
    return _RecordingQuitContent(
      recordingCount: widget.count,
      remember: _remember,
      answering: _answering,
      onRemember: (value) => setState(() => _remember = value),
      onAnswer: _answer,
    );
  }
}

final class _RecordingQuitContent extends StatelessWidget {
  const _RecordingQuitContent({
    required this.recordingCount,
    required this.remember,
    required this.answering,
    required this.onRemember,
    required this.onAnswer,
  });

  final int recordingCount;
  final bool remember;
  final bool answering;
  final ValueChanged<bool> onRemember;
  final Future<void> Function({required bool confirmed}) onAnswer;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return AppDialog(
      alert: true,
      title: Text(t.settings.trayQuitRecordingTitle),
      description: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s12,
        children: [
          Text(t.settings.trayQuitRecordingBody(count: recordingCount)),
          DsCheckbox(
            value: remember,
            onChanged: answering ? null : (value) => onRemember(value ?? false),
            label: Text(t.settings.closeDontAskAgain),
          ),
        ],
      ),
      style: const DsDialogStyle(width: 440),
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          autofocus: true,
          onPressed: answering ? null : () => unawaited(onAnswer(confirmed: false)),
          child: Text(t.common.cancel),
        ),
        DsButton(
          variant: DsButtonVariant.danger,
          onPressed: answering ? null : () => unawaited(onAnswer(confirmed: true)),
          child: Text(t.settings.trayQuitRecordingConfirm),
        ),
      ],
    );
  }
}
