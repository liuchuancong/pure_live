import 'dart:async' show unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'music_source_prefs.g.dart';

/// The module's built-in platforms, in their shipped order — the order the
/// source list keeps until the viewer rearranges it.
const List<String> kMusicBuiltinSourceIds = <String>['kw', 'kg', 'tx', 'wy', 'mg', 'bilibili'];

/// The key the platform order is kept under.
const String kMusicSourcesOrderKey = 'music.sources.order';

/// The key the switched-off platform ids are kept under.
const String kMusicSourcesDisabledKey = 'music.sources.disabled';

/// The viewer's source management: which built-in platforms answer and in
/// what order they try.
///
/// Config, not runtime: the choices survive a restart, and the registry is
/// the only reader — every consumer of the source list (search, discover,
/// the lyric walk, the 换源 walk) inherits them from there.
final class MusicSourcePrefs {
  /// Creates the state.
  const MusicSourcePrefs({required this.order, required this.disabled});

  /// Reads the prefs from storage, mending whatever it finds: unknown ids
  /// leave, missing ids go to the tail in shipped order, and an empty
  /// record starts from the shipped one.
  factory MusicSourcePrefs.read() {
    final disabledRaw = StoragePrefs.getString(kMusicSourcesDisabledKey);
    final disabled = <String>{if (disabledRaw case final String raw) ..._decodeList(raw)};
    final orderRaw = StoragePrefs.getString(kMusicSourcesOrderKey);
    final stored = orderRaw == null ? const <String>[] : _decodeList(orderRaw);
    final order = <String>[
      ...stored.where(kMusicBuiltinSourceIds.contains),
      ...kMusicBuiltinSourceIds.where((id) => !stored.contains(id)),
    ];
    return MusicSourcePrefs(order: order, disabled: disabled);
  }

  /// Every platform id in try order — the disabled ones included, so the
  /// settings pane can list the full set and remember each one's place.
  final List<String> order;

  /// The ids switched off.
  final Set<String> disabled;

  static List<String> _decodeList(String raw) {
    try {
      final json = jsonDecode(raw);
      return <String>[
        if (json is List)
          for (final entry in json)
            if (entry is String) entry,
      ];
    } on Object {
      // A preference; a closed store loses it.
      return const <String>[];
    }
  }
}

/// The source-management controller: turns the viewer's switches and drags
/// into persisted state.
@Riverpod(keepAlive: true, name: 'musicSourcePrefsProvider')
final class MusicSourcePrefsController extends _$MusicSourcePrefsController {
  @override
  MusicSourcePrefs build() => MusicSourcePrefs.read();

  /// Turns [id] on or off. The last platform answering cannot be switched
  /// off — a module that could search nothing would only read as broken —
  /// so the call refuses and says so; the pane words the refusal.
  bool setEnabled(String id, {required bool enabled}) {
    final next = state.disabled.toSet();
    if (enabled) {
      next.remove(id);
    } else {
      if (state.order.length - state.disabled.length <= 1) return false;
      next.add(id);
    }
    state = MusicSourcePrefs(order: state.order, disabled: next);
    unawaited(_persist());
    return true;
  }

  /// Moves the platform at [from] to [to], both counted after the move —
  /// the shared reorderable list's own contract.
  void move(int from, int to) {
    final order = [...state.order];
    if (from < 0 || from >= order.length) return;
    final id = order.removeAt(from);
    order.insert(to.clamp(0, order.length), id);
    state = MusicSourcePrefs(order: order, disabled: state.disabled);
    unawaited(_persist());
  }

  Future<void> _persist() async {
    try {
      await StoragePrefs.setString(kMusicSourcesOrderKey, jsonEncode(state.order));
      await StoragePrefs.setString(kMusicSourcesDisabledKey, jsonEncode([...state.disabled]));
    } on Object {
      // A preference; a closed store loses it.
    }
  }
}
