// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'area_follow_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The area-follows repository (one namespace, one process).

@ProviderFor(areaFollowRepository)
final areaFollowRepositoryProvider = AreaFollowRepositoryProvider._();

/// The area-follows repository (one namespace, one process).

final class AreaFollowRepositoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<AreaFollowRepository>,
          AreaFollowRepository,
          FutureOr<AreaFollowRepository>
        >
    with
        $FutureModifier<AreaFollowRepository>,
        $FutureProvider<AreaFollowRepository> {
  /// The area-follows repository (one namespace, one process).
  AreaFollowRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'areaFollowRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$areaFollowRepositoryHash();

  @$internal
  @override
  $FutureProviderElement<AreaFollowRepository> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<AreaFollowRepository> create(Ref ref) {
    return areaFollowRepository(ref);
  }
}

String _$areaFollowRepositoryHash() =>
    r'c38af7ce7913b84e87a4d951af7a8039a462214a';

/// Mirrors the area-follows repository into the widget tree, so a follow
/// made on the areas page or the rooms page lands everywhere at once.

@ProviderFor(FollowedAreasController)
final followedAreasProvider = FollowedAreasControllerProvider._();

/// Mirrors the area-follows repository into the widget tree, so a follow
/// made on the areas page or the rooms page lands everywhere at once.
final class FollowedAreasControllerProvider
    extends $NotifierProvider<FollowedAreasController, FollowedAreasState> {
  /// Mirrors the area-follows repository into the widget tree, so a follow
  /// made on the areas page or the rooms page lands everywhere at once.
  FollowedAreasControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'followedAreasProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$followedAreasControllerHash();

  @$internal
  @override
  FollowedAreasController create() => FollowedAreasController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FollowedAreasState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FollowedAreasState>(value),
    );
  }
}

String _$followedAreasControllerHash() =>
    r'26ac9919899dcfa9d34829e90a4da85aab17dda3';

/// Mirrors the area-follows repository into the widget tree, so a follow
/// made on the areas page or the rooms page lands everywhere at once.

abstract class _$FollowedAreasController extends $Notifier<FollowedAreasState> {
  FollowedAreasState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FollowedAreasState, FollowedAreasState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FollowedAreasState, FollowedAreasState>,
              FollowedAreasState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
