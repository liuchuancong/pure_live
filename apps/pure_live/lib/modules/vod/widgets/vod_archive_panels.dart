/// The video page's verdict panels — the coin ask and the folder picker —
/// and the 一键三连's own confirm. Each panel is the app's panel (a side
/// panel where the window is wide, a bottom sheet where it is not) built
/// over the archive's actions provider, so the row behind it follows the
/// station's answer without the panel reaching back.
library;

import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_vod/live_vod.dart' show BilibiliVodInteractions, VodFavFolder, VodTripleResult;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/vod/browse/vod_controller.dart' show vodClientProvider;
import 'package:pure_live/modules/vod/social/vod_archive_actions.dart'
    show vodArchiveActionsProvider, vodFavFoldersForProvider;
import 'package:pure_live/modules/vod/widgets/vod_watch_shell.dart' show VodRetryAlert;
import 'package:pure_live/shared/network/failure_text.dart' show vodActionFailureText, vodFailureText;
import 'package:pure_live/shared/widgets/app_dialog.dart' show showAppConfirm;
import 'package:pure_live/shared/widgets/app_panel.dart' show AppPanel, showAppPanel;

/// Asks whether to run the 一键三连 on [aid], and runs it: the confirm's
/// safe choice comes first (two coins leave the wallet for good), and the
/// answer names which of the three landed.
Future<void> confirmVodTriple(BuildContext context, WidgetRef ref, {required int aid}) async {
  final t = context.t;
  final confirmed = await showAppConfirm(
    context: context,
    title: t.vod.tripleConfirmTitle,
    description: t.vod.tripleConfirmDesc,
    confirmLabel: t.vod.actionTriple,
  );
  if (!confirmed || !context.mounted) return;
  try {
    final result = await ref.read(vodArchiveActionsProvider(aid).notifier).triple();
    if (!context.mounted) return;
    showDsToast(
      context: context,
      title: vodTripleText(t, result),
      status: result.like && result.coin && result.fav ? DsStatus.success : DsStatus.warning,
    );
  } on Object catch (error) {
    if (!context.mounted) return;
    showDsToast(context: context, title: vodActionFailureText(error), status: DsStatus.danger);
  }
}

/// The line the 三连's answer reads as: the three words each followed by
/// whether it landed, when any one of them did not.
String vodTripleText(Translations t, VodTripleResult result) {
  if (result.like && result.coin && result.fav) return t.vod.tripleDone;
  String word(bool landed) => landed ? t.vod.triplePartDone : t.vod.triplePartFailed;
  return [
    '${t.vod.likes} ${word(result.like)}',
    '${t.vod.coins} ${word(result.coin)}',
    '${t.vod.favorites} ${word(result.fav)}',
  ].join(' · ');
}

/// Opens the coin panel for [aid].
Future<void> showVodCoinPanel(BuildContext context, {required int aid}) {
  return showAppPanel<void>(
    context: context,
    routeSettings: const RouteSettings(name: '/vod/coin'),
    builder: (sheetContext) => AppPanel(
      title: Text(sheetContext.t.vod.coinTitle),
      child: _CoinPanel(aid: aid),
    ),
  );
}

/// Opens the folder picker for [aid].
Future<void> showVodFavPicker(BuildContext context, {required int aid}) {
  return showAppPanel<void>(
    context: context,
    routeSettings: const RouteSettings(name: '/vod/fav'),
    builder: (sheetContext) => AppPanel(
      title: Text(sheetContext.t.vod.favPickerTitle),
      child: _FavPicker(aid: aid),
    ),
  );
}

/// The coin ask: one or two coins, the like on the way, the wallet's own
/// figure, and the verb. The wallet is the one read here that may not
/// answer (the pay service is a guest to the station's own API); its
/// silence costs the figure, nothing else.
final class _CoinPanel extends ConsumerStatefulWidget {
  const _CoinPanel({required this.aid});

  final int aid;

  @override
  ConsumerState<_CoinPanel> createState() => _CoinPanelState();
}

final class _CoinPanelState extends ConsumerState<_CoinPanel> {
  int _multiply = 2;
  bool _selectLike = false;
  double? _balance;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_readBalance());
  }

  Future<void> _readBalance() async {
    final balance = await ref.read(vodClientProvider).coinBalance();
    if (mounted) setState(() => _balance = balance);
  }

  Future<void> _give(int coins) async {
    if (_sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(vodArchiveActionsProvider(widget.aid).notifier).giveCoin(coins, selectLike: _selectLike);
      if (!mounted) return;
      Navigator.of(context).pop();
      showDsToast(context: context, title: context.t.vod.coinDone, status: DsStatus.success);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = vodActionFailureText(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final actions = ref.watch(vodArchiveActionsProvider(widget.aid));
    final coined = actions.coined;
    final liked = actions.liked == true;
    // What the archive still takes — the ask cannot offer more.
    final room = (2 - coined).clamp(0, 2);
    final coins = _multiply.clamp(1, room.clamp(1, 2));
    final balance = _balance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        if (room <= 0) ...[
          Text(t.vod.coinLimitReached, style: theme.typography.body.copyWith(color: colors.text)),
          Text(
            t.vod.coinGiven(count: coined),
            style: theme.typography.caption.copyWith(color: colors.textMuted),
          ),
        ] else ...[
          DsSegmentedControl<int>(
            value: coins,
            semanticLabel: t.vod.coinTitle,
            onChanged: (value) => setState(() => _multiply = value),
            segments: [
              DsSegment(value: 1, label: Text(t.vod.coinOne)),
              DsSegment(value: 2, label: Text(t.vod.coinTwo), enabled: room >= 2),
            ],
          ),
          // The like rides along only while it is not there already — the
          // station's call would take it either way, and a switch that
          // changes nothing reads as broken.
          if (!liked)
            DsSwitch(
              value: _selectLike,
              label: Text(t.vod.coinAlsoLike),
              onChanged: (value) => setState(() => _selectLike = value),
            ),
          Text(
            balance == null ? t.vod.coinBalanceUnknown : t.vod.coinBalance(count: balance.toStringAsFixed(1)),
            style: theme.typography.numeric(theme.typography.caption.copyWith(color: colors.textMuted)),
          ),
          if (_error case final error?)
            VodRetryAlert(title: t.vod.coinFailed, description: error, onRetry: () => unawaited(_give(coins))),
          DsButton(
            variant: DsButtonVariant.primary,
            loading: _sending,
            onPressed: () => unawaited(_give(coins)),
            child: Text(t.vod.coinConfirm),
          ),
        ],
      ],
    );
  }
}

/// The folder picker: the viewer's own folders, the default one first and
/// marked, each pre-checked as the station holds the archive already. The
/// confirm sends every change at once — the folders picked and the ones
/// cleared — and the station's own `favoured` answers what is left.
final class _FavPicker extends ConsumerStatefulWidget {
  const _FavPicker({required this.aid});

  final int aid;

  @override
  ConsumerState<_FavPicker> createState() => _FavPickerState();
}

final class _FavPickerState extends ConsumerState<_FavPicker> {
  /// The checked folders; seeded from the station's own answer the first
  /// time the list is read, and the viewer's own from the first toggle on.
  Set<int>? _picked;
  bool _sending = false;
  String? _error;

  List<VodFavFolder> _foldersOf() => ref.read(vodFavFoldersForProvider(widget.aid)).value ?? const <VodFavFolder>[];

  Set<int> _pickedOf(List<VodFavFolder> folders) => _picked ??= {
    for (final folder in folders)
      if (folder.containsArchive) folder.id,
  };

  void _flip(int id, bool? checked) {
    setState(() {
      final picked = _pickedOf(_foldersOf());
      // A row's press answers the opposite of what it holds; the box's own
      // change answers the next value.
      final next = checked ?? !picked.contains(id);
      if (next) {
        picked.add(id);
      } else {
        picked.remove(id);
      }
    });
  }

  Future<void> _save() async {
    if (_sending) return;
    final folders = _foldersOf();
    final picked = _pickedOf(folders);
    final before = {
      for (final folder in folders)
        if (folder.containsArchive) folder.id,
    };
    final add = picked.difference(before);
    final remove = before.difference(picked);
    if (add.isEmpty && remove.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(vodArchiveActionsProvider(widget.aid).notifier).setFavourite(add: add, remove: remove);
      // The folders now answer about the archive as it stands, so the next
      // picker starts from the truth and not from this visit's picks.
      ref.invalidate(vodFavFoldersForProvider(widget.aid));
      if (!mounted) return;
      Navigator.of(context).pop();
      showDsToast(context: context, title: context.t.vod.favPickerDone, status: DsStatus.success);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = vodActionFailureText(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final folders = ref.watch(vodFavFoldersForProvider(widget.aid));
    final list = folders.value ?? const <VodFavFolder>[];
    final picked = list.isEmpty ? const <int>{} : _pickedOf(list);
    // The default folder leads — it is the one every viewer has and the one
    // the quick save lands in; the rest keep the station's order.
    final ordered = [...list.where((folder) => folder.isDefault), ...list.where((folder) => !folder.isDefault)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DsSpace.s12,
      children: [
        switch (folders) {
          AsyncError(:final error) when list.isEmpty => VodRetryAlert(
            title: t.vod.favPickerFailed,
            description: vodFailureText(error),
            onRetry: () => ref.invalidate(vodFavFoldersForProvider(widget.aid)),
          ),
          AsyncData() when list.isEmpty => DsEmptyState(
            icon: const DsIcon(DsIcons.star),
            title: Text(t.vod.favPickerEmpty),
            description: Text(t.vod.favPickerEmptyDesc),
          ),
          _ when list.isEmpty => const Padding(
            padding: EdgeInsetsDirectional.symmetric(vertical: DsSpace.s24),
            child: Center(child: DsSpinner(style: DsSpinnerStyle(size: 24))),
          ),
          _ => DsListSection(
            children: [
              for (final (index, folder) in ordered.indexed) ...[
                if (index > 0) const DsDivider(),
                DsListRow(
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          folder.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.bodyStrong.copyWith(color: colors.text),
                        ),
                      ),
                      if (folder.isDefault) ...[
                        const SizedBox(width: DsSpace.s6),
                        DsBadge(label: Text(t.vod.favPickerDefault), dot: false),
                      ],
                    ],
                  ),
                  description: Text(
                    t.vod.favPickerCount(count: folder.mediaCount),
                    style: theme.typography.caption.copyWith(color: colors.textMuted),
                  ),
                  selected: picked.contains(folder.id),
                  trailing: DsCheckbox(
                    value: picked.contains(folder.id),
                    semanticLabel: folder.title,
                    onChanged: _sending ? null : (value) => _flip(folder.id, value),
                  ),
                  onPressed: _sending ? null : () => _flip(folder.id, null),
                ),
              ],
            ],
          ),
        },
        if (_error case final error?)
          VodRetryAlert(title: t.vod.favPickerFailedToast, description: error, onRetry: () => unawaited(_save())),
        DsButton(
          variant: DsButtonVariant.primary,
          loading: _sending,
          onPressed: list.isEmpty ? null : () => unawaited(_save()),
          child: Text(t.vod.favPickerConfirm),
        ),
      ],
    );
  }
}
