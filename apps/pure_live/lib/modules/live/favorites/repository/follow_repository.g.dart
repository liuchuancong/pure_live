// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'follow_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The follows repository (one namespace, one process).

@ProviderFor(followRepository)
final followRepositoryProvider = FollowRepositoryProvider._();

/// The follows repository (one namespace, one process).

final class FollowRepositoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<FollowRepository>,
          FollowRepository,
          FutureOr<FollowRepository>
        >
    with $FutureModifier<FollowRepository>, $FutureProvider<FollowRepository> {
  /// The follows repository (one namespace, one process).
  FollowRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'followRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$followRepositoryHash();

  @$internal
  @override
  $FutureProviderElement<FollowRepository> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FollowRepository> create(Ref ref) {
    return followRepository(ref);
  }
}

String _$followRepositoryHash() => r'f1ac54f001ff5da14474148c68073698a29a2cf4';

/// Mirrors the follows repository into the widget tree: it lists once the
/// repository opens and follows its watch stream, so every change from any
/// surface (the page, a room's follow button) lands at once — including a
/// change another window committed.

@ProviderFor(FollowsController)
final followsProvider = FollowsControllerProvider._();

/// Mirrors the follows repository into the widget tree: it lists once the
/// repository opens and follows its watch stream, so every change from any
/// surface (the page, a room's follow button) lands at once — including a
/// change another window committed.
final class FollowsControllerProvider
    extends $NotifierProvider<FollowsController, FollowsState> {
  /// Mirrors the follows repository into the widget tree: it lists once the
  /// repository opens and follows its watch stream, so every change from any
  /// surface (the page, a room's follow button) lands at once — including a
  /// change another window committed.
  FollowsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'followsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$followsControllerHash();

  @$internal
  @override
  FollowsController create() => FollowsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FollowsState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FollowsState>(value),
    );
  }
}

String _$followsControllerHash() => r'c31bd3ebdaaf1aa5160588f38d7d8ce3f50315d9';

/// Mirrors the follows repository into the widget tree: it lists once the
/// repository opens and follows its watch stream, so every change from any
/// surface (the page, a room's follow button) lands at once — including a
/// change another window committed.

abstract class _$FollowsController extends $Notifier<FollowsState> {
  FollowsState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FollowsState, FollowsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FollowsState, FollowsState>,
              FollowsState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
