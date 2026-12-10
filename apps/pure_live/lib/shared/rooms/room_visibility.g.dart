// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_visibility.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether discovery (the popular page) also shows the rooms it would
/// otherwise hide — the reference's `showUnplayableInDiscover` (default
/// false). Follows and search always show them, exactly as there.

@ProviderFor(ShowUnplayableController)
final showUnplayableProvider = ShowUnplayableControllerProvider._();

/// Whether discovery (the popular page) also shows the rooms it would
/// otherwise hide — the reference's `showUnplayableInDiscover` (default
/// false). Follows and search always show them, exactly as there.
final class ShowUnplayableControllerProvider
    extends $NotifierProvider<ShowUnplayableController, bool> {
  /// Whether discovery (the popular page) also shows the rooms it would
  /// otherwise hide — the reference's `showUnplayableInDiscover` (default
  /// false). Follows and search always show them, exactly as there.
  ShowUnplayableControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'showUnplayableProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$showUnplayableControllerHash();

  @$internal
  @override
  ShowUnplayableController create() => ShowUnplayableController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$showUnplayableControllerHash() =>
    r'a00271ec044ae46a0bf4431f10001d74f157bdef';

/// Whether discovery (the popular page) also shows the rooms it would
/// otherwise hide — the reference's `showUnplayableInDiscover` (default
/// false). Follows and search always show them, exactly as there.

abstract class _$ShowUnplayableController extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
