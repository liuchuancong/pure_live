/// The follow verb and the one button that wears it — the uploader page's
/// head, the followed-uploaders shelf and the search's user hits all answer
/// the same control, so two of them can never disagree about a maker.
library;

import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_vod/live_vod.dart' show VodDetail;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/vod/social/vod_social.dart' show vodFollowUpProvider;
import 'package:pure_live/shared/shared.dart' show AudienceFormat;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;

/// Flips the viewer's follow of an archive's uploader — the one verb every
/// follow control on the page and its panel answers.
Future<void> toggleUploaderFollow(BuildContext context, WidgetRef ref, {required VodDetail detail}) {
  final name = (detail.uploader ?? '').trim();
  return toggleUploaderFollowOf(context, ref, mid: detail.uploaderMid ?? 0, name: name.isEmpty ? detail.title : name);
}

/// Flips the viewer's follow of the uploader [mid] by their [name] — the live
/// room's own guard carried over: un-following asks first, and a refusal
/// says so. The shelf of followed uploaders knows the uploader and no
/// archive of theirs, so it runs the verb from here.
Future<void> toggleUploaderFollowOf(
  BuildContext context,
  WidgetRef ref, {
  required int mid,
  required String name,
}) async {
  if (mid <= 0) return;
  if (ref.read(vodFollowUpProvider(mid)).followed == true) {
    final t = context.t;
    final confirmed = await showAppConfirm(
      context: context,
      title: t.vod.followUpConfirmTitle,
      description: t.vod.followUpConfirmDesc(name: name),
      confirmLabel: t.vod.followUpConfirmTitle,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
  }
  try {
    await ref.read(vodFollowUpProvider(mid).notifier).toggle();
  } on Object {
    if (context.mounted) showDsToast(context: context, title: context.t.vod.followFailed, status: DsStatus.danger);
  }
}

/// The follow verb as a button: the accent-filled ask with the heart-plus —
/// the ask wearing the maker's crowd beside its word, the station's own
/// button — and the outlined state with the filled heart once kept. It
/// stands only for a viewer whose credential can write; a verdict the first
/// read left unknown is asked again on the press.
final class VodFollowButton extends ConsumerWidget {
  /// The button for the uploader [mid], named [name] for the un-follow's
  /// question. [fans] rides the ask's word where the station gave it —
  /// 「关注 7.1万」, the official button's own figure — and stands down
  /// once kept.
  const VodFollowButton({required this.mid, required this.name, this.fans, super.key});

  final int mid;
  final String name;

  /// How many followers the maker has; null keeps the word alone.
  final int? fans;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final followState = ref.watch(vodFollowUpProvider(mid));
    final followed = followState.followed == true;
    // The ask wears the maker's crowd beside its word where the station
    // gave one; the kept state keeps its plain word.
    final figure = fans;
    final word = followed || figure == null || figure <= 0
        ? (followed ? t.vod.followedUp : t.vod.followUp)
        : '${t.vod.followUp} ${AudienceFormat.format(figure)}';
    return DsButton(
      variant: followed ? DsButtonVariant.secondary : DsButtonVariant.primary,
      size: DsSize.sm,
      leading: DsIcon(followed ? DsIcons.heart : DsIcons.heartPlus, size: theme.sizes.iconSm),
      semanticLabel: followed ? t.vod.followedUp : t.vod.followUp,
      onPressed: followState.loading
          ? null
          : () => unawaited(
              followState.followed == null
                  ? ref.read(vodFollowUpProvider(mid).notifier).reload()
                  : toggleUploaderFollowOf(context, ref, mid: mid, name: name),
            ),
      child: Text(word),
    );
  }
}
