// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'danmaku_save_formats.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Which formats a saved danmaku set is written in.
///
/// One choice serves every surface that saves danmaku — a live recording's
/// chat file and a downloaded video's sidecar — because they save the same
/// thing. XML is the default and is never the only possible state: turning the
/// last format off leaves XML on, so a save always writes something.

@ProviderFor(DanmakuSaveFormatsController)
final danmakuSaveFormatsProvider = DanmakuSaveFormatsControllerProvider._();

/// Which formats a saved danmaku set is written in.
///
/// One choice serves every surface that saves danmaku — a live recording's
/// chat file and a downloaded video's sidecar — because they save the same
/// thing. XML is the default and is never the only possible state: turning the
/// last format off leaves XML on, so a save always writes something.
final class DanmakuSaveFormatsControllerProvider
    extends
        $NotifierProvider<DanmakuSaveFormatsController, Set<DanmakuFormat>> {
  /// Which formats a saved danmaku set is written in.
  ///
  /// One choice serves every surface that saves danmaku — a live recording's
  /// chat file and a downloaded video's sidecar — because they save the same
  /// thing. XML is the default and is never the only possible state: turning the
  /// last format off leaves XML on, so a save always writes something.
  DanmakuSaveFormatsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danmakuSaveFormatsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danmakuSaveFormatsControllerHash();

  @$internal
  @override
  DanmakuSaveFormatsController create() => DanmakuSaveFormatsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<DanmakuFormat> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<DanmakuFormat>>(value),
    );
  }
}

String _$danmakuSaveFormatsControllerHash() =>
    r'32783f2bca34caf944a8015dde32e8768bb981e0';

/// Which formats a saved danmaku set is written in.
///
/// One choice serves every surface that saves danmaku — a live recording's
/// chat file and a downloaded video's sidecar — because they save the same
/// thing. XML is the default and is never the only possible state: turning the
/// last format off leaves XML on, so a save always writes something.

abstract class _$DanmakuSaveFormatsController
    extends $Notifier<Set<DanmakuFormat>> {
  Set<DanmakuFormat> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<DanmakuFormat>, Set<DanmakuFormat>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<DanmakuFormat>, Set<DanmakuFormat>>,
              Set<DanmakuFormat>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
