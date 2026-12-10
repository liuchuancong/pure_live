// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recorder_library_filter.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The library's narrowing, shared by the toolbar that edits it and the pane
/// that obeys it.

@ProviderFor(RecorderLibraryFilterController)
final recorderLibraryFilterProvider =
    RecorderLibraryFilterControllerProvider._();

/// The library's narrowing, shared by the toolbar that edits it and the pane
/// that obeys it.
final class RecorderLibraryFilterControllerProvider
    extends
        $NotifierProvider<
          RecorderLibraryFilterController,
          RecorderLibraryFilter
        > {
  /// The library's narrowing, shared by the toolbar that edits it and the pane
  /// that obeys it.
  RecorderLibraryFilterControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recorderLibraryFilterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recorderLibraryFilterControllerHash();

  @$internal
  @override
  RecorderLibraryFilterController create() => RecorderLibraryFilterController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RecorderLibraryFilter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RecorderLibraryFilter>(value),
    );
  }
}

String _$recorderLibraryFilterControllerHash() =>
    r'3050f7bd782b04e70a81bfaaf2065951905dc496';

/// The library's narrowing, shared by the toolbar that edits it and the pane
/// that obeys it.

abstract class _$RecorderLibraryFilterController
    extends $Notifier<RecorderLibraryFilter> {
  RecorderLibraryFilter build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<RecorderLibraryFilter, RecorderLibraryFilter>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<RecorderLibraryFilter, RecorderLibraryFilter>,
              RecorderLibraryFilter,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
