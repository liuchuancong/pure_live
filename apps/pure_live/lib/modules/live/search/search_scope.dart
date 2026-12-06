import 'dart:async' show StreamSubscription, Timer, unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart' show LiveSite, LiveSiteError, LiveSiteUnsupported;
import 'package:live_storage/live_storage.dart' show StoragePrefs;

import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/search/search_capability.dart';
import 'package:pure_live/shared/shared.dart' show localizedSiteIcon, localizedSiteName;
import 'package:pure_live/shared/widgets/app_panel.dart';

/// Platforms outside mainland China: without a proxy their requests usually
/// fail there, which is why "all" lets the viewer leave them out.
const Set<String> overseasSearchPlatforms = {
  'twitch',
  'soop',
  'picarto',
  'twitcasting',
  'niconico',
  'showroom',
  'chzzk',
  'liveme',
  'tiktok',
  'youtube',
  'bigo',
  'pandalive',
  'fc2live',
  'steambroadcast',
  '17live',
  'kick',
  // sixroom (v.6.cn) answers from the mainland: grouping it overseas would
  // tell viewers a reachable site usually fails without a proxy.
};

/// The platforms the viewer leaves out of the search's "all", persisted as a
/// JSON list under `search.allExcluded` (the reference's record).
final class SearchExcludedController extends Notifier<Set<String>> {
  /// The stored key.
  static const String key = 'search.allExcluded';

  StreamSubscription<Set<String>>? _subscription;

  /// The read after a restore, settled like the vod shelf's — one read
  /// shortly after a burst of writes instead of one per broadcast.
  Timer? _reload;

  @override
  Set<String> build() {
    // A restored backup writes the key straight into the preference store;
    // a controller still holding its pre-restore set would stamp that back
    // flat on the next scope save (the vod shelf's own rule).
    _subscription = StoragePrefs.watch().listen(
      (keys) {
        if (!keys.contains(key)) return;
        _reload?.cancel();
        _reload = Timer(const Duration(milliseconds: 800), () {
          if (ref.mounted) state = _read();
        });
      },
      onError: (Object _) {
        // A watch stream that dies leaves the set on its last read; the
        // next save rewrites it whole.
      },
    );
    ref.onDispose(() {
      unawaited(_subscription?.cancel() ?? Future<void>.value());
      _reload?.cancel();
    });
    return _read();
  }

  Set<String> _read() {
    try {
      final raw = StoragePrefs.getString(key);
      if (raw == null || raw.isEmpty) return const <String>{};
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <String>{};
      return {
        for (final id in decoded)
          if (id is String && id.trim().isNotEmpty) id.trim().toLowerCase(),
      };
    } on Object {
      return const <String>{};
    }
  }

  /// Stores [excluded]; an empty set clears the record.
  Future<void> save(Set<String> excluded) async {
    final clean = {
      for (final id in excluded)
        if (id.trim().isNotEmpty) id.trim().toLowerCase(),
    };
    state = clean;
    try {
      if (clean.isEmpty) {
        await StoragePrefs.remove(key);
      } else {
        await StoragePrefs.setString(key, jsonEncode(clean.toList()..sort()));
      }
    } on Object {
      // A preference; a closed store loses it.
    }
  }
}

/// The platforms left out of "all".
final searchExcludedProvider = NotifierProvider<SearchExcludedController, Set<String>>(SearchExcludedController.new);

/// The failure verdicts the search's own asks raise, word for word what
/// [searchFailureText] matches: the controller writes these messages and
/// this mapping translates them — one source for both sides, so a reworded
/// verdict cannot leave the UI's sentence silently unmapped (the platform's
/// own answers stay free-form by design).
const String kSearchNoCapabilityMessage = 'no search capability';
const String kSearchTargetUnsupportedPrefix = 'search target ';
const String kSearchTimedOutMessage = 'search timed out';
const String kSearchEveryPlatformFailedMessage = 'every platform failed';

/// The list joiner follows the locale — the settings dialogs' own summaries
/// use the same branch. Shared here so every search surface joins its names
/// the same way.
String get localeListJoiner => LocaleSettings.currentLocale.languageCode == 'zh' ? '、' : ', ';

/// The search's failure words. This app's own verdicts — the capability
/// refusal, the request window, the "all" scope's empty answer — read as
/// sentences; the platform's own answers stay as they came (the same rule
/// the popular feed's `_feedFailureText` runs under). Every surface that
/// shows `search.error` shares this one mapping.
String? searchFailureText(Translations t, LiveSiteError? error) {
  if (error == null) return null;
  final message = error.message;
  if (error is LiveSiteUnsupported && message == kSearchNoCapabilityMessage) return t.search.noCapability;
  if (error is LiveSiteUnsupported && message.startsWith(kSearchTargetUnsupportedPrefix)) {
    return t.search.targetUnsupported;
  }
  if (message == kSearchTimedOutMessage) return t.search.timedOut;
  if (message == kSearchEveryPlatformFailedMessage) return t.search.everyPlatformFailed;
  return message;
}

/// Opens the search-scope panel: what every platform finds, and which ones
/// "all" searches, domestic and overseas apart, with "domestic only" and
/// "select all". Answers the excluded set, or [excluded] when dismissed.
Future<Set<String>> showSearchScopePanel(
  BuildContext context, {
  required List<LiveSite> sites,
  required Set<String> excluded,
}) async {
  final result = await showAppPanel<Set<String>>(
    context: context,
    builder: (context) => _SearchScopePanel(
      sites: sites,
      excluded: {
        for (final site in sites)
          if (excluded.contains(site.manifest.id)) site.manifest.id,
      },
    ),
  );
  if (result == null) return excluded;
  // The panel only offers the shown platforms: an exclusion a hidden
  // platform carries would silently vanish on save — and the platform
  // would sneak back into "all" once shown again. The dropped ones ride
  // through with the panel's answer.
  final offered = {for (final site in sites) site.manifest.id};
  return {...result, ...excluded.difference(offered)};
}

final class _SearchScopePanel extends StatefulWidget {
  const _SearchScopePanel({required this.sites, required this.excluded});

  final List<LiveSite> sites;
  final Set<String> excluded;

  @override
  State<_SearchScopePanel> createState() => _SearchScopePanelState();
}

final class _SearchScopePanelState extends State<_SearchScopePanel> {
  late Set<String> _excluded = {...widget.excluded};

  int get _chosen => widget.sites.length - _excluded.length;

  void _set(Set<String> next) {
    // Leaving every platform out would search none: keep the last one.
    if (next.length >= widget.sites.length) return;
    setState(() => _excluded = next);
  }

  void _toggle(String id, {required bool included}) {
    final next = {..._excluded};
    if (included) {
      next.remove(id);
    } else {
      next.add(id);
    }
    _set(next);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final muted = theme.typography.caption.copyWith(color: colors.textMuted);
    final domestic = [
      for (final site in widget.sites)
        if (!overseasSearchPlatforms.contains(site.manifest.id)) site,
    ];
    final overseas = [
      for (final site in widget.sites)
        if (overseasSearchPlatforms.contains(site.manifest.id)) site,
    ];
    final accent = DsTheme.colorsOf(context).accent;

    Widget group(String title, List<LiveSite> members) {
      if (members.isEmpty) return const SizedBox.shrink();
      Widget tag(String text) => Container(
        margin: const EdgeInsets.only(left: DsSpace.s3),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          color: colors.textMuted.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(text, style: theme.typography.caption.copyWith(color: colors.textMuted)),
      );
      return DsListSection(
        header: Row(
          children: [
            Expanded(
              child: Text(title, style: theme.typography.bodyStrong.copyWith(color: accent)),
            ),
            Text(
              '${members.where((site) => !_excluded.contains(site.manifest.id)).length}/${members.length}',
              style: muted,
            ),
          ],
        ),
        children: [
          for (final site in members)
            DsListRow(
              leading: localizedSiteIcon(site, size: 20) ?? const DsIcon(DsIcons.antenna),
              title: Wrap(
                spacing: DsSpace.s3,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(localizedSiteName(site)),
                  if (SearchCapabilities.of(site.manifest.id).anchors) tag(t.search.scopeTagAnchors),
                  if (SearchCapabilities.of(site.manifest.id).webSearch) tag(t.search.scopeTagWeb),
                ],
              ),
              description: Text(searchCoverageShortText(t, SearchCapabilities.of(site.manifest.id))),
              trailing: DsCheckbox(
                value: !_excluded.contains(site.manifest.id),
                // The row's title is a sibling node, not the checkbox's: a
                // screen reader on the checkbox announces only the state
                // unless the platform's name rides along.
                semanticLabel: localizedSiteName(site),
                // The last chosen platform cannot be left out.
                onChanged: _chosen == 1 && !_excluded.contains(site.manifest.id)
                    ? null
                    : (value) => _toggle(site.manifest.id, included: value ?? false),
              ),
              // The whole row answers: the checkbox is the state, the row is
              // the tap target, as wide as the panel.
              onPressed: _chosen == 1 && !_excluded.contains(site.manifest.id)
                  ? null
                  : () => _toggle(site.manifest.id, included: !_excluded.contains(site.manifest.id)),
            ),
        ],
      );
    }

    return AppPanel(
      title: Text(t.search.scopeTitle),
      footer: DsButton(
        onPressed: _chosen == 0 ? null : () => Navigator.of(context).pop(_excluded),
        child: Text(t.search.scopeApply),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DsSpace.s8,
          children: [
            Text(
              '${t.search.scopeHint}\n${t.search.scopeTagsHint}',
              style: theme.typography.body.copyWith(color: colors.textMuted, height: 1.5),
            ),
            // Wrap, not a bare Row: at large text scales a single label can
            // outgrow the phone panel, and the failure banner's buttons take
            // the same shape for the same reason.
            Wrap(
              spacing: DsSpace.s8,
              runSpacing: DsSpace.s4,
              children: [
                DsButton(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  onPressed: domestic.isEmpty ? null : () => _set({for (final site in overseas) site.manifest.id}),
                  child: Text(t.search.scopeDomesticOnly),
                ),
                DsButton(
                  variant: DsButtonVariant.ghost,
                  size: DsSize.sm,
                  onPressed: () => _set(<String>{}),
                  child: Text(t.search.scopeSelectAll),
                ),
              ],
            ),
            group(t.search.scopeDomestic, domestic),
            group(t.search.scopeOverseas, overseas),
          ],
        ),
      ),
    );
  }
}
