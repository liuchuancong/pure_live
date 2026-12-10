// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'multiview_search_handoff.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The word the toolbar's search hands the multiview page: the page opens
/// the room search picker on it and puts the picked room in the current
/// cell. Taken once on arrival; null is nothing waiting.

@ProviderFor(MultiviewSearchHandoffController)
final multiviewSearchHandoffProvider =
    MultiviewSearchHandoffControllerProvider._();

/// The word the toolbar's search hands the multiview page: the page opens
/// the room search picker on it and puts the picked room in the current
/// cell. Taken once on arrival; null is nothing waiting.
final class MultiviewSearchHandoffControllerProvider
    extends $NotifierProvider<MultiviewSearchHandoffController, String?> {
  /// The word the toolbar's search hands the multiview page: the page opens
  /// the room search picker on it and puts the picked room in the current
  /// cell. Taken once on arrival; null is nothing waiting.
  MultiviewSearchHandoffControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'multiviewSearchHandoffProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$multiviewSearchHandoffControllerHash();

  @$internal
  @override
  MultiviewSearchHandoffController create() =>
      MultiviewSearchHandoffController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$multiviewSearchHandoffControllerHash() =>
    r'60d4c4d1fc1b44fb3168ef49508525885622832b';

/// The word the toolbar's search hands the multiview page: the page opens
/// the room search picker on it and puts the picked room in the current
/// cell. Taken once on arrival; null is nothing waiting.

abstract class _$MultiviewSearchHandoffController extends $Notifier<String?> {
  String? build();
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
    return element.handleCreate(ref, build);
  }
}
