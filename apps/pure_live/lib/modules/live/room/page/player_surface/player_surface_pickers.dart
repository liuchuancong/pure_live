part of 'player_surface.dart';

// State members hosted by an extension: the receiver is the State, so
// its protected setState is safe to call here.
// ignore_for_file: invalid_use_of_protected_member

final class _StreamPickerRow extends ConsumerWidget {
  const _StreamPickerRow({
    required this.room,
    required this.open,
    required this.anchors,
    required this.catalogues,
    required this.spec,
    required this.onToggle,
  });

  final RoomState room;

  /// The catalogue currently open, if any.
  final _Picker? open;

  /// Each picker's box: the card opens over the button that raised it.
  final Map<_Picker, GlobalKey> anchors;

  /// Which catalogues this strip carries; the phone dock keeps fit alone
  /// (quality and line live in its More sheet).
  final RoomBarCatalogues catalogues;

  /// The dock measurements for this shape.
  final RoomDockSpec spec;

  final ValueChanged<_Picker> onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final lines = room.lines;
    final lineIndex = room.lineIndex.clamp(0, lines.isEmpty ? 0 : lines.length - 1);
    final line = lines.isEmpty ? null : lines[lineIndex];
    final quality = room.quality ?? (room.qualities.isEmpty ? null : room.qualities.first);
    final fit = ref.watch(playbackSettingsProvider).fit;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        if (catalogues.hasQuality && quality != null)
          _button(picker: _Picker.quality, label: quality.displayLabel, semanticLabel: t.room.quality),
        if (catalogues.hasLine && line != null)
          _button(picker: _Picker.line, label: _lineShortLabel(t, line, lineIndex), semanticLabel: t.player.line),
        if (catalogues.hasFit)
          _button(picker: _Picker.fit, label: fitLabels(t)[fit.index], semanticLabel: t.settings.fit),
      ],
    );
  }

  /// One picker: always the current choice's words and the chevron that
  /// points the way the card opens — up, over the dock.
  Widget _button({required _Picker picker, required String label, required String semanticLabel}) {
    final isOpen = open == picker;
    return KeyedSubtree(
      key: anchors[picker],
      child: RoomDockPickerButton(
        label: label,
        open: isOpen,
        semanticLabel: semanticLabel,
        spec: spec,
        onPressed: () => onToggle(picker),
      ),
    );
  }
}

/// The catalogues the control bar offers: the stream's quality and the line
/// behind it. The picture's fit is the page's menu row, not a catalogue.
enum _Picker { quality, line, fit }

/// The line's words on the strip: the platform's own label when it reads as
/// one, the position otherwise. Bilibili labels a line
/// `host|protocol|format|codec`, which never belongs on a button.
String _lineShortLabel(Translations t, LivePlayLine line, int index) {
  final own = (line.lineLabel ?? '').trim();
  if (own.isEmpty || own.contains('|') || own.length > 14) return t.player.lineNumber(n: index + 1);
  return own;
}

/// What a line is, under its name in the panel: the container and the codec,
/// the two facts a viewer compares lines by.
String? _lineDetail(LivePlayLine line) {
  final format = switch (line.format) {
    LiveStreamFormat.mpegts => 'MPEG-TS',
    LiveStreamFormat.webrtc => 'WebRTC',
    _ => line.format.name.toUpperCase(),
  };
  final codec = switch (line.codec) {
    LiveStreamCodec.avc => 'H.264',
    LiveStreamCodec.hevc => 'H.265',
    LiveStreamCodec.av1 => 'AV1',
    LiveStreamCodec.vp9 => 'VP9',
    LiveStreamCodec.unknown || null => '',
  };
  return codec.isEmpty ? format : '$format · $codec';
}

extension _PlayerSurfaceStreamPickers on _PlayerSurfaceState {
  /// The picker machinery behind the control bar's stream chips: which

  void _showPicker(_Picker picker) {
    if (_openPicker == picker) return;
    // One panel at a time — the same rule _toggleDanmakuSettings keeps in the
    // other direction. The settings layer's barrier buries the picker card,
    // and both layers autofocus the shared panel focus node, so a pointer
    // lock is no guard on the keyboard/TV path.
    _closeDanmakuSettings();
    _pickerUnanchored = false;
    final wasClosed = _openPicker == null;
    setState(() => _openPicker = picker);
    if (wasClosed) _setPanelOpen(true);
  }

  /// The visible button a catalogue opens from: quality and line have no
  /// button of their own on a narrow strip, so their card opens over fit.
  GlobalKey _pickerAnchor(_Picker picker) {
    final own = _pickerAnchors[picker]!;
    if (own.currentContext != null) {
      _pickerUnanchored = false;
      return own;
    }
    final fit = _pickerAnchors[_Picker.fit]!;
    if (fit.currentContext != null) return fit;
    // No anchor is mounted: the strip that owned the buttons went away while
    // the card was open (the window shrank past `catalogues`, or the controls
    // faded). The host would re-measure forever behind the layer's invisible
    // full-surface tap barrier, so the card closes itself instead — the panel
    // never outlives the buttons that raised it.
    if (!_pickerUnanchored) {
      _pickerUnanchored = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _openPicker != null) _hidePicker();
      });
    }
    return own;
  }

  void _hidePicker() {
    if (_openPicker == null) return;
    setState(() => _openPicker = null);
    _setPanelOpen(false);
  }

  void _togglePicker(_Picker picker) {
    _wake();
    if (_openPicker == picker) {
      _hidePicker();
    } else {
      _showPicker(picker);
    }
  }

  /// The open picker's catalogue.
  Widget _pickerPanel(Translations t, _Picker picker) {
    final room = ref.watch(roomProvider);
    final controller = ref.read(roomProvider.notifier);
    switch (picker) {
      case _Picker.quality:
        final current = room.quality ?? (room.qualities.isEmpty ? null : room.qualities.first);
        return PlayerOverlayPanel(
          title: t.room.quality,
          width: _panelWidth(picker),
          children: [
            for (final option in room.qualities)
              PlayerPanelOption(
                label: option.displayLabel,
                selected: option == current,
                onPressed: () {
                  _hidePicker();
                  unawaited(controller.selectQuality(option));
                },
              ),
          ],
        );
      case _Picker.line:
        return PlayerOverlayPanel(
          title: t.player.line,
          width: _panelWidth(picker),
          children: [
            for (final (index, option) in room.lines.indexed)
              PlayerPanelOption(
                label: _lineShortLabel(t, option, index),
                detail: _lineDetail(option),
                selected: index == room.lineIndex,
                onPressed: () {
                  _hidePicker();
                  unawaited(controller.selectLine(index));
                },
              ),
          ],
        );
      case _Picker.fit:
        final current = ref.read(playbackSettingsProvider).fit;
        final labels = fitLabels(t);
        return PlayerOverlayPanel(
          title: t.settings.fit,
          width: _panelWidth(picker),
          children: [
            for (final option in PlaybackFit.values)
              PlayerPanelOption(
                label: labels[option.index],
                selected: option == current,
                onPressed: () {
                  _hidePicker();
                  unawaited(ref.read(playbackSettingsProvider.notifier).setFit(option));
                },
              ),
          ],
        );
    }
  }
}

/// The width each catalogue asks for; the host centres the card on its
/// picker with this measure.
double _panelWidth(_Picker picker) => switch (picker) {
  _Picker.quality => 200,
  _Picker.line => 240,
  _Picker.fit => 180,
};
