// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'system_pip_lifecycle.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The window's picture-in-picture lifecycle guard.
///
/// Every page that can go fullscreen publishes its mode through the room
/// presentation controller, so this is the one answer regardless of which
/// page owns the player.

@ProviderFor(systemPipLifecycle)
final systemPipLifecycleProvider = SystemPipLifecycleProvider._();

/// The window's picture-in-picture lifecycle guard.
///
/// Every page that can go fullscreen publishes its mode through the room
/// presentation controller, so this is the one answer regardless of which
/// page owns the player.

final class SystemPipLifecycleProvider
    extends
        $FunctionalProvider<
          SystemPipLifecycle,
          SystemPipLifecycle,
          SystemPipLifecycle
        >
    with $Provider<SystemPipLifecycle> {
  /// The window's picture-in-picture lifecycle guard.
  ///
  /// Every page that can go fullscreen publishes its mode through the room
  /// presentation controller, so this is the one answer regardless of which
  /// page owns the player.
  SystemPipLifecycleProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'systemPipLifecycleProvider',
        isAutoDispose: false,
        dependencies: <ProviderOrFamily>[playerKernelProvider],
        $allTransitiveDependencies: <ProviderOrFamily>[
          SystemPipLifecycleProvider.$allTransitiveDependencies0,
          SystemPipLifecycleProvider.$allTransitiveDependencies1,
          SystemPipLifecycleProvider.$allTransitiveDependencies2,
        ],
      );

  static final $allTransitiveDependencies0 = playerKernelProvider;
  static final $allTransitiveDependencies1 =
      PlayerKernelProvider.$allTransitiveDependencies0;
  static final $allTransitiveDependencies2 =
      PlayerKernelProvider.$allTransitiveDependencies1;

  @override
  String debugGetCreateSourceHash() => _$systemPipLifecycleHash();

  @$internal
  @override
  $ProviderElement<SystemPipLifecycle> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SystemPipLifecycle create(Ref ref) {
    return systemPipLifecycle(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SystemPipLifecycle value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SystemPipLifecycle>(value),
    );
  }
}

String _$systemPipLifecycleHash() =>
    r'ab6cdcd2e85728c7ef1dbaf77a24a115f7379905';
