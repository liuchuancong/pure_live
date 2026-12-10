// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'version_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The manual update check: read this build's version, read the project's
/// release feed through the app's shared transport (so the proxy applies),
/// and keep the release only when it is genuinely newer. Nothing is
/// downloaded here; the page links to the release address.

@ProviderFor(VersionCheckController)
final versionCheckProvider = VersionCheckControllerProvider._();

/// The manual update check: read this build's version, read the project's
/// release feed through the app's shared transport (so the proxy applies),
/// and keep the release only when it is genuinely newer. Nothing is
/// downloaded here; the page links to the release address.
final class VersionCheckControllerProvider
    extends $NotifierProvider<VersionCheckController, VersionCheck> {
  /// The manual update check: read this build's version, read the project's
  /// release feed through the app's shared transport (so the proxy applies),
  /// and keep the release only when it is genuinely newer. Nothing is
  /// downloaded here; the page links to the release address.
  VersionCheckControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'versionCheckProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$versionCheckControllerHash();

  @$internal
  @override
  VersionCheckController create() => VersionCheckController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VersionCheck value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VersionCheck>(value),
    );
  }
}

String _$versionCheckControllerHash() =>
    r'7a304a839bd6d22b97bbf647c6bdec37d36c33ee';

/// The manual update check: read this build's version, read the project's
/// release feed through the app's shared transport (so the proxy applies),
/// and keep the release only when it is genuinely newer. Nothing is
/// downloaded here; the page links to the release address.

abstract class _$VersionCheckController extends $Notifier<VersionCheck> {
  VersionCheck build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VersionCheck, VersionCheck>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VersionCheck, VersionCheck>,
              VersionCheck,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
