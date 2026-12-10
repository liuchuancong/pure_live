// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vod_app_login.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the app sign-in.

@ProviderFor(VodAppLoginController)
final vodAppSessionProvider = VodAppLoginControllerProvider._();

/// Owns the app sign-in.
final class VodAppLoginControllerProvider
    extends $NotifierProvider<VodAppLoginController, VodAppSession?> {
  /// Owns the app sign-in.
  VodAppLoginControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodAppSessionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodAppLoginControllerHash();

  @$internal
  @override
  VodAppLoginController create() => VodAppLoginController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VodAppSession? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VodAppSession?>(value),
    );
  }
}

String _$vodAppLoginControllerHash() =>
    r'1e3462f20ad60673b97362d3440d5f6e4c3b7e65';

/// Owns the app sign-in.

abstract class _$VodAppLoginController extends $Notifier<VodAppSession?> {
  VodAppSession? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VodAppSession?, VodAppSession?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VodAppSession?, VodAppSession?>,
              VodAppSession?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The app playback client, alive while a sign-in exists.

@ProviderFor(vodAppClient)
final vodAppClientProvider = VodAppClientProvider._();

/// The app playback client, alive while a sign-in exists.

final class VodAppClientProvider
    extends
        $FunctionalProvider<
          BilibiliAppClient?,
          BilibiliAppClient?,
          BilibiliAppClient?
        >
    with $Provider<BilibiliAppClient?> {
  /// The app playback client, alive while a sign-in exists.
  VodAppClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vodAppClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vodAppClientHash();

  @$internal
  @override
  $ProviderElement<BilibiliAppClient?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BilibiliAppClient? create(Ref ref) {
    return vodAppClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BilibiliAppClient? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BilibiliAppClient?>(value),
    );
  }
}

String _$vodAppClientHash() => r'5ceb60ee194c3b58d77d30ed216a71fa1a26627c';
