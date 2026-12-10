// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'iptv_play_page.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// A one-shot nudge for the inline pane to take its picture back from the
/// floating mini window: the pane keeps its own engine (paused and silenced
/// by the handoff), so returning resumes where it stands instead of opening
/// the stream again from zero.

@ProviderFor(IptvPaneResume)
final iptvPaneResumeProvider = IptvPaneResumeProvider._();

/// A one-shot nudge for the inline pane to take its picture back from the
/// floating mini window: the pane keeps its own engine (paused and silenced
/// by the handoff), so returning resumes where it stands instead of opening
/// the stream again from zero.
final class IptvPaneResumeProvider
    extends $NotifierProvider<IptvPaneResume, int> {
  /// A one-shot nudge for the inline pane to take its picture back from the
  /// floating mini window: the pane keeps its own engine (paused and silenced
  /// by the handoff), so returning resumes where it stands instead of opening
  /// the stream again from zero.
  IptvPaneResumeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'iptvPaneResumeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$iptvPaneResumeHash();

  @$internal
  @override
  IptvPaneResume create() => IptvPaneResume();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$iptvPaneResumeHash() => r'2bf1f6509b2684c37235989b4954193f7ce9e70d';

/// A one-shot nudge for the inline pane to take its picture back from the
/// floating mini window: the pane keeps its own engine (paused and silenced
/// by the handoff), so returning resumes where it stands instead of opening
/// the stream again from zero.

abstract class _$IptvPaneResume extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
