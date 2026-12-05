import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/services.dart' show SystemNavigator;
import 'package:flutter/widgets.dart';

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_dialog.dart' show showTvDialog;
import 'package:pure_live/shared/widgets/app_dialog.dart';

/// The remote's back at the app's root: the shell route cannot pop, so Back
/// asks whether the viewer is done for the day. The safe answer holds the
/// default focus — `showAppConfirm`'s rule, kept by the tray quit confirm —
/// so a stray second press on the remote cannot end the app; leaving takes
/// one deliberate step more than staying does.
Future<void> showTvExitConfirm(BuildContext context) => showTvDialog<void>(
  context: context,
  dismissible: false,
  builder: (context) => AppDialog(
    title: Text(context.t.common.exitAppTitle),
    description: Text(context.t.common.exitAppMessage),
    actions: [
      DsButton(
        variant: DsButtonVariant.secondary,
        autofocus: true,
        onPressed: () => Navigator.of(context).pop(),
        child: Text(context.t.common.cancel),
      ),
      DsButton(
        onPressed: () {
          Navigator.of(context).pop();
          unawaited(SystemNavigator.pop());
        },
        child: Text(context.t.common.exitApp),
      ),
    ],
  ),
);
