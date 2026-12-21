import 'dart:async' show StreamSubscription, Timer, unawaited;

import 'package:flutter/foundation.dart' show immutable;
import 'package:live_iptv/live_iptv.dart' show IptvLibrary, iptvGroupKeyOf;
import 'package:live_storage/live_storage.dart' show StoragePrefs;

import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/modules/iptv/library/iptv_controller.dart' show iptvLibraryProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'iptv_browse_settings.g.dart';

/// The order the channels page lists under: the library's own ranking
/// (pinned, dial number, group), or the alphabet.
enum IptvChannelOrder { defaultOrder, name }

/// What the module's channel lists and zapping show: the four switches the
/// my-tv reference puts in its settings dialog — the dial number, the
/// direction the up and down keys walk, the corner clock — plus the guide's
/// one line about what is on.
///
/// Every field is read where it paints, so a change lands on the next frame
/// without any restart: the reference behaves the same way, and a viewer
/// flipping 换台反转 expects the very next key press to obey it.
@immutable
final class IptvBrowseSettings {
  /// Creates the browse settings.
  const IptvBrowseSettings({
    required this.showChannelNumber,
    required this.reverseChannels,
    required this.showClock,
    required this.showProgrammeLine,
    this.order = IptvChannelOrder.defaultOrder,
    this.embeddedPreview = true,
  });

  /// The reference's defaults: number and clock on, the keys walking
  /// forwards, the programme line under the channel's name.
  static const IptvBrowseSettings standard = IptvBrowseSettings(
    showChannelNumber: true,
    reverseChannels: false,
    showClock: true,
    showProgrammeLine: true,
  );

  /// Whether a channel's dial number rides beside its name.
  final bool showChannelNumber;

  /// Whether the up and down keys swap — 换台反转.
  final bool reverseChannels;

  /// Whether the player draws its corner clock.
  final bool showClock;

  /// The order the channels page lists under.
  final IptvChannelOrder order;

  /// Whether the on-air programme is named under the channel.
  final bool showProgrammeLine;

  /// Whether the channels page embeds the player on a wide window — a picked
  /// channel playing in place instead of pushing the play page. Off, the
  /// page is the list alone and a pick rides the play page's own route.
  final bool embeddedPreview;

  /// A copy with selected switches replaced.
  IptvBrowseSettings copyWith({
    bool? showChannelNumber,
    bool? reverseChannels,
    bool? showClock,
    bool? showProgrammeLine,
    IptvChannelOrder? order,
    bool? embeddedPreview,
  }) => IptvBrowseSettings(
    showChannelNumber: showChannelNumber ?? this.showChannelNumber,
    reverseChannels: reverseChannels ?? this.reverseChannels,
    showClock: showClock ?? this.showClock,
    showProgrammeLine: showProgrammeLine ?? this.showProgrammeLine,
    order: order ?? this.order,
    embeddedPreview: embeddedPreview ?? this.embeddedPreview,
  );

  @override
  bool operator ==(Object other) =>
      other is IptvBrowseSettings &&
      other.showChannelNumber == showChannelNumber &&
      other.reverseChannels == reverseChannels &&
      other.showClock == showClock &&
      other.showProgrammeLine == showProgrammeLine &&
      other.order == order &&
      other.embeddedPreview == embeddedPreview;

  @override
  int get hashCode => Object.hash(showChannelNumber, reverseChannels, showClock, showProgrammeLine, order, embeddedPreview);
}

/// The keys the four switches are kept under.
const String kIptvShowNumberPrefsKey = 'iptv.browse.channelNumber';
const String kIptvReverseChannelsPrefsKey = 'iptv.browse.channelReversal';
const String kIptvShowClockPrefsKey = 'iptv.browse.clock';
const String kIptvShowProgrammePrefsKey = 'iptv.browse.programmeLine';
const String kIptvEmbeddedPreviewPrefsKey = 'iptv.browse.embeddedPreview';

const String kIptvOrderPrefsKey = 'iptv.channel.order';

/// The keys the switches and the order live under, watched so a restored
/// backup's straight writes re-hydrate the switches instead of waiting for
/// the next toggle to stamp the old snapshot back over them (the vod
/// shelf's rule).
final Set<String> _kIptvBrowsePrefsKeys = {
  kIptvShowNumberPrefsKey,
  kIptvReverseChannelsPrefsKey,
  kIptvShowClockPrefsKey,
  kIptvShowProgrammePrefsKey,
  kIptvEmbeddedPreviewPrefsKey,
  kIptvOrderPrefsKey,
};

/// Owns the browse switches, one preference each.
@Riverpod(keepAlive: true, name: 'iptvBrowseSettingsProvider')

final class IptvBrowseSettingsController extends _$IptvBrowseSettingsController {
  StreamSubscription<Set<String>>? _subscription;
  Timer? _reload;

  @override
  IptvBrowseSettings build() {
    _subscription = StoragePrefs.watch().listen(
      (keys) {
        if (keys.intersection(_kIptvBrowsePrefsKeys).isEmpty) return;
        _reload?.cancel();
        _reload = Timer(const Duration(milliseconds: 800), () {
          if (ref.mounted) state = _read();
        });
      },
      onError: (Object _) {
        // A watch stream that dies leaves the switches on their last read;
        // the next toggle writes through either way.
      },
    );
    ref.onDispose(() {
      unawaited(_subscription?.cancel() ?? Future<void>.value());
      _reload?.cancel();
    });
    return _read();
  }

  static IptvBrowseSettings _read() => IptvBrowseSettings(
    showChannelNumber: _flag(kIptvShowNumberPrefsKey, fallback: true),
    reverseChannels: _flag(kIptvReverseChannelsPrefsKey, fallback: false),
    showClock: _flag(kIptvShowClockPrefsKey, fallback: true),
    showProgrammeLine: _flag(kIptvShowProgrammePrefsKey, fallback: true),
    embeddedPreview: _flag(kIptvEmbeddedPreviewPrefsKey, fallback: true),
    order: _order(),
  );

  static IptvChannelOrder _order() {
    try {
      return StoragePrefs.getString(kIptvOrderPrefsKey) == IptvChannelOrder.name.name
          ? IptvChannelOrder.name
          : IptvChannelOrder.defaultOrder;
    } on Object {
      return IptvChannelOrder.defaultOrder;
    }
  }

  static bool _flag(String key, {required bool fallback}) {
    try {
      return StoragePrefs.getBool(key) ?? fallback;
    } on Object {
      return fallback;
    }
  }

  Future<void> _write(String key, bool value) async {
    try {
      await StoragePrefs.setBool(key, value);
    } on Object {
      // A preference; a closed store loses it.
    }
  }

  /// Shows or hides the dial number beside a channel's name.
  Future<void> setShowChannelNumber({required bool value}) async {
    state = state.copyWith(showChannelNumber: value);
    await _write(kIptvShowNumberPrefsKey, value);
  }

  /// Walks the channel list forwards or backwards on the up and down keys.
  Future<void> setReverseChannels({required bool value}) async {
    state = state.copyWith(reverseChannels: value);
    await _write(kIptvReverseChannelsPrefsKey, value);
  }

  /// Draws or clears the player's corner clock.
  Future<void> setShowClock({required bool value}) async {
    state = state.copyWith(showClock: value);
    await _write(kIptvShowClockPrefsKey, value);
  }

  /// Lists the channels under the chosen order — the library's ranking or the
  /// alphabet. The change lands on the next mirror, like every field here.
  Future<void> setOrder({required IptvChannelOrder value}) async {
    if (state.order == value) return;
    state = state.copyWith(order: value);
    try {
      await StoragePrefs.setString(kIptvOrderPrefsKey, value.name);
    } on Object {
      // A preference; a closed store loses it.
    }
  }

  /// Names or stays quiet about the programme on air.
  Future<void> setShowProgrammeLine({required bool value}) async {
    state = state.copyWith(showProgrammeLine: value);
    await _write(kIptvShowProgrammePrefsKey, value);
  }

  /// Embeds the player in the channels page, or hands every pick to the
  /// play page's own route.
  Future<void> setEmbeddedPreview({required bool value}) async {
    state = state.copyWith(embeddedPreview: value);
    await _write(kIptvEmbeddedPreviewPrefsKey, value);
  }

  /// Back to the reference's defaults.
  Future<void> reset() async {
    state = IptvBrowseSettings.standard;
    await _write(kIptvShowNumberPrefsKey, true);
    await _write(kIptvReverseChannelsPrefsKey, false);
    await _write(kIptvShowClockPrefsKey, true);
    await _write(kIptvShowProgrammePrefsKey, true);
    // The preview switch resets with the rest: left unwritten, a stored
    // "off" outlived the reset and came back on the next start.
    await _write(kIptvEmbeddedPreviewPrefsKey, IptvBrowseSettings.standard.embeddedPreview);
    try {
      await StoragePrefs.remove(kIptvOrderPrefsKey);
    } on Object {
      // A preference; a closed store loses it.
    }
  }
}

/// One group as the settings page lists it: its name, how many channels it
/// holds, and whether the module leaves it out of the lists and the zapping.
typedef IptvGroupRow = ({String name, int channels, bool hidden});

/// The library's groups with their hidden flags, so a whole group can be
/// switched off without opening the browser.
///
/// The library owns the fact ([IptvLibrary.setGroupHidden]); this mirrors it
/// and writes through the same seam, which is why un-hiding a group gives
/// back exactly the line-up that was there before.
@Riverpod(keepAlive: true, name: 'iptvGroupsProvider')
final class IptvGroupsController extends _$IptvGroupsController {
  StreamSubscription<Object?>? _changes;

  @override
  List<IptvGroupRow> build() {
    final library = ref.watch(iptvLibraryProvider).value;
    // An import rewrites the facts this panel mirrors — it hides the groups
    // the viewer unchecked, and adds and removes groups with the channels.
    // The library says so on its own stream, the way the channels and the
    // sources mirrors already listen; without it the panel sat on the old
    // rows until a switch of its own rebuilt them.
    if (!identical(_listened, library) || _changes == null) {
      unawaited(_changes?.cancel() ?? Future<void>.value());
      _changes = library?.changes.listen(
        (_) {
          // An event can land between the dispose-time cancel and the
          // subscription actually dropping (the same window the other
          // mirrors guard): writing a closed notifier throws.
          if (!ref.mounted) return;
          final current = ref.read(iptvLibraryProvider).value;
          if (current != null) state = _rows(current);
        },
        onError: (Object _) {
          // A changes stream that dies leaves the group rows on their last
          // read; the next panel rebuild re-arms the subscription.
        },
      );
      _listened = library;
    }
    // Riverpod runs the previous build's onDispose listeners before every
    // rebuild, so the cancel also fires on a rebuild that keeps the same
    // library instance; nulling the field lets the check above re-arm it.
    ref.onDispose(() {
      unawaited(_changes?.cancel() ?? Future<void>.value());
      _changes = null;
    });
    return _rows(library);
  }

  IptvLibrary? _listened;

  static List<IptvGroupRow> _rows(IptvLibrary? library) {
    if (library == null) return const [];
    final counts = <String, int>{};
    for (final channel in library.channels) {
      counts[iptvGroupKeyOf(channel)] = (counts[iptvGroupKeyOf(channel)] ?? 0) + 1;
    }
    return [
      for (final name in library.groupNames)
        (name: name, channels: counts[name] ?? 0, hidden: library.isGroupHidden(name)),
    ];
  }

  /// Switches [name] out of the lists and the zapping, or back into them.
  Future<void> setHidden(String name, {required bool hidden}) async {
    final library = ref.read(iptvLibraryProvider).value;
    if (library == null) return;
    try {
      await library.setGroupHidden(name, hidden: hidden);
    } on Object catch (error, stack) {
      // A store write failing is rare; the row stays as the panel drew it
      // rather than throwing through the gesture — the settings pane fires
      // this unawaited. The failure lands in the log like the favorite and
      // the epg/sources write paths.
      appLog
          .forCategory('iptv.library')
          .error('group visibility toggle threw', fields: {'group': name}, error: error, stackTrace: stack);
      return;
    }
    // The library's own changes callback already repaints the rows; this
    // write is only the fast path for the panel that is still alive.
    if (ref.mounted) state = _rows(library);
  }
}
