// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dynamic_color_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the platform's dynamic palette seeds the theme.
///
/// The palette itself comes from [dynamicColorSeedProvider]; off keeps the
/// viewer's own accent, and an unsupported platform never shows the switch.

@ProviderFor(DynamicColorController)
final dynamicColorProvider = DynamicColorControllerProvider._();

/// Whether the platform's dynamic palette seeds the theme.
///
/// The palette itself comes from [dynamicColorSeedProvider]; off keeps the
/// viewer's own accent, and an unsupported platform never shows the switch.
final class DynamicColorControllerProvider
    extends $NotifierProvider<DynamicColorController, bool> {
  /// Whether the platform's dynamic palette seeds the theme.
  ///
  /// The palette itself comes from [dynamicColorSeedProvider]; off keeps the
  /// viewer's own accent, and an unsupported platform never shows the switch.
  DynamicColorControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dynamicColorProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dynamicColorControllerHash();

  @$internal
  @override
  DynamicColorController create() => DynamicColorController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$dynamicColorControllerHash() =>
    r'643bd02045323903d6ac0ad6bb0e9281a8549669';

/// Whether the platform's dynamic palette seeds the theme.
///
/// The palette itself comes from [dynamicColorSeedProvider]; off keeps the
/// viewer's own accent, and an unsupported platform never shows the switch.

abstract class _$DynamicColorController extends $Notifier<bool> {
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

/// The primary colour of the platform's dynamic palette, or null where the
/// platform has no palette to offer.
///
/// Android 12+ answers with the wallpaper's Material You palette; Windows,
/// macOS and Linux answer with the system accent, which is the closest
/// equivalent those systems expose. iOS has no such palette, so its row stays
/// hidden instead of presenting a switch that cannot do anything. The design
/// system builds a full light/dark pair from one seed, so the palette's light
/// primary is the seed and its dark counterpart would be derived from it.

@ProviderFor(dynamicColorSeed)
final dynamicColorSeedProvider = DynamicColorSeedProvider._();

/// The primary colour of the platform's dynamic palette, or null where the
/// platform has no palette to offer.
///
/// Android 12+ answers with the wallpaper's Material You palette; Windows,
/// macOS and Linux answer with the system accent, which is the closest
/// equivalent those systems expose. iOS has no such palette, so its row stays
/// hidden instead of presenting a switch that cannot do anything. The design
/// system builds a full light/dark pair from one seed, so the palette's light
/// primary is the seed and its dark counterpart would be derived from it.

final class DynamicColorSeedProvider
    extends $FunctionalProvider<AsyncValue<Color?>, Color?, FutureOr<Color?>>
    with $FutureModifier<Color?>, $FutureProvider<Color?> {
  /// The primary colour of the platform's dynamic palette, or null where the
  /// platform has no palette to offer.
  ///
  /// Android 12+ answers with the wallpaper's Material You palette; Windows,
  /// macOS and Linux answer with the system accent, which is the closest
  /// equivalent those systems expose. iOS has no such palette, so its row stays
  /// hidden instead of presenting a switch that cannot do anything. The design
  /// system builds a full light/dark pair from one seed, so the palette's light
  /// primary is the seed and its dark counterpart would be derived from it.
  DynamicColorSeedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dynamicColorSeedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dynamicColorSeedHash();

  @$internal
  @override
  $FutureProviderElement<Color?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Color?> create(Ref ref) {
    return dynamicColorSeed(ref);
  }
}

String _$dynamicColorSeedHash() => r'9c3f4446d5697c0999599f3f7118a514995c0195';
