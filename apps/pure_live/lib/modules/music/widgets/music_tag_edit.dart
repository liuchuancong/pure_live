import 'dart:async' show unawaited;
import 'dart:io' show File, Platform;
import 'dart:typed_data' show Uint8List;

import 'package:desen_ui/desen_ui.dart';
import 'package:file_picker/file_picker.dart' show FilePicker, FileType;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_net/live_net.dart' show ClientProfile, LiveRequest;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/providers/network/network/network_providers.dart' show networkFactoryProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/layouts/tv/tv_input_field.dart';
import 'package:pure_live/modules/music/library/local/music_local.dart' show musicLocalProvider;
import 'package:pure_live/modules/music/library/tags/music_tag_writer.dart';
import 'package:pure_live/modules/music/sources/models/music_source_match.dart' show findSameSong;
import 'package:pure_live/modules/music/sources/registry/music_source.dart' show musicSourceListProvider;
import 'package:pure_live/shared/utils/utils.dart' show avatarInitials;
import 'package:pure_live/shared/widgets/app_panel.dart';

/// Edits a local song's tags in place — the reference's 编辑歌曲标签.
///
/// The editor is a panel, the smart list's own editor's shape: four fields,
/// a cover with three verbs and a lyric box never fit a dialog's fixed
/// width, and the panel's actions stay in sight under any keyboard. It
/// reads the file's current tags first, and only the parts the viewer
/// actually changed are written back; a saved edit rescans the local
/// library so the row follows the file.
Future<void> showEditTrackTagsPanel(BuildContext context, WidgetRef ref, audio.MusicTrack track) async {
  // Captured before the panel: the caller may be gone when it closes, and
  // a disposed WidgetRef cannot be asked again — the rescan must still run.
  final local = ref.read(musicLocalProvider.notifier);
  final saved = await showAppPanel<bool>(
    context: context,
    builder: (_) => _EditTagsPanel(track: track),
  );
  if (saved != true) return;
  unawaited(local.rescan());
  if (!context.mounted) return;
  showDsToast(context: context, title: context.t.music.tagEditSaved, status: DsStatus.success);
}

final class _EditTagsPanel extends ConsumerStatefulWidget {
  const _EditTagsPanel({required this.track});

  final audio.MusicTrack track;

  @override
  ConsumerState<_EditTagsPanel> createState() => _EditTagsPanelState();
}

final class _EditTagsPanelState extends ConsumerState<_EditTagsPanel> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _singer = TextEditingController();
  final TextEditingController _album = TextEditingController();
  final TextEditingController _lyric = TextEditingController();

  String _fileName = '';
  String _initialName = '';
  String _initialSinger = '';
  String _initialAlbum = '';
  String _initialLyric = '';

  /// The file's own cover, kept so 移除图片 can address it.
  Uint8List? _filePicture;

  /// The cover the viewer picked or matched; it outranks the file's own.
  Uint8List? _newPicture;

  /// Whether the embedded cover should go away.
  bool _removedPicture = false;

  bool _loading = true;
  bool _failed = false;
  bool _saving = false;
  bool _matchingLyric = false;
  bool _matchingPicture = false;

  @override
  void initState() {
    super.initState();
    for (final controller in [_name, _lyric]) {
      controller.addListener(_onFieldChanged);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load());
    });
  }

  @override
  void dispose() {
    for (final controller in [_name, _lyric]) {
      controller.removeListener(_onFieldChanged);
    }
    _name.dispose();
    _singer.dispose();
    _album.dispose();
    _lyric.dispose();
    super.dispose();
  }

  /// The save button guards on a non-blank name and the lyric row on a
  /// non-empty box; both live on typed text, so edits re-render the actions.
  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    final path = widget.track.localPath;
    if (path == null) {
      setState(() {
        _loading = false;
        _failed = true;
      });
      return;
    }
    try {
      final tag = await const audio.AudioTagReader().read(File(path));
      if (!mounted) return;
      _fileName = path.split(Platform.pathSeparator).last;
      final dot = _fileName.lastIndexOf('.');
      if (dot > 0) _fileName = _fileName.substring(0, dot);
      _initialName = tag.title ?? '';
      _initialSinger = tag.artist ?? '';
      _initialAlbum = tag.album ?? '';
      _initialLyric = tag.lyric ?? '';
      _filePicture = tag.picture?.bytes;
      _name.text = _initialName.isEmpty ? widget.track.title : _initialName;
      _singer.text = _initialSinger.isEmpty ? widget.track.artist : _initialSinger;
      _album.text = _initialAlbum.isEmpty ? widget.track.album : _initialAlbum;
      _lyric.text = _initialLyric;
      setState(() => _loading = false);
    } on Object {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  /// The reference's 从文件名解析: strip the extension, split on the first
  /// dash, trim both halves — everything past the first dash stays with the
  /// right half (a third segment is part of the name it follows, not data
  /// to drop).
  void _parseName({required bool nameFirst}) {
    final parts = _fileName.split('-');
    final first = parts.first.trim();
    final second = parts.length > 1 ? parts.sublist(1).join('-').trim() : '';
    if (nameFirst) {
      _name.text = first;
      if (second.isNotEmpty) _singer.text = second;
    } else {
      _singer.text = first;
      if (second.isNotEmpty) _name.text = second;
    }
    setState(() {});
  }

  Future<void> _pickPicture() async {
    final t = context.t;
    try {
      final picked = await FilePicker.pickFile(dialogTitle: t.music.tagEditSelectPic, type: FileType.image);
      final path = picked?.path;
      if (path == null || !mounted) return;
      final bytes = await File(path).readAsBytes();
      if (!mounted) return;
      setState(() {
        _newPicture = bytes;
        _removedPicture = false;
      });
    } on Object {
      if (!mounted) return;
      showDsToast(context: context, title: t.music.tagEditSelectPicFailed, status: DsStatus.danger);
    }
  }

  /// Searches the platforms for the same song — the reference's online match
  /// walks the same first-hit chain its 换源 does.
  Future<(audio.MusicTrack, audio.MusicSource)?> _findOnline() async {
    final query = '${_name.text.trim()} ${_singer.text.trim()}';
    for (final source in ref.read(musicSourceListProvider)) {
      try {
        final page = await source.search(query, pageSize: 10);
        final match = findSameSong(widget.track, page.items);
        if (match != null) return (match, source);
      } on Object {
        continue;
      }
    }
    return null;
  }

  Future<void> _matchLyric() async {
    if (_matchingLyric) return;
    setState(() => _matchingLyric = true);
    final t = context.t;
    try {
      final found = await _findOnline();
      final payload = found == null ? null : await found.$2.resolveLyric(found.$1);
      final translation = payload?.translation?.trim() ?? '';
      if (payload == null || payload.lyric.trim().isEmpty) throw StateError('no lyric');
      if (!mounted) return;
      setState(() => _lyric.text = [payload.lyric, if (translation.isNotEmpty) translation].join('\n'));
      showDsToast(context: context, title: t.music.tagEditMatchLyricDone, status: DsStatus.success);
    } on Object {
      if (!mounted) return;
      showDsToast(context: context, title: t.music.tagEditMatchLyricFailed, status: DsStatus.warning);
    } finally {
      if (mounted) setState(() => _matchingLyric = false);
    }
  }

  Future<void> _matchPicture() async {
    if (_matchingPicture) return;
    setState(() => _matchingPicture = true);
    final t = context.t;
    try {
      final found = await _findOnline();
      // The lookup is a network round-trip; past a closed panel the element
      // is gone and ref would throw before the guarded tail ever runs.
      if (!mounted) return;
      final cover = found?.$1.coverUri;
      if (cover == null) throw StateError('no cover');
      final http = ref.read(networkFactoryProvider).create(profile: ClientProfile.media);
      final response = await http.send(LiveRequest.get(cover, timeout: const Duration(seconds: 10)));
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) throw StateError('cover download failed');
      if (!mounted) return;
      setState(() {
        _newPicture = response.bodyBytes;
        _removedPicture = false;
      });
      showDsToast(context: context, title: t.music.tagEditMatchPicDone, status: DsStatus.success);
    } on Object {
      if (!mounted) return;
      showDsToast(context: context, title: t.music.tagEditMatchPicFailed, status: DsStatus.warning);
    } finally {
      if (mounted) setState(() => _matchingPicture = false);
    }
  }

  Future<void> _save() async {
    final path = widget.track.localPath;
    if (_saving || _loading || _failed || path == null) return;
    setState(() => _saving = true);
    final t = context.t;
    try {
      final picture = _newPicture ?? (_removedPicture ? Uint8List(0) : null);
      await writeAudioTags(
        path,
        MusicTagWrite(
          title: _name.text.trim() == _initialName ? null : _name.text.trim(),
          artist: _singer.text.trim() == _initialSinger ? null : _singer.text.trim(),
          album: _album.text.trim() == _initialAlbum ? null : _album.text.trim(),
          lyric: _lyric.text == _initialLyric ? null : _lyric.text,
          picture: picture,
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on Object catch (failure) {
      if (!mounted) return;
      setState(() => _saving = false);
      // Formats without a writer refuse up front; everything else is a real
      // failure worth its message.
      if (failure is UnsupportedError) {
        showDsToast(context: context, title: t.music.tagEditUnsupportedFormat, status: DsStatus.warning);
      } else {
        showDsToast(
          context: context,
          title: t.music.tagEditFailed(error: '$failure'),
          status: DsStatus.danger,
        );
      }
    }
  }

  Widget _field(String label, Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: DsSpace.s8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DsSpace.s4,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: DsTheme.of(context).typography.caption.copyWith(color: DsTheme.colorsOf(context).textSubtle),
          ),
        ),
        if (child is DsTextField) Semantics(label: label, child: child) else child,
        // A TvInputField names itself through its own `semanticLabel`; the
        // wrapper's label is there for a bare field the caller handed in.
      ],
    ),
  );

  /// The artist and the album share a line when the panel has the room for
  /// two names — a desktop's side panel and a tablet's sheet do, a narrow
  /// phone's does not — and the lines they save go to the lyric box.
  Widget _credits(BuildContext context) {
    final t = context.t;
    final singer = _field(
      t.music.tagEditSinger,
      TvInputField(
        controller: _singer,
        clearable: true,
        maxLength: 150,
        placeholder: t.music.tagEditSinger,
        semanticLabel: t.music.tagEditSinger,
      ),
    );
    final album = _field(
      t.music.tagEditAlbum,
      TvInputField(
        controller: _album,
        clearable: true,
        maxLength: 150,
        placeholder: t.music.tagEditAlbum,
        semanticLabel: t.music.tagEditAlbum,
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 340) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [singer, album]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: DsSpace.s12,
          children: [
            Expanded(child: singer),
            Expanded(child: album),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = DsTheme.of(context);
    final colors = DsTheme.colorsOf(context);
    final picture = _newPicture ?? (_removedPicture ? null : _filePicture);
    // The reading and the failed read keep the room an open form takes, so
    // the panel does not jump from a sliver to its height when the tags land.
    final waiting = SizedBox(
      height: kAppPanelContentFloor,
      child: Center(
        child: _loading
            ? const DsSpinner()
            : Column(
                mainAxisSize: MainAxisSize.min,
                spacing: DsSpace.s8,
                children: [
                  Text(t.music.tagEditReadFailed, style: theme.typography.body.copyWith(color: colors.textMuted)),
                  DsButton(
                    variant: DsButtonVariant.secondary,
                    size: DsSize.sm,
                    onPressed: () => unawaited(_load()),
                    child: Text(t.common.retry),
                  ),
                ],
              ),
      ),
    );
    return AppPanel(
      title: Text(t.music.tagEditTitle),
      semanticLabel: t.music.tagEditTitle,
      footer: Row(
        spacing: DsSpace.s8,
        children: [
          Expanded(
            child: DsButton(
              variant: DsButtonVariant.secondary,
              onPressed: _saving ? null : () => Navigator.of(context).pop(),
              child: Text(t.common.cancel),
            ),
          ),
          Expanded(
            child: DsButton(
              onPressed: _saving || _loading || _failed || _name.text.trim().isEmpty ? null : () => unawaited(_save()),
              child: Text(t.music.tagEditConfirm),
            ),
          ),
        ],
      ),
      child: _loading || _failed
          ? waiting
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _field(
                  t.music.tagEditFileName,
                  // The file's own name, not the whole road to it: the
                  // panel's width would ellipsis a long path's tail — the
                  // very part this field exists to show.
                  Text(
                    widget.track.localPath?.split(Platform.pathSeparator).last ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.caption.copyWith(color: colors.textSubtle),
                  ),
                ),
                _field(
                  t.music.tagEditName,
                  TvInputField(
                    controller: _name,
                    clearable: true,
                    maxLength: 150,
                    placeholder: t.music.tagEditName,
                    semanticLabel: t.music.tagEditName,
                  ),
                ),
                _field(
                  t.music.tagEditParseName,
                  Wrap(
                    spacing: DsSpace.s8,
                    runSpacing: DsSpace.s8,
                    children: [
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: _fileName.isEmpty ? null : () => _parseName(nameFirst: true),
                        child: Text(t.music.tagParseNameSinger),
                      ),
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: _fileName.isEmpty ? null : () => _parseName(nameFirst: false),
                        child: Text(t.music.tagParseSingerName),
                      ),
                    ],
                  ),
                ),
                _credits(context),
                _field(
                  t.music.tagEditPic,
                  Wrap(
                    spacing: DsSpace.s8,
                    runSpacing: DsSpace.s8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      DsAvatar(
                        initials: avatarInitials(widget.track.title),
                        image: picture == null ? null : MemoryImage(picture),
                        size: DsSize.md,
                        semanticLabel: t.music.tagEditPic,
                      ),
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        leading: _matchingPicture ? const DsSpinner() : null,
                        onPressed: _matchingPicture ? null : () => unawaited(_matchPicture()),
                        child: Text(t.music.tagEditMatchOnline),
                      ),
                      DsButton(
                        variant: DsButtonVariant.secondary,
                        size: DsSize.sm,
                        onPressed: () => unawaited(_pickPicture()),
                        child: Text(t.music.tagEditSelectPic),
                      ),
                      if (picture != null)
                        DsButton(
                          variant: DsButtonVariant.secondary,
                          size: DsSize.sm,
                          // Two verbs share one slot: over a matched or picked
                          // replacement the tap undoes that choice and the
                          // file's own cover shows again; only a tap over the
                          // file's own picture means the embedded cover goes.
                          // Collapsing both into one removal would wipe the
                          // original cover the moment the viewer regrets a
                          // match — a write the file cannot undo.
                          onPressed: () => setState(() {
                            if (_newPicture != null) {
                              _newPicture = null;
                            } else {
                              _removedPicture = true;
                            }
                          }),
                          child: Text(_newPicture != null ? t.music.tagEditUndoPic : t.music.tagEditRemovePic),
                        ),
                    ],
                  ),
                ),
                _field(
                  t.music.tagEditLyric,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: DsSpace.s4,
                    children: [
                      // The `_field` labelling only reaches a bare field;
                      // inside its button Column the lyric box names itself,
                      // or a reader lands on a nameless field.
                      //
                      // The panel is taller than a dialog ever was, and the
                      // box takes the room: a lyric reads whole lines at
                      // once, where four of them showed before.
                      TvInputField(controller: _lyric, minLines: 6, maxLines: 14, semanticLabel: t.music.tagEditLyric),
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: DsSpace.s8,
                        runSpacing: DsSpace.s8,
                        children: [
                          DsButton(
                            variant: DsButtonVariant.secondary,
                            size: DsSize.sm,
                            leading: _matchingLyric ? const DsSpinner() : null,
                            onPressed: _matchingLyric ? null : () => unawaited(_matchLyric()),
                            child: Text(t.music.tagEditMatchOnline),
                          ),
                          DsButton(
                            variant: DsButtonVariant.secondary,
                            size: DsSize.sm,
                            onPressed: _lyric.text.isEmpty ? null : () => setState(_lyric.clear),
                            child: Text(t.music.tagEditClearLyric),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
