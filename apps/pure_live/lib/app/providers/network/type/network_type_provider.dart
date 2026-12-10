import 'dart:async' show StreamSubscription, unawaited;

import 'package:live_device/live_device.dart'
    show
        NetworkConnectivity,
        NetworkConnectivityException,
        NetworkConnectivityService,
        NetworkInterface,
        PlatformNetworkConnectivityService;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'network_type_provider.g.dart';

/// What the active network interfaces report, plus whether this platform can
/// ever identify a cellular link.
typedef NetworkTypeState = ({bool ready, bool reportsCellular, Set<NetworkInterface> interfaces, String error});

/// Whether the latest reading names a cellular interface. This follows the
/// reference's set semantics: a VPN over cellular, or Wi-Fi and cellular
/// both present, still counts as cellular.
extension NetworkTypeStateX on NetworkTypeState {
  bool get usesCellular => interfaces.contains(NetworkInterface.cellular);
}

const NetworkTypeState _initial = (ready: false, reportsCellular: false, interfaces: <NetworkInterface>{}, error: '');

/// Whether [state] names a usable connection.
///
/// Only the exclusive "nothing is connected" report is offline; a platform
/// that cannot answer yet, or reports no interfaces at all, is taken as
/// online so a missing backend never blocks playback on its own. The rule is
/// [NetworkConnectivity.isOnline]'s, restated because the state carries more
/// than the reading.
bool isOnlineReading(NetworkTypeState state) {
  if (!state.ready) return true;
  final interfaces = state.interfaces;
  return !(interfaces.length == 1 && interfaces.contains(NetworkInterface.none));
}

/// Whether the last reading says the device has a usable connection.
@Riverpod(keepAlive: true)
bool isOnline(Ref ref) => isOnlineReading(ref.watch(networkTypeProvider));

/// Keeps a live reading of the device's network interfaces for the quality
/// policy and the settings capability gate.
///
/// All platform work stays in live_device; this controller only remembers the
/// latest normalized reading. The reference asks the same question when a
/// room opens: is the device on a cellular interface right now?
@Riverpod(keepAlive: true, name: 'networkTypeProvider')
final class NetworkTypeController extends _$NetworkTypeController {
  static const NetworkConnectivityService _service = PlatformNetworkConnectivityService();

  StreamSubscription<NetworkConnectivity>? _watch;
  bool _started = false;

  @override
  NetworkTypeState build() {
    ref.onDispose(() {
      unawaited(_watch?.cancel());
      _watch = null;
    });
    return _initial;
  }

  /// Reads capabilities and the current interfaces once, then follows
  /// changes while the window lives. Called from the app root after the
  /// first frame; a second call is free.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    try {
      final capabilities = await _service.getCapabilities();
      if (!ref.mounted) return;
      state = (ready: true, reportsCellular: capabilities.reportsCellular, interfaces: state.interfaces, error: '');
      if (!capabilities.canRead) return;
      final reading = await _service.read();
      if (!ref.mounted) return;
      state = (ready: true, reportsCellular: capabilities.reportsCellular, interfaces: reading.interfaces, error: '');
      if (capabilities.canObserve) _listen(capabilities.reportsCellular);
    } on NetworkConnectivityException catch (error) {
      if (!ref.mounted) return;
      state = (ready: true, reportsCellular: state.reportsCellular, interfaces: state.interfaces, error: error.message);
    } on Object catch (error) {
      if (!ref.mounted) return;
      state = (ready: true, reportsCellular: state.reportsCellular, interfaces: state.interfaces, error: '$error');
    }
  }

  void _listen(bool reportsCellular) {
    try {
      _watch = _service.watch().listen(
        (reading) {
          if (!ref.mounted) return;
          state = (ready: true, reportsCellular: reportsCellular, interfaces: reading.interfaces, error: '');
        },
        onError: (Object _) {
          // A missed change leaves the last reading; the next explicit read
          // can recover.
        },
      );
    } on Object {
      // Observation is optional; the one-shot reading still works.
    }
  }
}
