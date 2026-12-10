// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'audience_metric_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The viewer's card-metric choice, persisted under
/// `browse.audienceMetric`; the cards read it live.

@ProviderFor(AudienceMetricController)
final audienceMetricProvider = AudienceMetricControllerProvider._();

/// The viewer's card-metric choice, persisted under
/// `browse.audienceMetric`; the cards read it live.
final class AudienceMetricControllerProvider
    extends $NotifierProvider<AudienceMetricController, AudienceMetricChoice> {
  /// The viewer's card-metric choice, persisted under
  /// `browse.audienceMetric`; the cards read it live.
  AudienceMetricControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'audienceMetricProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$audienceMetricControllerHash();

  @$internal
  @override
  AudienceMetricController create() => AudienceMetricController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AudienceMetricChoice value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AudienceMetricChoice>(value),
    );
  }
}

String _$audienceMetricControllerHash() =>
    r'962111a20da8fbb8c61b987f02f3f043350eac41';

/// The viewer's card-metric choice, persisted under
/// `browse.audienceMetric`; the cards read it live.

abstract class _$AudienceMetricController
    extends $Notifier<AudienceMetricChoice> {
  AudienceMetricChoice build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AudienceMetricChoice, AudienceMetricChoice>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AudienceMetricChoice, AudienceMetricChoice>,
              AudienceMetricChoice,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The "real online first" preference and the platforms it reaches,
/// persisted under `browse.preferRealOnline` and
/// `browse.realOnlinePlatforms`; the cards and the audience sort read them
/// live.

@ProviderFor(AudiencePolicyController)
final audiencePolicyProvider = AudiencePolicyControllerProvider._();

/// The "real online first" preference and the platforms it reaches,
/// persisted under `browse.preferRealOnline` and
/// `browse.realOnlinePlatforms`; the cards and the audience sort read them
/// live.
final class AudiencePolicyControllerProvider
    extends $NotifierProvider<AudiencePolicyController, AudiencePolicy> {
  /// The "real online first" preference and the platforms it reaches,
  /// persisted under `browse.preferRealOnline` and
  /// `browse.realOnlinePlatforms`; the cards and the audience sort read them
  /// live.
  AudiencePolicyControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'audiencePolicyProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$audiencePolicyControllerHash();

  @$internal
  @override
  AudiencePolicyController create() => AudiencePolicyController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AudiencePolicy value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AudiencePolicy>(value),
    );
  }
}

String _$audiencePolicyControllerHash() =>
    r'767cf1a35f2b18d77871e595866fc8f78a0ca8ac';

/// The "real online first" preference and the platforms it reaches,
/// persisted under `browse.preferRealOnline` and
/// `browse.realOnlinePlatforms`; the cards and the audience sort read them
/// live.

abstract class _$AudiencePolicyController extends $Notifier<AudiencePolicy> {
  AudiencePolicy build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AudiencePolicy, AudiencePolicy>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AudiencePolicy, AudiencePolicy>,
              AudiencePolicy,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
