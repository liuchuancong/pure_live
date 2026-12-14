part of 'multiview_page.dart';

/// Four-in-one source tabs inside the multiview room picker.
enum _PickerSourceTab { follows, popular, search, history }

/// Docked side panel beside the multiview wall on wide screens (`>= 760px`).
final class _MultiviewPickerDock extends StatelessWidget {
  const _MultiviewPickerDock({
    required this.slotIndex,
    required this.activeCount,
    required this.capacity,
    required this.onPickRoom,
    required this.onFillLiveFollows,
    required this.onClose,
  });

  /// Target 0-based slot when picking for a specific cell, or null in free
  /// multi-add toggle mode.
  final int? slotIndex;
  final int activeCount;
  final int capacity;
  final void Function(LiveRoom room) onPickRoom;
  final VoidCallback onFillLiveFollows;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final title = slotIndex == null ? t.multiview.pickerPanelTitle : t.multiview.pickerTitle(index: slotIndex! + 1);
    return Container(
      margin: EdgeInsetsDirectional.only(
        end: PageLayoutScope.insetOf(context),
        top: DsSpace.s4,
        bottom: DsSpace.s16 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: DsBoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(theme.radii.card),
        shadows: [DsShadow.innerRing(colors.border)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, DsSpace.s8, DsSpace.s6, DsSpace.s4),
            child: Row(
              spacing: DsSpace.s6,
              children: [
                Expanded(
                  child: Row(
                    spacing: DsSpace.s6,
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.bodyStrong.copyWith(color: colors.text),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: colors.control,
                          borderRadius: BorderRadius.circular(DsRadii.pill),
                        ),
                        child: Text(
                          '$activeCount/$capacity',
                          style: theme.typography.numeric(
                            theme.typography.caption.copyWith(color: colors.textMuted, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                DsTooltip(
                  message: t.common.close,
                  excludeFromSemantics: true,
                  child: DsButton.icon(
                    variant: DsButtonVariant.ghost,
                    size: DsSize.sm,
                    semanticLabel: t.common.close,
                    onPressed: onClose,
                    icon: const DsIcon(DsIcons.x, size: 16),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(DsSpace.s12, 0, DsSpace.s12, DsSpace.s6),
            child: Text(
              slotIndex == null ? t.multiview.pickerQuickHint : t.multiview.pickerHint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption.copyWith(color: colors.textSubtle),
            ),
          ),
          Expanded(
            child: _MultiviewPickerBody(onPickRoom: onPickRoom, onFillLiveFollows: onFillLiveFollows),
          ),
        ],
      ),
    );
  }
}

/// Shared 4-in-1 room picker body used by both the wide dock and narrow sheet:
/// Follows (with live-only filter, refresh & one-tap fill), Popular by site,
/// Global Search across all platforms, History, and Paste Link / `site:id` direct add.
final class _MultiviewPickerBody extends ConsumerStatefulWidget {
  const _MultiviewPickerBody({required this.onPickRoom, required this.onFillLiveFollows});

  final void Function(LiveRoom room) onPickRoom;
  final VoidCallback onFillLiveFollows;

  @override
  ConsumerState<_MultiviewPickerBody> createState() => _MultiviewPickerBodyState();
}

final class _MultiviewPickerBodyState extends ConsumerState<_MultiviewPickerBody> {
  final TextEditingController _queryController = TextEditingController();
  _PickerSourceTab _tab = _PickerSourceTab.follows;
  String _query = '';
  bool _liveOnly = false;
  String? _popularSiteId;

  /// The partial-failure banner's dismissal, keyed on the failing set:
  /// closed means "read", and the next global search re-arms the sentence
  /// (the search page's banner keeps the same rule).
  String? _dismissedFailures;
  bool _refreshingFollows = false;
  int _refreshDone = 0;
  int _refreshTotal = 0;

  /// The scope writer the body talks to; `ref` is refused by the time
  /// dispose runs, so the notifier is captured while the body is alive —
  /// at open: a body closed without ever running the global search would
  /// otherwise leave the restore in dispose as the initializer's first
  /// reader, and `ref` answers it with a StateError.
  late final SearchSiteController _scopeNotifier;

  @override
  void initState() {
    super.initState();
    _scopeNotifier = ref.read(searchSiteIdProvider.notifier);
  }

  @override
  void dispose() {
    // The restore moves provider state, refused during teardown; it runs
    // after the frame, and puts back the *persisted* choice transiently —
    // this body's forced "all" is a passing surface's word and must not
    // rewrite the viewer's stored scope (the room search picker's rule).
    scheduleMicrotask(_scopeNotifier.restorePersistedScope);
    _queryController.dispose();
    super.dispose();
  }

  /// Parses either a supported live URL (via `clipboardRoomOf`) or a shorthand
  /// `platform:roomId` string (e.g. `huya:13579`).
  ({String platform, String roomId})? _parseDirectTarget(String raw, LiveSiteRegistry sites) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final fromUrl = clipboardRoomOf(trimmed);
    if (fromUrl != null) return fromUrl;
    final colon = trimmed.indexOf(':');
    if (colon > 0 && colon < trimmed.length - 1 && !trimmed.contains(' ')) {
      final platform = trimmed.substring(0, colon).trim().toLowerCase();
      final roomId = trimmed.substring(colon + 1).trim();
      if (roomId.isNotEmpty && sites.getById(platform) != null) {
        return (platform: platform, roomId: roomId);
      }
    }
    return null;
  }

  void _runGlobalSearch(String word) {
    final query = word.trim();
    if (query.isEmpty) return;
    if (_tab != _PickerSourceTab.search || _dismissedFailures != null) {
      setState(() {
        _tab = _PickerSourceTab.search;
        // A closed banner speaks again on a fresh ask.
        _dismissedFailures = null;
      });
    }
    // Transient, and rooms-pinned, like the room search picker's: a picker
    // passing by must not write the viewer's persisted scope over, and the
    // remembered tab on the search page must not leave this panel searching
    // anchors or areas — a feed of rooms that can never fill.
    _scopeNotifier.showTransient(kSearchAllPlatforms);
    unawaited(ref.read(searchProvider.notifier).search(query, target: LiveSearchTarget.rooms));
  }

  Future<void> _refreshFollows() async {
    if (_refreshingFollows) return;
    final rooms = ref.read(followsProvider).rooms;
    if (rooms.isEmpty) return;
    setState(() {
      _refreshingFollows = true;
      _refreshDone = 0;
      _refreshTotal = rooms.length;
    });
    var failed = 0;
    try {
      failed = await ref
          .read(followsProvider.notifier)
          .refreshRooms(
            rooms,
            quiet: true,
            bypassCooldown: true,
            onProgress: (done, total) {
              if (!mounted) return;
              setState(() {
                _refreshDone = done;
                _refreshTotal = total;
              });
            },
          );
    } on Object catch (error) {
      // A pass that died whole (the store write refused) says so once: every
      // caller rides in unawaited, and a silent stop would leave the picker
      // reading hours-old states as current (the favorites page's own word).
      appLog.forCategory('follows.refresh').warning('follow refresh pass failed', fields: {'error': '$error'});
      if (mounted) {
        showDsToast(context: context, title: context.t.favorites.refreshPassFailed, status: DsStatus.danger);
      }
    } finally {
      if (mounted) setState(() => _refreshingFollows = false);
    }
    if (!mounted) return;
    if (failed > 0) {
      showDsToast(
        context: context,
        title: context.t.favorites.refreshFailed(count: failed),
        status: DsStatus.warning,
      );
    }
  }

  void _ensurePopularLoaded(String siteId) {
    final feeds = ref.read(popularCatalogProvider);
    final feed = feeds[siteId];
    if (feed == null || (feed.rooms.isEmpty && !feed.loading && feed.error == null)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(ref.read(popularCatalogProvider.notifier).open(siteId));
      });
    }
  }

  bool _matches(LiveRoom room, String needle, LiveSiteRegistry sites) {
    if (needle.isEmpty) return true;
    final title = room.content.title.toLowerCase();
    final anchor = (room.anchor?.name ?? '').toLowerCase();
    final area = (room.area?.areaName ?? '').toLowerCase();
    final roomId = room.ref.roomId.toLowerCase();
    final site = sites.getById(room.ref.platform);
    final platform = (site == null ? room.ref.platform : localizedSiteName(site)).toLowerCase();
    return title.contains(needle) ||
        anchor.contains(needle) ||
        area.contains(needle) ||
        roomId.contains(needle) ||
        platform.contains(needle);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final sites = ref.watch(sitesProvider);
    final availableSites = sites.all;
    final wall = ref.watch(multiviewProvider);
    final onWall = <String, int>{};
    for (var i = 0; i < wall.slots.length; i++) {
      final key = wall.slots[i];
      if (key != null) onWall[key] = i;
    }

    final needle = _query.trim().toLowerCase();
    final directTarget = _parseDirectTarget(_query, sites);
    final tv = ref.watch(adaptiveDeviceProvider).isTv;

    final searchField = tv
        ? TvInputField(
            controller: _queryController,
            placeholder: t.multiview.pickerSearchShort,
            semanticLabel: t.multiview.pickerSearchPrompt,
            onChanged: (value) => setState(() => _query = value),
            onSubmitted: _runGlobalSearch,
          )
        : DsSearchField(
            controller: _queryController,
            placeholder: t.multiview.pickerSearchPrompt,
            semanticLabel: t.multiview.pickerSearchPrompt,
            onChanged: (value) => setState(() => _query = value),
            onSubmitted: (value) {
              final direct = _parseDirectTarget(value, sites);
              if (direct != null) {
                _pickDirect(direct, sites);
                return;
              }
              _runGlobalSearch(value);
            },
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12),
          child: searchField,
        ),
        if (directTarget != null) ...[
          const SizedBox(height: DsSpace.s6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12),
            child: _DirectAddBanner(
              label: t.multiview.pickerDirectAdd(
                target: '${_siteShort(sites, directTarget.platform)} · ${directTarget.roomId}',
              ),
              onPressed: () => _pickDirect(directTarget, sites),
            ),
          ),
        ],
        const SizedBox(height: DsSpace.s8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12),
          child: DsTabs<_PickerSourceTab>(
            value: _tab,
            onChanged: (next) {
              setState(() => _tab = next);
              if (next == _PickerSourceTab.search && needle.isNotEmpty) {
                _runGlobalSearch(_query);
              }
            },
            semanticLabel: t.multiview.pickerPanelTitle,
            tabs: [
              DsTab(value: _PickerSourceTab.follows, label: Text(t.multiview.pickerTabFollows)),
              DsTab(value: _PickerSourceTab.popular, label: Text(t.multiview.pickerTabPopular)),
              DsTab(value: _PickerSourceTab.search, label: Text(t.multiview.pickerTabSearch)),
              DsTab(value: _PickerSourceTab.history, label: Text(t.multiview.pickerTabHistory)),
            ],
          ),
        ),
        const SizedBox(height: DsSpace.s6),
        Expanded(
          child: switch (_tab) {
            _PickerSourceTab.follows => _followsTab(context, t, theme, colors, sites, onWall, needle),
            _PickerSourceTab.popular => _popularTab(context, t, theme, colors, sites, availableSites, onWall, needle),
            _PickerSourceTab.search => _searchTab(context, t, theme, colors, sites, onWall),
            _PickerSourceTab.history => _historyTab(context, t, theme, colors, sites, onWall, needle),
          },
        ),
      ],
    );
  }

  void _pickDirect(({String platform, String roomId}) target, LiveSiteRegistry sites) {
    final site = sites.getById(target.platform);
    if (site == null) {
      showDsToast(context: context, title: context.t.multiview.pickerDirectUnsupported, status: DsStatus.warning);
      return;
    }
    final room = LiveRoom.normalized(
      platform: target.platform,
      roomId: target.roomId,
      content: RoomContent.of(title: '${_siteShort(sites, target.platform)} · ${target.roomId}'),
    );
    _queryController.clear();
    setState(() => _query = '');
    widget.onPickRoom(room);
  }

  Widget _followsTab(
    BuildContext context,
    Translations t,
    DsThemeData theme,
    DsColors colors,
    LiveSiteRegistry sites,
    Map<String, int> onWall,
    String needle,
  ) {
    final follows = ref.watch(followsProvider);
    if (!follows.ready) {
      // The mirror answers every failure as `ready: false` + error, so the
      // error has to be read inside this gate: past it only the spinner is
      // reachable and a store that cannot open would spin forever (the
      // favorites page's own nesting — this file's history tab keeps the
      // same shape).
      if (follows.error case final error?) {
        return Center(
          child: DsEmptyState(
            icon: const DsIcon(DsIcons.cloudOff),
            title: Text(t.common.loadFailed),
            description: Text(error),
            actions: [DsButton(onPressed: () => ref.invalidate(followRepositoryProvider), child: Text(t.common.retry))],
          ),
        );
      }
      return const SkeletonRows();
    }

    final liveCount = follows.rooms.where((r) => r.broadcast.isLiveNow).length;
    final filtered = <LiveRoom>[];
    final seen = <String>{};
    for (final room in follows.rooms) {
      if (!seen.add(room.ref.identityKey)) continue;
      if (_liveOnly && !room.broadcast.isLiveNow) continue;
      if (!_matches(room, needle, sites)) continue;
      filtered.add(room);
    }
    // Live rooms always float to the top so picking is effortless.
    filtered.sort((a, b) {
      final liveDiff = (b.broadcast.isLiveNow ? 1 : 0) - (a.broadcast.isLiveNow ? 1 : 0);
      if (liveDiff != 0) return liveDiff;
      return (b.audience.onlineViewers ?? 0).compareTo(a.audience.onlineViewers ?? 0);
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12),
          child: Wrap(
            spacing: DsSpace.s6,
            runSpacing: DsSpace.s6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DsPressable(
                semanticLabel: t.multiview.pickerLiveOnly,
                onPressed: () => setState(() => _liveOnly = !_liveOnly),
                builder: (context, states, _) {
                  // Hover and focus light the chip alike: D-pad/keyboard users
                  // get the same signal mouse users do (_PickerRoomCard's
                  // lit pattern, the module's only form here before).
                  final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                  return Container(
                    // minHeight, not a height: the label grows with the user's
                    // font scale.
                    constraints: const BoxConstraints(minHeight: 26),
                    padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8),
                    decoration: BoxDecoration(
                      color: _liveOnly
                          ? colors.accentTint
                          : lit
                          ? colors.hover
                          : colors.control,
                      borderRadius: BorderRadius.circular(DsRadii.pill),
                      border: Border.all(color: _liveOnly || lit ? colors.accent : colors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: DsSpace.s4,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: _liveOnly ? colors.accent : colors.success.signal,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Text(
                          '${t.multiview.pickerLiveOnly} ($liveCount)',
                          style: theme.typography.caption.copyWith(
                            color: _liveOnly ? colors.accentText : colors.textMuted,
                            fontWeight: _liveOnly ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              DsButton(
                variant: DsButtonVariant.secondary,
                size: DsSize.xs,
                leading: _refreshingFollows
                    ? const DsSpinner(style: DsSpinnerStyle(size: 12))
                    : const DsIcon(DsIcons.refreshCw, size: 12),
                onPressed: _refreshingFollows || follows.rooms.isEmpty ? null : () => unawaited(_refreshFollows()),
                child: Text(t.multiview.pickerRefreshFollows),
              ),
              if (liveCount > 0)
                DsButton(
                  variant: DsButtonVariant.primary,
                  size: DsSize.xs,
                  leading: const DsIcon(DsIcons.sparkles, size: 12),
                  onPressed: widget.onFillLiveFollows,
                  child: Text(t.multiview.pickerFillLiveFollows),
                ),
            ],
          ),
        ),
        if (_refreshingFollows && _refreshTotal > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s6, DsSpace.s12, 0),
            child: DsProgressBar(value: (_refreshDone / _refreshTotal).clamp(0.0, 1.0)),
          ),
        const SizedBox(height: DsSpace.s6),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(DsSpace.s16),
                    child: DsEmptyState(
                      icon: const DsIcon(DsIcons.heart),
                      title: Text(needle.isEmpty ? t.multiview.pickerEmptyTitle : t.multiview.pickerNoMatch),
                      description: needle.isEmpty ? Text(t.multiview.pickerEmptyHint) : null,
                    ),
                  ),
                )
              : _roomListView(filtered, sites, onWall),
        ),
      ],
    );
  }

  Widget _popularTab(
    BuildContext context,
    Translations t,
    DsThemeData theme,
    DsColors colors,
    LiveSiteRegistry sites,
    List<LiveSite> availableSites,
    Map<String, int> onWall,
    String needle,
  ) {
    if (availableSites.isEmpty) {
      return Center(
        child: DsEmptyState(icon: const DsIcon(DsIcons.flame), title: Text(t.multiview.pickerNoMatch)),
      );
    }
    final activeSiteId = _popularSiteId != null && availableSites.any((s) => s.manifest.id == _popularSiteId)
        ? _popularSiteId!
        : availableSites.first.manifest.id;
    _ensurePopularLoaded(activeSiteId);
    final feed = ref.watch(popularCatalogProvider.select((feeds) => feeds[activeSiteId]));
    final rooms = [
      for (final room in feed?.rooms ?? const <LiveRoom>[])
        if (_matches(room, needle, sites)) room,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          // The chip rail rides the font scale: a pinned 30px clips the
          // labels at large sizes.
          height: MediaQuery.textScalerOf(context).scale(30),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12),
            itemCount: availableSites.length,
            separatorBuilder: (_, _) => const SizedBox(width: DsSpace.s6),
            itemBuilder: (context, index) {
              final site = availableSites[index];
              final selected = site.manifest.id == activeSiteId;
              return DsPressable(
                semanticLabel: localizedSiteName(site),
                onPressed: () {
                  setState(() => _popularSiteId = site.manifest.id);
                  _ensurePopularLoaded(site.manifest.id);
                },
                builder: (context, states, _) {
                  // Hover and focus light the chip alike (module's lit
                  // pattern): a keyboard/D-pad walk over the site strip
                  // showed nothing before.
                  final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: DsSpace.s8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? colors.accentTint
                          : lit
                          ? colors.hover
                          : colors.control,
                      borderRadius: BorderRadius.circular(DsRadii.pill),
                      border: Border.all(color: selected || lit ? colors.accent : colors.border),
                    ),
                    child: Text(
                      localizedSiteShortName(site),
                      style: theme.typography.caption.copyWith(
                        color: selected ? colors.accentText : colors.textMuted,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: DsSpace.s6),
        Expanded(
          child: feed == null || (feed.loading && rooms.isEmpty)
              ? const SkeletonRows()
              : feed.error != null && rooms.isEmpty
              ? Center(
                  child: DsEmptyState(
                    icon: const DsIcon(DsIcons.cloudOff),
                    title: Text(t.common.loadFailed),
                    actions: [
                      DsButton(
                        size: DsSize.sm,
                        onPressed: () => unawaited(ref.read(popularCatalogProvider.notifier).refresh(activeSiteId)),
                        child: Text(t.common.retry),
                      ),
                    ],
                  ),
                )
              : rooms.isEmpty
              ? Center(
                  child: DsEmptyState(icon: const DsIcon(DsIcons.flame), title: Text(t.multiview.pickerNoMatch)),
                )
              : _roomListView(rooms, sites, onWall),
        ),
      ],
    );
  }

  Widget _searchTab(
    BuildContext context,
    Translations t,
    DsThemeData theme,
    DsColors colors,
    LiveSiteRegistry sites,
    Map<String, int> onWall,
  ) {
    final search = ref.watch(searchProvider);
    // The "all" ask's partially failed platforms speak here too: the room
    // search picker shows the same banner over its results, and a picker
    // that silently drops those platforms' hits reads as the full answer.
    final failed = ref.watch(searchFailuresProvider);
    // The dismissal keys on the failing set: a platform that fails again
    // names itself again unless the viewer closed that same verdict.
    final failureKey = ([...failed]..sort()).join('|');
    if (search.loading && search.rooms.isEmpty) {
      return const SkeletonRows();
    }
    if (search.query.trim().isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(DsSpace.s16),
          child: DsEmptyState(
            icon: const DsIcon(DsIcons.search),
            title: Text(t.multiview.pickerTabSearch),
            description: Text(t.multiview.pickerSearchPrompt),
          ),
        ),
      );
    }
    if (search.rooms.isEmpty) {
      // An empty answer with an error in hand is a failure, not a no-match:
      // the first search where every platform refused would otherwise read
      // as "nothing found" with no way back — the room switcher's search
      // says the error and offers the retry.
      final error = search.error;
      if (error != null) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(DsSpace.s16),
            child: DsEmptyState(
              icon: const DsIcon(DsIcons.cloudOff),
              title: Text(t.common.loadFailed),
              // The controller's own verdicts are machine words ("no search
              // capability"): the shared mapping reads them as sentences,
              // the platforms' answers stay as they came.
              description: Text(searchFailureText(t, error) ?? error.message),
              actions: [
                DsButton(
                  onPressed: () => unawaited(ref.read(searchProvider.notifier).retry(target: LiveSearchTarget.rooms)),
                  child: Text(t.common.retry),
                ),
              ],
            ),
          ),
        );
      }
      // A zero-hit answer with some platforms merely partial says so: the
      // no-match verdict alone would read the failures as searched-and-empty
      // (the search page keeps the same banner-over-empty rule).
      if (failed.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(DsSpace.s16),
            child: DsEmptyState(icon: const DsIcon(DsIcons.search), title: Text(t.multiview.pickerNoMatch)),
          ),
        );
      }
      return Column(
        children: [
          if (_dismissedFailures != failureKey)
            Padding(
              padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s8, DsSpace.s12, 0),
              child: DsAlert(
                title: Text(t.search.partialFailureTitle),
                description: Text(
                  t.search.partialFailureDescription(
                    platforms: [for (final id in failed) _siteShort(sites, id)].join(localeListJoiner),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                action: Wrap(
                  spacing: DsSpace.s4,
                  runSpacing: DsSpace.s4,
                  children: [
                    DsButton(
                      variant: DsButtonVariant.secondary,
                      size: DsSize.sm,
                      onPressed: () =>
                          unawaited(ref.read(searchProvider.notifier).retry(target: LiveSearchTarget.rooms)),
                      child: Text(t.search.partialFailureRetry),
                    ),
                    DsTooltip(
                      excludeFromSemantics: true,
                      message: t.common.close,
                      child: DsButton.icon(
                        variant: DsButtonVariant.ghost,
                        size: DsSize.sm,
                        semanticLabel: t.common.close,
                        onPressed: () => setState(() => _dismissedFailures = failureKey),
                        icon: const DsIcon(DsIcons.x, size: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(DsSpace.s16),
                child: DsEmptyState(icon: const DsIcon(DsIcons.search), title: Text(t.multiview.pickerNoMatch)),
              ),
            ),
          ),
        ],
      );
    }
    final results = _roomListView(search.rooms, sites, onWall);
    if (failed.isEmpty) return results;
    return Column(
      children: [
        if (_dismissedFailures != failureKey)
          Padding(
            padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s8, DsSpace.s12, 0),
            child: DsAlert(
              title: Text(t.search.partialFailureTitle),
              description: Text(
                t.search.partialFailureDescription(
                  platforms: [for (final id in failed) _siteShort(sites, id)].join(localeListJoiner),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              action: Wrap(
                spacing: DsSpace.s4,
                runSpacing: DsSpace.s4,
                children: [
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    onPressed: () => unawaited(ref.read(searchProvider.notifier).retry(target: LiveSearchTarget.rooms)),
                    child: Text(t.search.partialFailureRetry),
                  ),
                  DsTooltip(
                    excludeFromSemantics: true,
                    message: t.common.close,
                    child: DsButton.icon(
                      variant: DsButtonVariant.ghost,
                      size: DsSize.sm,
                      semanticLabel: t.common.close,
                      onPressed: () => setState(() => _dismissedFailures = failureKey),
                      icon: const DsIcon(DsIcons.x, size: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Expanded(child: results),
      ],
    );
  }

  Widget _historyTab(
    BuildContext context,
    Translations t,
    DsThemeData theme,
    DsColors colors,
    LiveSiteRegistry sites,
    Map<String, int> onWall,
    String needle,
  ) {
    final history = ref.watch(historyProvider);
    if (!history.ready) {
      // The mirror answers every failure as `ready: false` + error, so the
      // error has to be read inside this gate: past it only the spinner is
      // reachable and a store that cannot open would spin forever (the
      // history page's own nesting).
      if (history.error case final error?) {
        return Center(
          child: DsEmptyState(
            icon: const DsIcon(DsIcons.cloudOff),
            title: Text(t.common.loadFailed),
            description: Text(error),
            actions: [
              DsButton(onPressed: () => ref.invalidate(historyRepositoryProvider), child: Text(t.common.retry)),
            ],
          ),
        );
      }
      return const SkeletonRows();
    }
    final rooms = <LiveRoom>[];
    final seen = <String>{};
    for (final (room, _) in history.records) {
      if (!seen.add(room.ref.identityKey)) continue;
      if (!_matches(room, needle, sites)) continue;
      rooms.add(room);
    }
    if (rooms.isEmpty) {
      return Center(
        child: DsEmptyState(icon: const DsIcon(DsIcons.history), title: Text(t.multiview.pickerNoMatch)),
      );
    }
    return _roomListView(rooms, sites, onWall);
  }

  Widget _roomListView(List<LiveRoom> rooms, LiveSiteRegistry sites, Map<String, int> onWall) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(DsSpace.s12, DsSpace.s3, DsSpace.s12, DsSpace.s12),
      itemCount: rooms.length,
      separatorBuilder: (_, _) => const SizedBox(height: DsSpace.s6),
      itemBuilder: (context, index) {
        final room = rooms[index];
        final assignedSlot = onWall[room.ref.identityKey];
        final site = sites.getById(room.ref.platform);
        final platformLabel = site == null ? room.ref.platform : localizedSiteShortName(site);
        return _PickerRoomCard(
          room: room,
          platformLabel: platformLabel,
          assignedSlot: assignedSlot,
          onPressed: () => widget.onPickRoom(room),
        );
      },
    );
  }

  static String _siteShort(LiveSiteRegistry sites, String id) {
    final site = sites.getById(id);
    return site == null ? id : localizedSiteShortName(site);
  }
}

/// Instant one-tap action bar shown when the user pastes a room URL or `site:id`.
final class _DirectAddBanner extends StatelessWidget {
  const _DirectAddBanner({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = DsTheme.colorsOf(context);
    final theme = DsTheme.of(context);
    return DsPressable(
      semanticLabel: label,
      onPressed: onPressed,
      builder: (context, states, _) {
        // Hover/focus deepen the banner's own accent border — the banner is
        // already tinted, so the border carries the lit signal (module's
        // hovered||focused pattern).
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: DsSpace.s12, vertical: DsSpace.s8),
          decoration: BoxDecoration(
            color: colors.accentTint,
            borderRadius: BorderRadius.circular(theme.radii.control(32)),
            border: Border.all(color: colors.accent.withValues(alpha: lit ? 1.0 : 0.45)),
          ),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              DsIcon(DsIcons.link, size: 14, color: colors.accent),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption.copyWith(color: colors.accentText, fontWeight: FontWeight.w600),
                ),
              ),
              DsIcon(DsIcons.plus, size: 14, color: colors.accent),
            ],
          ),
        );
      },
    );
  }
}

/// Compact, draggable room card inside the picker showing 16:9 thumbnail,
/// live indicator, title, streamer, platform, and active slot badge (`#N` or `+`).
final class _PickerRoomCard extends StatelessWidget {
  const _PickerRoomCard({
    required this.room,
    required this.platformLabel,
    required this.assignedSlot,
    required this.onPressed,
  });

  final LiveRoom room;
  final String platformLabel;
  final int? assignedSlot;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final onWall = assignedSlot != null;
    final isLive = room.broadcast.isLiveNow;
    final cover = room.content.coverUrl.trim();
    final anchor = room.anchor?.name.trim() ?? '';
    final title = room.content.title.trim().isNotEmpty ? room.content.title.trim() : anchor;
    final viewers = room.audience.onlineViewers ?? room.audience.popularity;

    final card = DsPressable(
      semanticLabel: onWall ? '$title · ${t.multiview.alreadyShown(index: assignedSlot! + 1)}' : title,
      onPressed: onPressed,
      builder: (context, states, _) {
        final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
        return Container(
          padding: const EdgeInsets.all(DsSpace.s6),
          decoration: DsBoxDecoration(
            color: onWall
                ? colors.accent.withValues(alpha: 0.10)
                : lit
                ? colors.hover
                : colors.control.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(10),
            shadows: [DsShadow.innerRing(onWall ? colors.accent.withValues(alpha: 0.65) : colors.border)],
          ),
          child: Row(
            spacing: DsSpace.s8,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  width: 68,
                  height: 40,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (cover.isNotEmpty)
                        Image(
                          image: cachedImage(cover, policy: ImageCachePolicies.liveRoomCover, width: 160),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => ColoredBox(color: colors.control),
                        )
                      else
                        ColoredBox(
                          color: colors.control,
                          child: Center(child: DsIcon(DsIcons.tv, size: 16, color: colors.textSubtle)),
                        ),
                      if (!isLive) const ColoredBox(color: OnVideoColors.dimLight),
                      PositionedDirectional(
                        top: 4,
                        start: 4,
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: isLive ? colors.success.signal : colors.textSubtle,
                            shape: BoxShape.circle,
                            border: Border.all(color: OnVideoColors.edge),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 2,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.caption.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                    ),
                    Row(
                      spacing: DsSpace.s4,
                      children: [
                        // Flexed, not bare: the chip is the row's one
                        // intrinsic-width child left when both neighbours
                        // yield, and a wide localized short name would
                        // stripe the card line (the wall's _titleTag cap
                        // rule).
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: colors.border),
                            ),
                            child: Text(
                              platformLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.caption.copyWith(color: colors.textMuted),
                            ),
                          ),
                        ),
                        if (anchor.isNotEmpty && anchor != title)
                          Flexible(
                            child: Text(
                              anchor,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.caption.copyWith(color: colors.textSubtle),
                            ),
                          ),
                        if (viewers != null && viewers > 0 && isLive)
                          Flexible(
                            child: Text(
                              _formatViewers(viewers),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.numeric(
                                theme.typography.caption.copyWith(color: colors.textSubtle),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (onWall)
                Container(
                  height: 24,
                  padding: const EdgeInsets.symmetric(horizontal: 7),
                  decoration: BoxDecoration(color: colors.accent, borderRadius: BorderRadius.circular(DsRadii.pill)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 2,
                    children: [
                      Text(
                        '#${assignedSlot! + 1}',
                        style: theme.typography.numeric(
                          theme.typography.caption.copyWith(color: colors.onAccent, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: lit ? colors.accentTint : colors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: lit ? colors.accent : colors.border),
                  ),
                  child: Center(
                    child: DsIcon(DsIcons.plus, size: 13, color: lit ? colors.accentText : colors.textMuted),
                  ),
                ),
            ],
          ),
        );
      },
    );

    return Draggable<LiveRoom>(
      data: room,
      maxSimultaneousDrags: 1,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: _DragRoomChip(title: title, platform: platformLabel),
      childWhenDragging: Opacity(opacity: 0.45, child: card),
      child: card,
    );
  }

  static String _formatViewers(int count) => AudienceFormat.format(count);
}
