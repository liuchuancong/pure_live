// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cloud_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Where the cloud backup stands and how it acts. The lifecycle is a
/// ladder: probe the network, only then load Firebase, only then listen
/// for the account, only then read permissions and the cloud's document.
///
/// Every user action sets `busy` and clears on settle, naming its failure
/// by code for the pane to translate.

@ProviderFor(CloudController)
final cloudControllerProvider = CloudControllerProvider._();

/// Where the cloud backup stands and how it acts. The lifecycle is a
/// ladder: probe the network, only then load Firebase, only then listen
/// for the account, only then read permissions and the cloud's document.
///
/// Every user action sets `busy` and clears on settle, naming its failure
/// by code for the pane to translate.
final class CloudControllerProvider
    extends $NotifierProvider<CloudController, CloudState> {
  /// Where the cloud backup stands and how it acts. The lifecycle is a
  /// ladder: probe the network, only then load Firebase, only then listen
  /// for the account, only then read permissions and the cloud's document.
  ///
  /// Every user action sets `busy` and clears on settle, naming its failure
  /// by code for the pane to translate.
  CloudControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cloudControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cloudControllerHash();

  @$internal
  @override
  CloudController create() => CloudController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CloudState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CloudState>(value),
    );
  }
}

String _$cloudControllerHash() => r'c1878ec94c68e36b0fa9cbac870ef13f370a22f3';

/// Where the cloud backup stands and how it acts. The lifecycle is a
/// ladder: probe the network, only then load Firebase, only then listen
/// for the account, only then read permissions and the cloud's document.
///
/// Every user action sets `busy` and clears on settle, naming its failure
/// by code for the pane to translate.

abstract class _$CloudController extends $Notifier<CloudState> {
  CloudState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<CloudState, CloudState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CloudState, CloudState>,
              CloudState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
