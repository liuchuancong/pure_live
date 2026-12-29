// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bili_row_menu.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The per-key busy set guarding async actions (`detail` expansion before
/// play / enqueue / favorite / add-to-playlist) against double taps. Rows and
/// cards watch it to paint a spinner over their cover.

@ProviderFor(BiliSongActionBusyController)
final biliSongActionBusyProvider = BiliSongActionBusyControllerProvider._();

/// The per-key busy set guarding async actions (`detail` expansion before
/// play / enqueue / favorite / add-to-playlist) against double taps. Rows and
/// cards watch it to paint a spinner over their cover.
final class BiliSongActionBusyControllerProvider
    extends $NotifierProvider<BiliSongActionBusyController, Set<String>> {
  /// The per-key busy set guarding async actions (`detail` expansion before
  /// play / enqueue / favorite / add-to-playlist) against double taps. Rows and
  /// cards watch it to paint a spinner over their cover.
  BiliSongActionBusyControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biliSongActionBusyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$biliSongActionBusyControllerHash();

  @$internal
  @override
  BiliSongActionBusyController create() => BiliSongActionBusyController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$biliSongActionBusyControllerHash() =>
    r'ac27543cf83bcab07963ba6e62c90ff8562bd649';

/// The per-key busy set guarding async actions (`detail` expansion before
/// play / enqueue / favorite / add-to-playlist) against double taps. Rows and
/// cards watch it to paint a spinner over their cover.

abstract class _$BiliSongActionBusyController extends $Notifier<Set<String>> {
  Set<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<String>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<String>, Set<String>>,
              Set<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
