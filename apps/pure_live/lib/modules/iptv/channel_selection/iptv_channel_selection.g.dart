// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'iptv_channel_selection.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(IptvChannelSelectionController)
final iptvChannelSelectionProvider = IptvChannelSelectionControllerProvider._();

final class IptvChannelSelectionControllerProvider
    extends
        $NotifierProvider<
          IptvChannelSelectionController,
          IptvChannelSelection
        > {
  IptvChannelSelectionControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'iptvChannelSelectionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$iptvChannelSelectionControllerHash();

  @$internal
  @override
  IptvChannelSelectionController create() => IptvChannelSelectionController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IptvChannelSelection value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IptvChannelSelection>(value),
    );
  }
}

String _$iptvChannelSelectionControllerHash() =>
    r'52867330fed21fdd7f16ecb029325f48be29fbc0';

abstract class _$IptvChannelSelectionController
    extends $Notifier<IptvChannelSelection> {
  IptvChannelSelection build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<IptvChannelSelection, IptvChannelSelection>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<IptvChannelSelection, IptvChannelSelection>,
              IptvChannelSelection,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
