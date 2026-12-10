// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hongguo_decoder.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The codec-and-size pairs this machine failed to decode, persisted across
/// restarts — the reference's `native-decoder-lessons-v1` store.

@ProviderFor(HongguoDecoderLessonsController)
final hongguoDecoderLessonsProvider =
    HongguoDecoderLessonsControllerProvider._();

/// The codec-and-size pairs this machine failed to decode, persisted across
/// restarts — the reference's `native-decoder-lessons-v1` store.
final class HongguoDecoderLessonsControllerProvider
    extends $NotifierProvider<HongguoDecoderLessonsController, Set<String>> {
  /// The codec-and-size pairs this machine failed to decode, persisted across
  /// restarts — the reference's `native-decoder-lessons-v1` store.
  HongguoDecoderLessonsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hongguoDecoderLessonsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hongguoDecoderLessonsControllerHash();

  @$internal
  @override
  HongguoDecoderLessonsController create() => HongguoDecoderLessonsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$hongguoDecoderLessonsControllerHash() =>
    r'496cd09575777addf8fd64c6babe8c869d2d15da';

/// The codec-and-size pairs this machine failed to decode, persisted across
/// restarts — the reference's `native-decoder-lessons-v1` store.

abstract class _$HongguoDecoderLessonsController
    extends $Notifier<Set<String>> {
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
