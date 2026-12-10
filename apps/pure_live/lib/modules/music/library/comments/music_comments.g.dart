// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_comments.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// One song's comments, hot first, then the newest — the reference's two
/// comment tabs.
///
/// Requests are generation-guarded: a tab switch or a new song makes the
/// previous answer drain without writing, so a slow page cannot land in the
/// wrong tab.

@ProviderFor(MusicCommentsController)
final musicCommentsProvider = MusicCommentsControllerProvider._();

/// One song's comments, hot first, then the newest — the reference's two
/// comment tabs.
///
/// Requests are generation-guarded: a tab switch or a new song makes the
/// previous answer drain without writing, so a slow page cannot land in the
/// wrong tab.
final class MusicCommentsControllerProvider
    extends $NotifierProvider<MusicCommentsController, MusicCommentsState> {
  /// One song's comments, hot first, then the newest — the reference's two
  /// comment tabs.
  ///
  /// Requests are generation-guarded: a tab switch or a new song makes the
  /// previous answer drain without writing, so a slow page cannot land in the
  /// wrong tab.
  MusicCommentsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'musicCommentsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$musicCommentsControllerHash();

  @$internal
  @override
  MusicCommentsController create() => MusicCommentsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MusicCommentsState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MusicCommentsState>(value),
    );
  }
}

String _$musicCommentsControllerHash() =>
    r'4fc47ea502abbd57bc0ca5b3892537d1f6371e07';

/// One song's comments, hot first, then the newest — the reference's two
/// comment tabs.
///
/// Requests are generation-guarded: a tab switch or a new song makes the
/// previous answer drain without writing, so a slow page cannot land in the
/// wrong tab.

abstract class _$MusicCommentsController extends $Notifier<MusicCommentsState> {
  MusicCommentsState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MusicCommentsState, MusicCommentsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MusicCommentsState, MusicCommentsState>,
              MusicCommentsState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
