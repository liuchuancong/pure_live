// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'history_page.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// A word handed to the history page's filter from outside (the toolbar's
/// field): the page takes it once — into the filter in force — and clears
/// it, so a back-and-forth never replays it.

@ProviderFor(HistorySearchHandoffController)
final historySearchHandoffProvider = HistorySearchHandoffControllerProvider._();

/// A word handed to the history page's filter from outside (the toolbar's
/// field): the page takes it once — into the filter in force — and clears
/// it, so a back-and-forth never replays it.
final class HistorySearchHandoffControllerProvider
    extends $NotifierProvider<HistorySearchHandoffController, String?> {
  /// A word handed to the history page's filter from outside (the toolbar's
  /// field): the page takes it once — into the filter in force — and clears
  /// it, so a back-and-forth never replays it.
  HistorySearchHandoffControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'historySearchHandoffProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$historySearchHandoffControllerHash();

  @$internal
  @override
  HistorySearchHandoffController create() => HistorySearchHandoffController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$historySearchHandoffControllerHash() =>
    r'3b9e7fe0f2d4dd8dc92777935957379f90248182';

/// A word handed to the history page's filter from outside (the toolbar's
/// field): the page takes it once — into the filter in force — and clears
/// it, so a back-and-forth never replays it.

abstract class _$HistorySearchHandoffController extends $Notifier<String?> {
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
