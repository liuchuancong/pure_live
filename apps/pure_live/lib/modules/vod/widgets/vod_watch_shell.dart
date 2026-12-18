import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/shared.dart' show LiveWindow;

/// The two watch pages' shared shell facts — the side rail's geometry the
/// stage and the shelf negotiate, and the recovery point a failed open
/// offers. Both pages carried their own copy of each; one file keeps the
/// two surfaces reading as one station.

/// The watch pages' side rail: the seam's drag limits and the width a
/// fresh rail takes.
const double kVodRailMin = 280;
const double kVodRailMax = 520;
const double kVodRailDefault = 340;

/// The least width the stage keeps beside the rail.
const double kVodRailStageFloor = 420;

/// A failure's recovery point on a page or over a fullscreen picture: the
/// danger alert with its retry beside the message on a surface wide enough,
/// moving below the message on a narrow one instead of crowding the alert's
/// row.
final class VodRetryAlert extends StatelessWidget {
  /// The failure's line and its way back.
  const VodRetryAlert({
    required this.title,
    required this.description,
    required this.onRetry,
    this.announce = false,
    super.key,
  });

  /// The failure's own sentence.
  final String title;

  /// What refused, in the viewer's words.
  final String description;

  /// The way back; null leaves the alert without its verb (an alert the
  /// page's own chrome already answers).
  final VoidCallback? onRetry;

  /// Whether live regions announce the failure as it lands.
  final bool announce;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final retry = onRetry == null
          ? null
          : DsButton(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              onPressed: onRetry,
              child: Text(context.t.vod.retry),
            );
      final alert = DsAlert(
        status: DsStatus.danger,
        announce: announce,
        title: Text(title),
        description: Text(description),
        action: retry == null || constraints.maxWidth < LiveWindow.table ? null : retry,
      );
      if (retry == null || constraints.maxWidth >= LiveWindow.table) return alert;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DsSpace.s8,
        children: [
          alert,
          Align(alignment: AlignmentDirectional.centerEnd, child: retry),
        ],
      );
    },
  );
}
