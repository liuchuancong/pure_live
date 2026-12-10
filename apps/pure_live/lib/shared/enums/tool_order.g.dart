// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tool_order.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The tools the sidebar shows under its divider, in the viewer's order.
///
/// The order persists under [kToolOrderKey] as the items' names; an entry
/// the list does not know (a tool added later) keeps the default order at
/// its end, so a stored order can never drop a tool.

@ProviderFor(ToolOrderController)
final toolOrderProvider = ToolOrderControllerProvider._();

/// The tools the sidebar shows under its divider, in the viewer's order.
///
/// The order persists under [kToolOrderKey] as the items' names; an entry
/// the list does not know (a tool added later) keeps the default order at
/// its end, so a stored order can never drop a tool.
final class ToolOrderControllerProvider
    extends $NotifierProvider<ToolOrderController, List<NavigationItem>> {
  /// The tools the sidebar shows under its divider, in the viewer's order.
  ///
  /// The order persists under [kToolOrderKey] as the items' names; an entry
  /// the list does not know (a tool added later) keeps the default order at
  /// its end, so a stored order can never drop a tool.
  ToolOrderControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'toolOrderProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$toolOrderControllerHash();

  @$internal
  @override
  ToolOrderController create() => ToolOrderController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<NavigationItem> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<NavigationItem>>(value),
    );
  }
}

String _$toolOrderControllerHash() =>
    r'17152f78ec8a60d7351d226ab7e34a5c548e72cd';

/// The tools the sidebar shows under its divider, in the viewer's order.
///
/// The order persists under [kToolOrderKey] as the items' names; an entry
/// the list does not know (a tool added later) keeps the default order at
/// its end, so a stored order can never drop a tool.

abstract class _$ToolOrderController extends $Notifier<List<NavigationItem>> {
  List<NavigationItem> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<NavigationItem>, List<NavigationItem>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<NavigationItem>, List<NavigationItem>>,
              List<NavigationItem>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
