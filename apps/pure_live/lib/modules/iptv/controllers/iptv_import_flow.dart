import 'dart:async' show unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_iptv/live_iptv.dart';
import 'package:live_net/live_net.dart' show ClientProfile;
import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/app/providers/network/network_providers.dart' show networkFactoryProvider;
import 'package:pure_live/modules/iptv/controllers/iptv_controller.dart' show iptvLibraryProvider;
import 'package:pure_live/modules/iptv/controllers/iptv_epg_controller.dart';
import 'package:pure_live/modules/iptv/controllers/iptv_sources_controller.dart';

/// What is being imported.
enum IptvImportKind {
  /// A channel list.
  playlist,

  /// A programme guide.
  guide,
}

/// Where the import reads from.
enum IptvImportOrigin {
  /// A web address.
  link,

  /// Pasted text.
  text,

  /// A file picked from the device.
  file,

  /// An address sent from a phone (TV only).
  scan,

  /// An Xtream Codes account.
  xtream,
}

/// The step the page is on.
enum IptvImportStep {
  /// Choosing and filling a source.
  source,

  /// Reading it (a download, a decode).
  reading,

  /// Looking at what would be written.
  preview,

  /// Writing it.
  writing,

  /// What was written.
  done,
}

/// The page's temporary state: nothing here outlives the page.
///
/// The inputs are the page's own text controllers; this holds what they
/// lead to — the preview the importer answered, the viewer's choices over
/// it (the name, the groups to hide, the guide to attach), and the result.
typedef IptvImportFlowState = ({
  IptvImportKind kind,
  IptvImportOrigin origin,
  IptvImportStep step,
  IptvPlaylistPreview? playlist,
  IptvGuidePreview? guide,
  String name,
  Set<String> hiddenGroups,
  bool attachGuide,
  bool replaceNamed,
  String? guideCandidate,
  IptvImportResult? result,
  IptvImportResult? guideResult,
  XtreamAccount? account,
  Object? accountError,

  /// Whether [accountError] was the panel refusing the credentials (as
  /// opposed to an unreachable server or an unreadable answer). Decided once
  /// here — the pane must not re-parse the error's words.
  bool accountRejected,
  bool checkingAccount,
});

/// How an import page opens: on which kind, on which source, and with what
/// already filled in (a link the clipboard held).
final class IptvImportLaunch {
  /// A launch.
  const new({this.kind = IptvImportKind.playlist, this.origin, this.link});

  /// What to import.
  final IptvImportKind kind;

  /// The source to open on; the page chooses when null.
  final IptvImportOrigin? origin;

  /// An address to fill in.
  final String? link;
}

/// The flow behind one import page: preview first, write on the viewer's
/// word, and say exactly what happened.
///
/// It owns no data: every preview and import read goes through the source
/// and guide controllers (and through them the importer), so the page shows
/// what the library itself would do; the account check and the name-clash
/// probes read the library and network directly (read-only looks, no
/// writes), and closing the page mid-way leaves nothing half-written — a
/// preview is never stored.
final class IptvImportFlow extends Notifier<IptvImportFlowState> {
  /// The preview ask this notifier is on. Each preview entry bumps it, and
  /// a settled read answers only when its ask is still the newest: the
  /// routed downloads retry per mirror candidate and can finish out of
  /// order, and an older answer landing last would overwrite the newer
  /// preview with stale content (commit's same-frame step gate is the
  /// writing-side twin of this pin).
  int _previewGen = 0;

  /// The flow generation the committed attach belongs to. Every reset
  /// bumps it: the attach runs unawaited past the Done page (its downloads
  /// retry per mirror candidate and can take the better part of a minute),
  /// and an older attach landing after "import another" must not pin its
  /// guide badge on a flow that has moved on to a different import.
  int _flowGen = 0;

  /// The account check this notifier is on. Every checkXtream entry bumps
  /// it: the ask rides the routed catalogue call (a 30s budget per try) and
  /// the viewer can re-ask with edited credentials while the first answer
  /// is still in flight — a slower first answer settling last must not
  /// overwrite the second's account (or flip its rejected word back) with
  /// stale content (the preview pin's rule above).
  int _checkGen = 0;

  /// The flow's starting state.
  @override
  IptvImportFlowState build() => (
    kind: IptvImportKind.playlist,
    origin: IptvImportOrigin.link,
    step: IptvImportStep.source,
    playlist: null,
    guide: null,
    name: '',
    hiddenGroups: const {},
    attachGuide: false,
    replaceNamed: false,
    guideCandidate: null,
    result: null,
    guideResult: null,
    account: null,
    accountError: null,
    accountRejected: false,
    checkingAccount: false,
  );

  /// Switches what is imported, back to the source step.
  void setKind(IptvImportKind kind) {
    if (kind == state.kind) return;
    final origin = switch ((kind, state.origin)) {
      (IptvImportKind.guide, IptvImportOrigin.text || IptvImportOrigin.xtream || IptvImportOrigin.scan) =>
        IptvImportOrigin.link,
      _ => state.origin,
    };
    state = _reset(kind: kind, origin: origin);
  }

  /// Chooses where the import reads from.
  void setOrigin(IptvImportOrigin origin) {
    if (origin == state.origin && state.step == IptvImportStep.source) return;
    state = _reset(kind: state.kind, origin: origin);
  }

  /// Back from a preview or a result to the source, keeping the inputs. The
  /// "import another" verb passes `keepName: false`: the kept name is the one
  /// just written, so every fresh import would open with a clash warning.
  void backToSource({bool keepName = true}) =>
      state = _reset(kind: state.kind, origin: state.origin, name: keepName ? null : '');

  /// The name the import will carry.
  void setName(String name) => state = _with(name: name, replaceNamed: false);

  /// Whether the import takes over the other playlist that has its name.
  void setReplaceNamed({required bool value}) => state = _with(replaceNamed: value);

  /// The stored playlist — other than the one this address already is — that
  /// carries the name typed, or null.
  ///
  /// The page asks before it writes: replace that one, or keep both under
  /// another name. Never a silent overwrite, never two sources one name.
  IptvPlaylist? nameClash() {
    if (state.kind != IptvImportKind.playlist) return null;
    final library = ref.read(iptvLibraryProvider).value;
    final named = library?.playlistNamed(state.name.trim());
    if (named == null || named.id == state.playlist?.urlClash?.id) return null;
    return named;
  }

  /// A free name beside [taken]: `name (2)`, `name (3)`, …
  String freeNameFor(String taken) {
    final library = ref.read(iptvLibraryProvider).value;
    for (var n = 2; ; n++) {
      final candidate = '$taken ($n)';
      if (library?.playlistNamed(candidate) == null) return candidate;
    }
  }

  /// The stored guide — other than the one this preview would update — that
  /// carries the name typed, or null. The playlist twin of [nameClash]: the
  /// page asks before it writes, replace that one or keep both under another
  /// name; never a silent overwrite, never two sources one name.
  EpgSource? guideNameClash() {
    if (state.kind != IptvImportKind.guide) return null;
    final library = ref.read(iptvLibraryProvider).value;
    final name = state.name.trim().toLowerCase();
    if (library == null || name.isEmpty) return null;
    final source = state.guide?.source;
    for (final stored in library.guideSources) {
      if (stored.name.trim().toLowerCase() != name) continue;
      // The same name from the same address is the preview's own stored
      // self (_guideNameIsOurs): a sync in all but name, not a clash.
      if (source != null && stored.source.trim() == source.trim()) continue;
      return stored;
    }
    return null;
  }

  /// A free guide name beside [taken]: `name (2)`, `name (3)`, …
  String freeGuideNameFor(String taken) {
    final library = ref.read(iptvLibraryProvider).value;
    for (var n = 2; ; n++) {
      final candidate = '$taken ($n)';
      final lower = candidate.trim().toLowerCase();
      final taken0 = library?.guideSources.any((stored) => stored.name.trim().toLowerCase() == lower) ?? false;
      if (!taken0) return candidate;
    }
  }

  /// Shows or hides [group] once the import is in.
  void toggleGroup(String group, {required bool shown}) {
    final hidden = {...state.hiddenGroups};
    if (shown) {
      hidden.remove(group);
    } else {
      hidden.add(group);
    }
    state = _with(hiddenGroups: hidden);
  }

  /// Shows every group, or hides every group.
  void setAllGroups({required bool shown}) {
    final groups = state.playlist?.result.groupCounts.keys ?? const <String>[];
    state = _with(hiddenGroups: shown ? const {} : groups.toSet());
  }

  /// Whether the guide the playlist names is added with it.
  void setAttachGuide({required bool value}) => state = _with(attachGuide: value);

  /// Previews the playlist at [address].
  Future<void> previewLink(String address) async {
    final uri = Uri.tryParse(address.trim());
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https') || uri.host.isEmpty) {
      return;
    }
    final gen = ++_previewGen;
    state = _with(step: IptvImportStep.reading);
    // The previewers answer failures as failed previews, not throws; the
    // net below is for whatever slips past that contract, because a throw
    // here would park the flow on `reading` with every control disabled —
    // the page would be dead with no spinner showing why.
    if (state.kind == IptvImportKind.guide) {
      final IptvGuidePreview preview;
      try {
        preview = await ref.read(iptvEpgProvider.notifier).previewUrl(uri);
      } on Object catch (error) {
        appLog.forCategory('iptv.epg').warning('guide preview threw', fields: {'error': '$error'});
        _showGuide(
          IptvGuidePreview.failed(IptvImportResult(IptvImportStatus.failed), source: '$uri'),
          fallbackName: uri.host,
          gen: gen,
        );
        return;
      }
      _showGuide(preview, fallbackName: uri.host, gen: gen);
      return;
    }
    final IptvPlaylistPreview preview;
    try {
      preview = await ref.read(iptvSourcesProvider.notifier).previewUrl(uri);
    } on Object catch (error) {
      appLog.forCategory('iptv.playlist').warning('playlist preview threw', fields: {'error': '$error'});
      _showPlaylist(
        IptvPlaylistPreview.failed(IptvImportResult(IptvImportStatus.failed)),
        fallbackName: uri.host,
        gen: gen,
      );
      return;
    }
    _showPlaylist(preview, fallbackName: preview.urlClash?.name ?? preview.suggestedName ?? uri.host, gen: gen);
  }

  /// Previews pasted [text].
  Future<void> previewText(String text, {required String fallbackName}) async {
    if (text.trim().isEmpty) return;
    final gen = ++_previewGen;
    state = _with(step: IptvImportStep.reading);
    final IptvPlaylistPreview preview;
    try {
      preview = await ref.read(iptvSourcesProvider.notifier).previewText(text);
    } on Object catch (error) {
      // Same net as the link preview above: a throw must still leave
      // `reading`.
      appLog.forCategory('iptv.playlist').warning('playlist preview threw', fields: {'error': '$error'});
      _showPlaylist(
        IptvPlaylistPreview.failed(IptvImportResult(IptvImportStatus.failed)),
        fallbackName: fallbackName,
        gen: gen,
      );
      return;
    }
    _showPlaylist(preview, fallbackName: preview.suggestedName ?? fallbackName, gen: gen);
  }

  /// Previews a picked file's [bytes], named after the file.
  Future<void> previewFile(List<int> bytes, {required String fileName, required String path}) async {
    final gen = ++_previewGen;
    state = _with(step: IptvImportStep.reading);
    final base = _baseName(fileName);
    // Same net as the link preview above: a throw must still leave
    // `reading`.
    if (state.kind == IptvImportKind.guide) {
      final IptvGuidePreview preview;
      try {
        preview = await ref.read(iptvEpgProvider.notifier).previewBytes(bytes, source: path);
      } on Object catch (error) {
        appLog.forCategory('iptv.epg').warning('guide preview threw', fields: {'error': '$error'});
        _showGuide(
          IptvGuidePreview.failed(IptvImportResult(IptvImportStatus.failed), source: path),
          fallbackName: base,
          gen: gen,
        );
        return;
      }
      _showGuide(preview, fallbackName: base, gen: gen);
      return;
    }
    final IptvPlaylistPreview preview;
    try {
      preview = await ref.read(iptvSourcesProvider.notifier).previewBytes(bytes);
    } on Object catch (error) {
      appLog.forCategory('iptv.playlist').warning('playlist preview threw', fields: {'error': '$error'});
      _showPlaylist(
        IptvPlaylistPreview.failed(IptvImportResult(IptvImportStatus.failed)),
        fallbackName: base,
        gen: gen,
      );
      return;
    }
    _showPlaylist(preview, fallbackName: preview.suggestedName ?? base, gen: gen);
  }

  /// Asks an Xtream panel about [source]'s account, for the line under the
  /// form; an import does not wait for it.
  Future<void> checkXtream(XtreamSource source) async {
    final gen = ++_checkGen;
    state = _with(checkingAccount: true, clearAccount: true);
    try {
      final http = ref.read(networkFactoryProvider).create(profile: ClientProfile.api);
      final account = await XtreamCatalogService(http: http).fetchAccount(source);
      if (!ref.mounted || gen != _checkGen) return;
      state = _with(account: account, checkingAccount: false);
    } on Object catch (error) {
      // The catalogue service says a refused account in its message's words;
      // reading those words belongs here and nowhere else, so the pane's
      // red/yellow split survives a rewording of the error's wrapping.
      final rejected = error is FormatException && error.message.contains('rejected');
      if (!ref.mounted || gen != _checkGen) return;
      state = _with(accountError: error, accountRejected: rejected, checkingAccount: false, clearAccount: true);
    }
  }

  /// Writes what the preview showed.
  Future<void> commit() async {
    final playlist = state.playlist;
    final guide = state.guide;
    final name = state.name.trim();
    if (name.isEmpty) return;
    // The writing step hides the commit button, but the hide lands on the
    // next frame; a same-frame second tap would re-enter here and race the
    // first write (its echo reads as a misleading "failed" toast).
    if (state.step == IptvImportStep.writing) return;
    if (state.kind == IptvImportKind.guide && guide != null) {
      // The footer gates the verb on the same question; this bounce is its
      // same-frame second-tap defense, word for word the playlist's.
      if (guideNameClash() != null && !state.replaceNamed) {
        state = _with(step: IptvImportStep.preview);
        return;
      }
      state = _with(step: IptvImportStep.writing);
      final result = await ref
          .read(iptvEpgProvider.notifier)
          .commitPreview(guide, name: name, replace: state.replaceNamed || _guideNameIsOurs(name));
      if (!ref.mounted) return;
      state = _with(step: result.isImported ? IptvImportStep.done : IptvImportStep.preview, result: result);
      return;
    }
    if (playlist == null) {
      // Defensive: the preview step is only reachable with something
      // readable, but a stray write without one must not park the flow on
      // the writing step (the footer hides and the spinner never stops) —
      // and preview is no home either, the pane's build reads the playlist
      // with a bare `!`. The source step is the one place that renders
      // without a playlist, so the flow restarts there.
      state = _reset(kind: state.kind, origin: state.origin);
      return;
    }
    state = _with(step: IptvImportStep.writing);
    final clash = nameClash();
    if (clash != null && !state.replaceNamed) {
      state = _with(step: IptvImportStep.preview);
      return;
    }
    final result = await ref
        .read(iptvSourcesProvider.notifier)
        .commitPreview(
          playlist,
          name: name,
          replaceId: playlist.urlClash?.id ?? clash?.id,
          hiddenGroups: state.hiddenGroups,
        );
    if (!ref.mounted) return;
    state = _with(step: result.isImported ? IptvImportStep.done : IptvImportStep.preview, result: result);
    if (!result.isImported || result.id == null) return;
    if (state.attachGuide) {
      final gen = _flowGen;
      unawaited(_attach(result.id!, gen: gen));
    }
  }

  Future<void> _attach(String playlistId, {required int gen}) async {
    final guideId = await ref.read(iptvEpgProvider.notifier).attachPlaylistGuide(playlistId, force: state.attachGuide);
    // A reset moved the flow on ("import another", a kind or origin change):
    // the guide this attach was fetching belongs to the import that is gone,
    // and pinning its badge on the current one would show a Done page
    // naming a guide this import never asked for.
    if (!ref.mounted || gen != _flowGen) return;
    // The id answers "ours landed" whether the guide was net-new or a
    // same-named replace: the commit replaces in place, so a count
    // comparison only ever saw the net-new case and left the Done page
    // silent about a guide that did land (and equally silent when every
    // address failed — null keeps that quiet too, as it should).
    if (guideId != null) {
      state = _with(guideResult: IptvImportResult(IptvImportStatus.imported, id: guideId));
    }
  }

  /// Whether the guide called [name] is the one the preview would update —
  /// a sync in all but name, not a clash to ask about.
  bool _guideNameIsOurs(String name) {
    final library = ref.read(iptvLibraryProvider).value;
    final source = state.guide?.source;
    if (library == null || source == null) return false;
    return library.guideSources.any(
      (stored) => stored.name.trim().toLowerCase() == name.toLowerCase() && stored.source.trim() == source.trim(),
    );
  }

  void _showPlaylist(IptvPlaylistPreview preview, {required String fallbackName, required int gen}) {
    // A newer ask owns the page; this settled read is the older one's echo
    // and must not overwrite what it found.
    if (!ref.mounted || gen != _previewGen) return;
    final library = ref.read(iptvLibraryProvider).value;
    final hasGuide = library?.guideSources.isNotEmpty ?? false;
    state = _with(
      step: IptvImportStep.preview,
      playlist: preview,
      name: state.name.trim().isEmpty ? fallbackName : state.name,
      hiddenGroups: const {},
      attachGuide: preview.result.header.declaresGuide && !hasGuide,
      guideCandidate: preview.result.header.guideUrls.firstOrNull,
    );
  }

  void _showGuide(IptvGuidePreview preview, {required String fallbackName, required int gen}) {
    if (!ref.mounted || gen != _previewGen) return;
    state = _with(
      step: IptvImportStep.preview,
      guide: preview,
      name: state.name.trim().isEmpty ? fallbackName : state.name,
    );
  }

  static String _baseName(String fileName) {
    final dot = fileName.lastIndexOf('.');
    final base = (dot > 0 ? fileName.substring(0, dot) : fileName).trim();
    return base.isEmpty ? fileName : base;
  }

  IptvImportFlowState _reset({required IptvImportKind kind, required IptvImportOrigin origin, String? name}) {
    // The flow has moved on: an attach still flying for the import that was
    // just cleared must not write its guide into this one (the twin of the
    // preview pin above).
    _flowGen++;
    return (
      kind: kind,
      origin: origin,
      step: IptvImportStep.source,
      playlist: null,
      guide: null,
      name: name ?? state.name,
      hiddenGroups: const {},
      attachGuide: false,
      replaceNamed: false,
      guideCandidate: null,
      result: null,
      guideResult: null,
      account: state.account,
      accountError: state.accountError,
      accountRejected: state.accountRejected,
      checkingAccount: false,
    );
  }

  IptvImportFlowState _with({
    IptvImportStep? step,
    IptvPlaylistPreview? playlist,
    IptvGuidePreview? guide,
    String? name,
    Set<String>? hiddenGroups,
    bool? attachGuide,
    bool? replaceNamed,
    String? guideCandidate,
    IptvImportResult? result,
    IptvImportResult? guideResult,
    XtreamAccount? account,
    Object? accountError,
    bool? accountRejected,
    bool? checkingAccount,
    bool clearAccount = false,
  }) => (
    kind: state.kind,
    origin: state.origin,
    step: step ?? state.step,
    playlist: playlist ?? state.playlist,
    guide: guide ?? state.guide,
    name: name ?? state.name,
    hiddenGroups: hiddenGroups ?? state.hiddenGroups,
    attachGuide: attachGuide ?? state.attachGuide,
    replaceNamed: replaceNamed ?? state.replaceNamed,
    guideCandidate: guideCandidate ?? state.guideCandidate,
    result: result ?? state.result,
    guideResult: guideResult ?? state.guideResult,
    account: clearAccount ? account : (account ?? state.account),
    accountError: clearAccount ? accountError : (accountError ?? state.accountError),
    accountRejected: clearAccount ? (accountRejected ?? false) : (accountRejected ?? state.accountRejected),
    checkingAccount: checkingAccount ?? state.checkingAccount,
  );
}

/// One import page's flow; it goes with the page.
final NotifierProvider<IptvImportFlow, IptvImportFlowState> iptvImportFlowProvider =
    NotifierProvider.autoDispose<IptvImportFlow, IptvImportFlowState>(IptvImportFlow.new);
