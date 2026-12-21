import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_iptv/live_iptv.dart';
import 'package:live_platform/live_platform.dart' show FormFactor;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/surface/settings_widgets.dart' show SettingsChoiceRow, SettingsConfigRow;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/page_head_actions.dart' show PageHeadActionsScope;
import 'package:pure_live/layouts/page_layout_scope.dart' show PageLayoutScope;
import 'package:pure_live/layouts/tv/tv_input_field.dart' show TvInputField;
import 'package:pure_live/modules/iptv/auto_update/iptv_auto_update.dart';
import 'package:pure_live/modules/iptv/epg/iptv_epg_controller.dart';
import 'package:pure_live/modules/iptv/library/iptv_controller.dart' show iptvLibraryProvider, iptvPlaylistIsRemote;
import 'package:pure_live/modules/iptv/source_updates/iptv_source_updates.dart';
import 'package:pure_live/modules/iptv/sources/iptv_sources_controller.dart';
import 'package:pure_live/modules/iptv/views/iptv_import_dialog.dart';
import 'package:pure_live/modules/iptv/views/iptv_panels.dart' show IptvIconAction, syncAllIptvSources;
import 'package:pure_live/shared/shared.dart' show LiveWindow, ModulePageHead, NavigationItem, SkeletonRows;
import 'package:pure_live/shared/widgets/app_dialog.dart';
import 'package:pure_live/shared/widgets/app_panel.dart' show AppPanel, showAppPanel;
import 'package:pure_live/shared/widgets/choice_dialog.dart' show showChoiceDialog;

enum _SourceFilter { all, playlists, guides, failed }

typedef _ManagedSource = ({
  String key,
  String name,
  String address,
  bool remote,
  bool autoUpdate,
  DateTime? updatedAt,
  int count,
  IptvPlaylist? playlist,
  EpgSource? guide,
});

/// The IPTV sources' one management surface: import, find, update and remove
/// playlists and guides, with each remote source's update policy beside it.
final class IptvSourcesPage extends ConsumerStatefulWidget {
  const IptvSourcesPage({super.key});

  @override
  ConsumerState<IptvSourcesPage> createState() => _IptvSourcesPageState();
}

final class _IptvSourcesPageState extends ConsumerState<IptvSourcesPage> {
  _SourceFilter _filter = _SourceFilter.all;
  String _query = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final libraryAsync = ref.watch(iptvLibraryProvider);
    final sources = ref.watch(iptvSourcesProvider);
    final epg = ref.watch(iptvEpgProvider);
    final failures = ref.watch(iptvSourceUpdatesProvider);
    final autoSync = ref.watch(iptvAutoSyncProvider);
    final interval = ref.watch(iptvUpdateIntervalProvider);
    final loading = libraryAsync.isLoading && libraryAsync.value == null;
    final failed = libraryAsync.hasError && libraryAsync.value == null;
    final all = <_ManagedSource>[
      for (final playlist in sources.playlists)
        (
          key: 'p:${playlist.id}',
          name: playlist.name,
          address: playlist.url ?? '',
          remote: iptvPlaylistIsRemote(playlist),
          autoUpdate: playlist.autoUpdate,
          updatedAt: playlist.importedAt,
          count: playlist.channelCount,
          playlist: playlist,
          guide: null,
        ),
      for (final guide in epg.sources)
        (
          key: 'g:${guide.id}',
          name: guide.name,
          address: guide.source,
          remote: guide.isRemote,
          autoUpdate: guide.autoUpdate,
          updatedAt: guide.lastRefresh,
          count: epg.channelCounts[guide.id] ?? 0,
          playlist: null,
          guide: guide,
        ),
    ]..sort((a, b) => a.key.compareTo(b.key));
    final query = _query.trim().toLowerCase();
    final shown = [
      for (final source in all)
        if ((_filter == _SourceFilter.all ||
                (_filter == _SourceFilter.playlists && source.playlist != null) ||
                (_filter == _SourceFilter.guides && source.guide != null) ||
                (_filter == _SourceFilter.failed && failures.containsKey(source.key))) &&
            (query.isEmpty ||
                source.name.toLowerCase().contains(query) ||
                source.address.toLowerCase().contains(query)))
          source,
    ];
    final remote = [
      for (final source in all)
        if (source.remote) source,
    ];
    final autoOn = remote.where((source) => source.autoUpdate).length;
    final busy = sources.busy.union(epg.busy);
    final blocked = !sources.ready || !epg.ready || sources.importing || epg.importing || sources.syncAll != null;
    final actions = _actions(t, blocked, busy.isNotEmpty);
    final narrow = PageLayoutScope.isNarrow(context);
    final inset = PageLayoutScope.insetOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (narrow)
          PageHeadActionsScope(owner: NavigationItem.iptvSources, actions: actions, child: const SizedBox.shrink()),
        Padding(
          padding: EdgeInsets.fromLTRB(inset, DsSpace.s12, inset, DsSpace.s4),
          child: ModulePageHead(
            title: t.iptv.sourcesTitle,
            description: t.iptv.sourcesSummary(playlists: sources.playlists.length, guides: epg.sources.length),
            actions: narrow ? const <Widget>[] : actions,
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            // The glass tab shell names the strip its floating nav bar covers
            // in MediaQuery; the scroll keeps it clear so the last card is
            // reachable.
            padding: EdgeInsets.fromLTRB(inset, DsSpace.s8, inset, DsSpace.s24 + MediaQuery.paddingOf(context).bottom),
            // The settings surface's own cap: a page of switches and rows
            // keeps to the content width on a wide window, centred under its
            // head the way the settings page centres its column — stretched
            // edge to edge the switches stood a screen away from their rows.
            child: Align(
              alignment: AlignmentDirectional.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: LiveWindow.content),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: DsSpace.s16,
                  children: [
                    if (!narrow) _searchAndFilter(t),
                    DsListSection(
                      header: Text(t.iptv.sourceUpdatePolicy),
                      children: [
                        SettingsConfigRow(
                          leading: const DsIcon(DsIcons.refreshCw),
                          title: t.iptv.autoSyncTitle,
                          description: t.iptv.autoSyncDesc,
                          control: DsSwitch(
                            value: autoSync,
                            onChanged: (value) => unawaited(ref.read(iptvAutoSyncProvider.notifier).set(value: value)),
                          ),
                        ),
                        if (autoSync)
                          SettingsChoiceRow<IptvUpdateInterval>(
                            leading: const DsIcon(DsIcons.timer),
                            title: t.iptv.updateInterval,
                            description: t.iptv.autoUpdateHint,
                            value: interval,
                            options: [
                              for (final value in IptvUpdateInterval.values)
                                DsSelectOption(value: value, label: value.label(t)),
                            ],
                            onChanged: (value) =>
                                unawaited(ref.read(iptvUpdateIntervalProvider.notifier).select(value)),
                          ),
                        SettingsConfigRow(
                          leading: const DsIcon(DsIcons.calendarClock),
                          title: t.iptv.autoUpdate,
                          description: remote.isEmpty
                              ? t.iptv.autoUpdateNoRemote
                              : t.iptv.sourcesAutoSummary(enabled: autoOn, total: remote.length),
                          control: DsSwitch(
                            value: remote.isNotEmpty && autoOn == remote.length,
                            onChanged: remote.isEmpty || busy.isNotEmpty
                                ? null
                                : (value) => unawaited(_setAllAutoUpdate(value)),
                          ),
                        ),
                      ],
                    ),
                    if (sources.syncAll case final round?)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: DsSpace.s4),
                        child: Row(
                          spacing: DsSpace.s8,
                          children: [
                            const DsSpinner(style: DsSpinnerStyle(size: 14)),
                            Flexible(
                              child: Text(t.iptv.sourcesSyncProgress(done: round.done, total: round.total)),
                            ),
                          ],
                        ),
                      ),
                    if (loading)
                      const SkeletonRows(rows: 6)
                    else if (failed)
                      Center(
                        child: DsEmptyState(
                          icon: const DsIcon(DsIcons.cloudOff),
                          title: Text(t.iptv.openFailed),
                          description: Text(t.iptv.openFailedDescription),
                          actions: [
                            DsButton(onPressed: () => ref.invalidate(iptvLibraryProvider), child: Text(t.common.retry)),
                          ],
                        ),
                      )
                    else if (all.isEmpty)
                      Center(
                        child: DsEmptyState(
                          icon: const DsIcon(DsIcons.server),
                          title: Text(t.iptv.sourcesEmptyTitle),
                          description: Text(t.iptv.sourcesEmptyDescription),
                          actions: [
                            DsButton(
                              onPressed: () => unawaited(runIptvPlaylistImport(context)),
                              child: Text(t.iptv.importPlaylist),
                            ),
                          ],
                        ),
                      )
                    else if (shown.isEmpty)
                      Center(
                        child: DsEmptyState(
                          icon: const DsIcon(DsIcons.search),
                          title: Text(t.iptv.sourcesNoMatch),
                          actions: [
                            DsButton(
                              variant: DsButtonVariant.secondary,
                              onPressed: () => setState(() {
                                _query = '';
                                _filter = _SourceFilter.all;
                                _searchController.clear();
                              }),
                              child: Text(t.iptv.sourceFilterAll),
                            ),
                          ],
                        ),
                      )
                    else
                      DsListSection(
                        header: Text(t.iptv.sourcesSection),
                        children: [
                          for (final source in shown)
                            _SourceRow(
                              source: source,
                              failure: failures[source.key],
                              busy: busy.contains(source.key),
                              blocked: blocked,
                              // A playlist row has no guide of its own, and
                              // `epg.activeId` is null while no guide is in use:
                              // the plain comparison would mark every playlist
                              // row "in use" on a lists-only library.
                              activeGuide: source.guide != null && epg.activeId == source.guide!.id,
                              onSync: () => unawaited(_sync(source)),
                              onAutoUpdate: (value) => unawaited(_setAutoUpdate(source, value)),
                              onDelete: () => unawaited(_delete(source)),
                              onSelectGuide: source.guide == null
                                  ? null
                                  : () => unawaited(ref.read(iptvEpgProvider.notifier).selectGuide(source.guide)),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _actions(Translations t, bool blocked, bool busy) {
    final compact = PageLayoutScope.isNarrow(context);
    return [
      if (compact)
        DsButton.icon(
          variant: DsButtonVariant.secondary,
          size: DsSize.sm,
          semanticLabel: t.iptv.sourcesSearch,
          icon: const DsIcon(DsIcons.search, size: 16),
          onPressed: () => unawaited(
            showAppPanel<void>(
              context: context,
              builder: (_) => AppPanel(title: Text(t.iptv.sourcesSearch), child: _searchField(t)),
            ),
          ),
        ),
      if (compact) _filterMenu(t, compact: compact),
      if (compact)
        DsButton(
          variant: DsButtonVariant.secondary,
          size: DsSize.sm,
          semanticLabel: t.iptv.emptyStartImportAction,
          leading: const DsIcon(DsIcons.plus, size: 14),
          onPressed: () => unawaited(
            showAppPanel<void>(
              context: context,
              builder: (panelContext) => AppPanel(
                title: Text(t.iptv.emptyStartImportAction),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: DsSpace.s8,
                  children: [
                    DsButton(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      leading: const DsIcon(DsIcons.plus, size: 16),
                      onPressed: () {
                        Navigator.of(panelContext).pop();
                        unawaited(runIptvPlaylistImport(context));
                      },
                      child: Text(t.iptv.importPlaylist),
                    ),
                    DsButton(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      leading: const DsIcon(DsIcons.calendarClock, size: 16),
                      onPressed: () {
                        Navigator.of(panelContext).pop();
                        unawaited(runIptvGuideImport(context));
                      },
                      child: Text(t.iptv.importGuide),
                    ),
                  ],
                ),
              ),
            ),
          ),
          child: Text(t.iptv.emptyStartImportAction),
        )
      else
        DsMenuAnchor(
          semanticLabel: t.iptv.emptyStartImportAction,
          items: [
            DsMenuItem(
              leading: const DsIcon(DsIcons.plus, size: 16),
              label: Text(t.iptv.importPlaylist),
              onPressed: () => unawaited(runIptvPlaylistImport(context)),
            ),
            DsMenuItem(
              leading: const DsIcon(DsIcons.calendarClock, size: 16),
              label: Text(t.iptv.importGuide),
              onPressed: () => unawaited(runIptvGuideImport(context)),
            ),
          ],
          builder: (context, controller, _) => DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            semanticLabel: t.iptv.emptyStartImportAction,
            leading: const DsIcon(DsIcons.plus, size: 14),
            onPressed: controller.toggle,
            child: Text(t.iptv.emptyStartImportAction),
          ),
        ),
      DsButton(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: t.iptv.syncAll,
        leading: const DsIcon(DsIcons.refreshCw, size: 14),
        loading: ref.watch(iptvSourcesProvider).syncAll != null,
        onPressed: blocked || busy ? null : () => unawaited(syncAllIptvSources(context, ref)),
        child: Text(t.iptv.syncAll),
      ),
    ];
  }

  Widget _searchAndFilter(Translations t) => Row(
    spacing: DsSpace.s8,
    children: [
      Expanded(child: _searchField(t)),
      _filterMenu(t),
    ],
  );

  Widget _searchField(Translations t) {
    // A TV build reads the field as text until OK: a live field eats the
    // remote's arrows for caret moves and the viewer could not leave it
    // (search_page's same split).
    if (ref.watch(platformRuntimeProvider).environment.runtime.formFactor == FormFactor.tv) {
      return TvInputField(
        controller: _searchController,
        clearable: true,
        placeholder: t.iptv.sourcesSearch,
        semanticLabel: t.iptv.sourcesSearch,
        onChanged: (value) => setState(() => _query = value),
      );
    }
    // The kit's own search field: the magnifier and the clear are its shape
    // — the hand-rolled text field read as a filter box, not a search.
    return DsSearchField(
      controller: _searchController,
      placeholder: t.iptv.sourcesSearch,
      semanticLabel: t.iptv.sourcesSearch,
      onChanged: (value) => setState(() => _query = value),
    );
  }

  String _filterLabel(Translations t) => switch (_filter) {
    _SourceFilter.all => t.iptv.sourceFilterAll,
    _SourceFilter.playlists => t.iptv.importKindPlaylist,
    _SourceFilter.guides => t.iptv.importKindGuide,
    _SourceFilter.failed => t.iptv.sourceFilterFailed,
  };

  Widget _filterMenu(Translations t, {bool compact = false}) {
    if (compact) {
      return DsButton(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: t.iptv.sourceFilter,
        leading: const DsIcon(DsIcons.list, size: 14),
        onPressed: () async {
          final picked = await showChoiceDialog<_SourceFilter>(
            context: context,
            title: t.iptv.sourceFilter,
            value: _filter,
            options: [
              for (final filter in _SourceFilter.values)
                DsSelectOption(
                  value: filter,
                  label: switch (filter) {
                    _SourceFilter.all => t.iptv.sourceFilterAll,
                    _SourceFilter.playlists => t.iptv.importKindPlaylist,
                    _SourceFilter.guides => t.iptv.importKindGuide,
                    _SourceFilter.failed => t.iptv.sourceFilterFailed,
                  },
                ),
            ],
          );
          if (picked != null && mounted) setState(() => _filter = picked);
        },
        child: Text(_filterLabel(t)),
      );
    }
    return DsMenuAnchor(
      semanticLabel: t.iptv.sourceFilter,
      items: [
        for (final filter in _SourceFilter.values)
          DsMenuItem(
            checked: _filter == filter,
            label: Text(switch (filter) {
              _SourceFilter.all => t.iptv.sourceFilterAll,
              _SourceFilter.playlists => t.iptv.importKindPlaylist,
              _SourceFilter.guides => t.iptv.importKindGuide,
              _SourceFilter.failed => t.iptv.sourceFilterFailed,
            }),
            onPressed: () => setState(() => _filter = filter),
          ),
      ],
      builder: (context, controller, _) => DsButton(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: t.iptv.sourceFilter,
        trailing: const DsIcon(DsIcons.chevronDown, size: 14),
        onPressed: controller.toggle,
        child: Text(_filterLabel(t)),
      ),
    );
  }

  Future<void> _setAllAutoUpdate(bool value) async {
    await ref.read(iptvSourcesProvider.notifier).setAllAutoUpdate(value: value);
    // The per-source writes run a store round each; a viewer who left the
    // page in that window must not turn the second half into a dead ref read.
    if (!mounted) return;
    await ref.read(iptvEpgProvider.notifier).setAllAutoUpdate(value: value);
  }

  Future<void> _setAutoUpdate(_ManagedSource source, bool value) async {
    final playlist = source.playlist;
    if (playlist != null) {
      await ref.read(iptvSourcesProvider.notifier).setAutoUpdate(playlist, value: value);
    } else if (source.guide case final guide?) {
      await ref.read(iptvEpgProvider.notifier).setAutoUpdate(guide, value: value);
    }
  }

  Future<void> _sync(_ManagedSource source) async {
    final playlist = source.playlist;
    final guide = source.guide;
    final IptvImportResult? result;
    if (playlist != null) {
      result = await ref.read(iptvSourcesProvider.notifier).syncPlaylist(playlist);
    } else if (guide != null) {
      result = await ref.read(iptvEpgProvider.notifier).syncSource(guide);
    } else {
      result = null;
    }
    if (!mounted || result == null) return;
    final t = context.t;
    showDsToast(
      context: context,
      title: result.isImported ? t.iptv.synced(name: source.name) : _failureText(t, result),
      status: result.isImported ? DsStatus.success : DsStatus.danger,
    );
  }

  Future<void> _delete(_ManagedSource source) async {
    final t = context.t;
    final playlist = source.playlist;
    final guide = source.guide;
    String description;
    if (playlist != null) {
      // The confirmation states what the deletion really takes: the channels
      // only this playlist lists (shared ones survive), and — like the
      // history limit's drop hint — the favourited ones among them.
      final impact = ref.read(iptvSourcesProvider.notifier).deletionImpact(playlist);
      description = t.iptv.sourcesDeletePlaylistDesc(name: source.name, channels: impact.channels);
      if (impact.favourites > 0) {
        description += ' ${t.iptv.sourcesDeleteFavourites(count: impact.favourites)}';
      }
    } else {
      description = t.iptv.sourcesDeleteGuideDesc(name: source.name);
    }
    final confirmed = await showAppConfirm(
      context: context,
      title: t.iptv.delete,
      description: description,
      confirmLabel: t.common.delete,
      cancelLabel: t.common.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final deleted = switch ((playlist, guide)) {
      (final playlist?, _) => await ref.read(iptvSourcesProvider.notifier).deletePlaylist(playlist),
      (_, final guide?) => await ref.read(iptvEpgProvider.notifier).deleteSource(guide),
      _ => false,
    };
    if (mounted && deleted) {
      showDsToast(
        context: context,
        title: t.iptv.deleted(name: source.name),
      );
    } else if (mounted) {
      // A silent false read as success-by-nothing-happened; say it failed.
      showDsToast(context: context, title: t.iptv.deleteFailed, status: DsStatus.danger);
    }
  }
}

/// One source inside the section's card: the name and its badges, the
/// address and the figures under them, the auto-update switch and the row's
/// verbs at the end — centred on the row, the way the settings rows above
/// keep their controls on the line.
final class _SourceRow extends StatelessWidget {
  const _SourceRow({
    required this.source,
    required this.failure,
    required this.busy,
    required this.blocked,
    required this.activeGuide,
    required this.onSync,
    required this.onAutoUpdate,
    required this.onDelete,
    required this.onSelectGuide,
  });

  final _ManagedSource source;
  final IptvSourceFailure? failure;
  final bool busy;
  final bool blocked;
  final bool activeGuide;
  final VoidCallback onSync;
  final ValueChanged<bool> onAutoUpdate;
  final VoidCallback onDelete;
  final VoidCallback? onSelectGuide;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final wide = !PageLayoutScope.isNarrow(context);
    final failure = this.failure;
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s4,
      children: [
        Row(
          spacing: DsSpace.s8,
          children: [
            Flexible(
              child: Text(
                source.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.body.copyWith(fontWeight: FontWeight.w600, color: colors.text),
              ),
            ),
            DsBadge(label: Text(source.playlist != null ? t.iptv.importKindPlaylist : t.iptv.importKindGuide)),
            if (activeGuide) DsBadge(label: Text(t.iptv.inUse), status: DsStatus.success),
          ],
        ),
        if (source.address.isNotEmpty)
          Text(
            _displayAddress(source.address),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.small.copyWith(color: colors.textMuted),
          ),
        Wrap(
          spacing: DsSpace.s12,
          runSpacing: DsSpace.s4,
          children: [
            Text(
              t.iptv.channelCount(count: source.count),
              style: theme.typography.caption.copyWith(color: colors.textSubtle),
            ),
            Text(
              source.remote ? t.iptv.sourceRemote : t.iptv.sourceLocal,
              style: theme.typography.caption.copyWith(color: colors.textSubtle),
            ),
            Text(
              source.updatedAt == null
                  ? t.iptv.sourceNeverUpdated
                  : source.playlist != null
                  ? t.iptv.importedAt(time: _timestamp(source.updatedAt!))
                  : t.iptv.lastRefresh(time: _timestamp(source.updatedAt!)),
              style: theme.typography.caption.copyWith(color: colors.textSubtle),
            ),
          ],
        ),
        if (failure != null)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DsSpace.s6,
            children: [
              DsIcon(DsIcons.circleAlert, size: 16, color: colors.danger.signal),
              Expanded(
                child: Text(
                  _failureLabel(t, failure),
                  style: theme.typography.small.copyWith(color: colors.danger.text),
                ),
              ),
            ],
          ),
      ],
    );
    final controls = Wrap(
      spacing: DsSpace.s4,
      runSpacing: DsSpace.s4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (source.remote) ...[
          Text(t.iptv.autoUpdate, style: theme.typography.small.copyWith(color: colors.textMuted)),
          DsSwitch(
            value: source.autoUpdate,
            semanticLabel: '${t.iptv.autoUpdate} · ${source.name}',
            onChanged: busy ? null : onAutoUpdate,
          ),
        ],
        if (source.remote)
          IptvIconAction(
            icon: DsIcons.refreshCw,
            label: failure == null ? t.iptv.sync : t.common.retry,
            busy: busy,
            onPressed: blocked ? null : onSync,
          ),
        DsMenuAnchor(
          semanticLabel: source.name,
          items: [
            if (source.guide != null)
              DsMenuItem(
                leading: const DsIcon(DsIcons.check, size: 16),
                checked: activeGuide,
                label: Text(t.iptv.sourceUseGuide),
                onPressed: onSelectGuide,
              ),
            DsMenuItem(
              // The menu's own destructive pass paints the glyph and the
              // word the same red; an inline label colour left the trash
              // icon in the default ink.
              destructive: true,
              leading: DsIcon(DsIcons.trash2, size: 16, color: colors.danger.text),
              label: Text(t.iptv.delete),
              onPressed: busy ? null : onDelete,
            ),
          ],
          builder: (context, controller, _) =>
              IptvIconAction(icon: DsIcons.chevronDown, label: t.iptv.colActions, onPressed: controller.toggle),
        ),
      ],
    );
    final content = wide
        ? Row(
            spacing: DsSpace.s12,
            children: [
              Expanded(child: details),
              controls,
            ],
          )
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: DsSpace.s8, children: [details, controls]);
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s12),
      child: content,
    );
  }
}

String _timestamp(DateTime value) {
  final local = value.toLocal();
  String two(int number) => number.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
}

String _displayAddress(String address) {
  final uri = Uri.tryParse(address);
  if (uri == null || !uri.hasAuthority || uri.userInfo.isEmpty) return address;
  return uri.replace(userInfo: 'account').toString().replaceFirst('account@', '•••@');
}

String _failureText(Translations t, IptvImportResult result) => _failureMessage(t, result.failure, result.statusCode);

String _failureLabel(Translations t, IptvSourceFailure failure) =>
    _failureMessage(t, failure.failure, failure.statusCode);

String _failureMessage(Translations t, IptvImportFailure? failure, int? statusCode) => switch (failure) {
  IptvImportFailure.httpStatus => t.iptv.failureHttpStatus(code: statusCode ?? 0),
  IptvImportFailure.timeout => t.iptv.failureTimeout,
  IptvImportFailure.unreachable => t.iptv.failureUnreachable,
  IptvImportFailure.tls => t.iptv.failureTls,
  IptvImportFailure.webPage => t.iptv.failureWebPage,
  IptvImportFailure.guideFile => t.iptv.failureGuideFile,
  IptvImportFailure.noChannels => t.iptv.failureNoChannels,
  IptvImportFailure.truncated => t.iptv.failureTruncated,
  IptvImportFailure.unreadable => t.iptv.failureUnreadable,
  IptvImportFailure.nameTaken => t.iptv.failureNameTaken,
  IptvImportFailure.storage => t.iptv.failureStorage,
  null => t.iptv.sourceUpdateFailed,
};
