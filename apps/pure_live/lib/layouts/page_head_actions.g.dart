// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'page_head_actions.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(PageHeadActionsController)
final pageHeadActionsProvider = PageHeadActionsControllerProvider._();

final class PageHeadActionsControllerProvider
    extends
        $NotifierProvider<
          PageHeadActionsController,
          Map<Object, PageHeadActions>
        > {
  PageHeadActionsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pageHeadActionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pageHeadActionsControllerHash();

  @$internal
  @override
  PageHeadActionsController create() => PageHeadActionsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<Object, PageHeadActions> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<Object, PageHeadActions>>(value),
    );
  }
}

String _$pageHeadActionsControllerHash() =>
    r'ceb511c4b6c0517b59188d9fed99e241ebfccda1';

abstract class _$PageHeadActionsController
    extends $Notifier<Map<Object, PageHeadActions>> {
  Map<Object, PageHeadActions> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<Map<Object, PageHeadActions>, Map<Object, PageHeadActions>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                Map<Object, PageHeadActions>,
                Map<Object, PageHeadActions>
              >,
              Map<Object, PageHeadActions>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
