// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_sources.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The imported scripts, kept as one JSON preference.
///
/// Importing validates a script the way lx-music does — a header comment
/// with a name, the runtime judges the rest — and keeps it verbatim. A
/// script whose name already exists is replaced in place, so re-importing an
/// updated version does not leave two.

@ProviderFor(MusicSourcesController)
final musicSourcesProvider = MusicSourcesControllerProvider._();

/// The imported scripts, kept as one JSON preference.
///
/// Importing validates a script the way lx-music does — a header comment
/// with a name, the runtime judges the rest — and keeps it verbatim. A
/// script whose name already exists is replaced in place, so re-importing an
/// updated version does not leave two.
final class MusicSourcesControllerProvider
    extends $NotifierProvider<MusicSourcesController, List<MusicCustomSource>> {
  /// The imported scripts, kept as one JSON preference.
  ///
  /// Importing validates a script the way lx-music does — a header comment
  /// with a name, the runtime judges the rest — and keeps it verbatim. A
  /// script whose name already exists is replaced in place, so re-importing an
  /// updated version does not leave two.
  MusicSourcesControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicSourcesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicSourcesControllerHash();

  @$internal
  @override
  MusicSourcesController create() => MusicSourcesController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<MusicCustomSource> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<MusicCustomSource>>(value),
    );
  }
}

String _$musicSourcesControllerHash() =>
    r'26fd4fcf2c8137a04368010b9061496e91aa0ad4';

/// The imported scripts, kept as one JSON preference.
///
/// Importing validates a script the way lx-music does — a header comment
/// with a name, the runtime judges the rest — and keeps it verbatim. A
/// script whose name already exists is replaced in place, so re-importing an
/// updated version does not leave two.

abstract class _$MusicSourcesController
    extends $Notifier<List<MusicCustomSource>> {
  List<MusicCustomSource> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<List<MusicCustomSource>, List<MusicCustomSource>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<MusicCustomSource>, List<MusicCustomSource>>,
              List<MusicCustomSource>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
