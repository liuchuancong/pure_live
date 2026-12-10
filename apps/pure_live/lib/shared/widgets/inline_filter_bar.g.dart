// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'inline_filter_bar.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The word a page's toolbar search handed to the list on screen: the page
/// filters its own loaded content by it, the live module's list pages'
/// way. One slot per page, keyed by the page's navigation item.

@ProviderFor(InlineFilterController)
final inlineFilterProvider = InlineFilterControllerFamily._();

/// The word a page's toolbar search handed to the list on screen: the page
/// filters its own loaded content by it, the live module's list pages'
/// way. One slot per page, keyed by the page's navigation item.
final class InlineFilterControllerProvider
    extends $NotifierProvider<InlineFilterController, String?> {
  /// The word a page's toolbar search handed to the list on screen: the page
  /// filters its own loaded content by it, the live module's list pages'
  /// way. One slot per page, keyed by the page's navigation item.
  InlineFilterControllerProvider._({
    required InlineFilterControllerFamily super.from,
    required NavigationItem super.argument,
  }) : super(
         retry: null,
         name: r'inlineFilterProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$inlineFilterControllerHash();

  @override
  String toString() {
    return r'inlineFilterProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  InlineFilterController create() => InlineFilterController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is InlineFilterControllerProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$inlineFilterControllerHash() =>
    r'14cdb8a567a0424b2f6d271a6f0600528b849fb1';

/// The word a page's toolbar search handed to the list on screen: the page
/// filters its own loaded content by it, the live module's list pages'
/// way. One slot per page, keyed by the page's navigation item.

final class InlineFilterControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          InlineFilterController,
          String?,
          String?,
          String?,
          NavigationItem
        > {
  InlineFilterControllerFamily._()
    : super(
        retry: null,
        name: r'inlineFilterProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The word a page's toolbar search handed to the list on screen: the page
  /// filters its own loaded content by it, the live module's list pages'
  /// way. One slot per page, keyed by the page's navigation item.

  InlineFilterControllerProvider call(NavigationItem page) =>
      InlineFilterControllerProvider._(argument: page, from: this);

  @override
  String toString() => r'inlineFilterProvider';
}

/// The word a page's toolbar search handed to the list on screen: the page
/// filters its own loaded content by it, the live module's list pages'
/// way. One slot per page, keyed by the page's navigation item.

abstract class _$InlineFilterController extends $Notifier<String?> {
  late final _$args = ref.$arg as NavigationItem;
  NavigationItem get page => _$args;

  String? build(NavigationItem page);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
