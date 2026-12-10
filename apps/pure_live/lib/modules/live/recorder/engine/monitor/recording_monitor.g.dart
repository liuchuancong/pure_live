// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recording_monitor.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The monitor (one per process; the primary window's root holds it).

@ProviderFor(recordingLiveMonitor)
final recordingLiveMonitorProvider = RecordingLiveMonitorProvider._();

/// The monitor (one per process; the primary window's root holds it).

final class RecordingLiveMonitorProvider
    extends
        $FunctionalProvider<
          RecordingLiveMonitor,
          RecordingLiveMonitor,
          RecordingLiveMonitor
        >
    with $Provider<RecordingLiveMonitor> {
  /// The monitor (one per process; the primary window's root holds it).
  RecordingLiveMonitorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recordingLiveMonitorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recordingLiveMonitorHash();

  @$internal
  @override
  $ProviderElement<RecordingLiveMonitor> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RecordingLiveMonitor create(Ref ref) {
    return recordingLiveMonitor(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RecordingLiveMonitor value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RecordingLiveMonitor>(value),
    );
  }
}

String _$recordingLiveMonitorHash() =>
    r'1acacc45dd62caf5ca1583ab00c2f0b7ef11adda';
