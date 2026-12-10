// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'danmaku_filter_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the fuzzy filter's rules: every edit moves the state first and then
/// writes through, so the pane answers at once and a closed store only
/// loses the persistence.

@ProviderFor(DanmakuFilterController)
final danmakuFilterProvider = DanmakuFilterControllerProvider._();

/// Owns the fuzzy filter's rules: every edit moves the state first and then
/// writes through, so the pane answers at once and a closed store only
/// loses the persistence.
final class DanmakuFilterControllerProvider
    extends $NotifierProvider<DanmakuFilterController, DanmakuFilterRules> {
  /// Owns the fuzzy filter's rules: every edit moves the state first and then
  /// writes through, so the pane answers at once and a closed store only
  /// loses the persistence.
  DanmakuFilterControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danmakuFilterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danmakuFilterControllerHash();

  @$internal
  @override
  DanmakuFilterController create() => DanmakuFilterController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DanmakuFilterRules value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DanmakuFilterRules>(value),
    );
  }
}

String _$danmakuFilterControllerHash() =>
    r'd2639d380e496b9ba7777a722b4aae05d9b497b1';

/// Owns the fuzzy filter's rules: every edit moves the state first and then
/// writes through, so the pane answers at once and a closed store only
/// loses the persistence.

abstract class _$DanmakuFilterController extends $Notifier<DanmakuFilterRules> {
  DanmakuFilterRules build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DanmakuFilterRules, DanmakuFilterRules>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DanmakuFilterRules, DanmakuFilterRules>,
              DanmakuFilterRules,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
