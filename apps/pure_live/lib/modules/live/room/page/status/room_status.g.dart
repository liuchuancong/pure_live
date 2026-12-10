// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_status.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The room page's slow-open flag, timed by the page and read by the
/// overlay's derivation.

@ProviderFor(RoomSlowController)
final roomSlowProvider = RoomSlowControllerProvider._();

/// The room page's slow-open flag, timed by the page and read by the
/// overlay's derivation.
final class RoomSlowControllerProvider
    extends $NotifierProvider<RoomSlowController, bool> {
  /// The room page's slow-open flag, timed by the page and read by the
  /// overlay's derivation.
  RoomSlowControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roomSlowProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$roomSlowControllerHash();

  @$internal
  @override
  RoomSlowController create() => RoomSlowController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$roomSlowControllerHash() =>
    r'e2d4d36a95a5a6575c655fadd0790b73944682aa';

/// The room page's slow-open flag, timed by the page and read by the
/// overlay's derivation.

abstract class _$RoomSlowController extends $Notifier<bool> {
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
