import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter, TextInputType;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/surface/settings_widgets.dart' show SettingsConfigRow;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// The automatic-shutdown section of the General pane: the switch and the
/// duration. The countdown runs from the moment it is enabled (and restarts
/// when the duration changes), matching the reference's auto-shutdown timer.
final class AutoShutdownSection extends ConsumerWidget {
  /// Creates the section.
  const AutoShutdownSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final state = ref.watch(autoShutdownProvider);
    final remaining = state.remaining;
    return DsListSection(
      header: Text(t.settings.autoShutdownGroup),
      children: [
        SettingsConfigRow(
          leading: const DsIcon(DsIcons.timer),
          title: t.settings.autoShutdown,
          description: t.settings.autoShutdownDesc,
          control: DsSwitch(
            value: state.enabled,
            onChanged: (value) => unawaited(ref.read(autoShutdownProvider.notifier).setEnabled(enabled: value)),
          ),
        ),
        DsListRow(
          leading: const DsIcon(DsIcons.clock),
          title: Text(t.settings.autoShutdownDuration),
          detail: Text(
            state.enabled && remaining != null
                ? t.settings.autoShutdownRemaining(time: _format(remaining))
                : t.settings.autoShutdownMinutes(count: state.minutes),
          ),
          showChevron: true,
          onPressed: () => unawaited(showAutoShutdownDurationDialog(context, ref)),
        ),
      ],
    );
  }

  static String _format(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }
}

/// Opens the duration dialog; choosing a value saves it and restarts a
/// running countdown.
Future<void> showAutoShutdownDurationDialog(BuildContext context, WidgetRef ref) => showAppDialog<void>(
  context: context,
  builder: (context) => _AutoShutdownDurationDialog(initial: ref.read(autoShutdownProvider).minutes),
);

final class _AutoShutdownDurationDialog extends ConsumerStatefulWidget {
  const _AutoShutdownDurationDialog({required this.initial});

  final int initial;

  @override
  ConsumerState<_AutoShutdownDurationDialog> createState() => _AutoShutdownDurationDialogState();
}

final class _AutoShutdownDurationDialogState extends ConsumerState<_AutoShutdownDurationDialog> {
  static const List<int> _presets = [15, 30, 45, 60, 90, 120, 180, 240, 480, 720, 1440];

  late final TextEditingController _minutes = TextEditingController(text: '${widget.initial}');
  String? _error;
  bool _applying = false;

  @override
  void dispose() {
    _minutes.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    final t = context.t;
    final value = int.tryParse(_minutes.text.trim());
    if (value == null || value < AutoShutdownController.minMinutes || value > AutoShutdownController.maxMinutes) {
      setState(() => _error = t.settings.autoShutdownInvalid);
      return;
    }
    if (_applying) return;
    setState(() {
      _error = null;
      _applying = true;
    });
    // The notifier is taken before the await: the dialog can close while
    // the write is in flight, and a disposed State's ref cannot be read
    // (the sleep dialog's capture rule).
    final shutdown = ref.read(autoShutdownProvider.notifier);
    await shutdown.setMinutes(value);
    if (!mounted) return;
    showDsToast(context: context, title: t.settings.autoShutdownSaved);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    return AppDialog(
      title: Text(t.settings.autoShutdownDuration),
      description: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s12,
        children: [
          Wrap(
            spacing: DsSpace.s8,
            runSpacing: DsSpace.s8,
            children: [
              for (final minutes in _presets)
                DsButton(
                  variant: DsButtonVariant.secondary,
                  size: DsSize.sm,
                  // Greyed while the choice lands, the same way the confirm
                  // key and the window-size dialog's presets are.
                  onPressed: _applying
                      ? null
                      : () {
                          _minutes.text = '$minutes';
                          if (_error != null) setState(() => _error = null);
                        },
                  child: Text(t.settings.autoShutdownPreset(minutes: minutes)),
                ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DsSpace.s4,
            children: [
              Text(t.settings.autoShutdownCustom, style: theme.typography.small.copyWith(color: colors.textMuted)),
              // A TV box may never raise a soft keyboard and a live field eats
              // the remote's arrows: the minutes go through the TV field's
              // edit step (the asmr dialog's minutes row takes the same
              // branch).
              if (ref.watch(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv)
                TvInputField(
                  controller: _minutes,
                  semanticLabel: t.settings.autoShutdownCustom,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                )
              else
                DsTextField(
                  controller: _minutes,
                  semanticLabel: t.settings.autoShutdownCustom,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                ),
            ],
          ),
          Text(
            _error ?? t.settings.autoShutdownRange,
            style: theme.typography.small.copyWith(color: _error == null ? colors.textSubtle : colors.danger.text),
          ),
        ],
      ),
      style: const DsDialogStyle(width: 520),
      actions: [
        DsButton(
          variant: DsButtonVariant.secondary,
          // The write may be in flight: popping mid-apply would leave the
          // toast without a context to answer on (the confirm key's gate).
          onPressed: _applying ? null : () => Navigator.of(context).pop(),
          child: Text(t.common.cancel),
        ),
        DsButton(
          loading: _applying,
          onPressed: _applying ? null : () => unawaited(_apply()),
          child: Text(t.common.confirm),
        ),
      ],
    );
  }
}
