// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'iptv_source_updates.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(IptvSourceUpdates)
final iptvSourceUpdatesProvider = IptvSourceUpdatesProvider._();

final class IptvSourceUpdatesProvider
    extends
        $NotifierProvider<IptvSourceUpdates, Map<String, IptvSourceFailure>> {
  IptvSourceUpdatesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'iptvSourceUpdatesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$iptvSourceUpdatesHash();

  @$internal
  @override
  IptvSourceUpdates create() => IptvSourceUpdates();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, IptvSourceFailure> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, IptvSourceFailure>>(
        value,
      ),
    );
  }
}

String _$iptvSourceUpdatesHash() => r'4c25ae825c3f06e56b5ed464d77c83f2573e4801';

abstract class _$IptvSourceUpdates
    extends $Notifier<Map<String, IptvSourceFailure>> {
  Map<String, IptvSourceFailure> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              Map<String, IptvSourceFailure>,
              Map<String, IptvSourceFailure>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                Map<String, IptvSourceFailure>,
                Map<String, IptvSourceFailure>
              >,
              Map<String, IptvSourceFailure>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
