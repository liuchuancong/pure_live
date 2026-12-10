// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lx_script_runtime.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The lx runtime over the imported scripts.

@ProviderFor(lxScriptRuntime)
final lxScriptRuntimeProvider = LxScriptRuntimeProvider._();

/// The lx runtime over the imported scripts.

final class LxScriptRuntimeProvider
    extends
        $FunctionalProvider<LxScriptRuntime, LxScriptRuntime, LxScriptRuntime>
    with $Provider<LxScriptRuntime> {
  /// The lx runtime over the imported scripts.
  LxScriptRuntimeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lxScriptRuntimeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lxScriptRuntimeHash();

  @$internal
  @override
  $ProviderElement<LxScriptRuntime> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LxScriptRuntime create(Ref ref) {
    return lxScriptRuntime(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LxScriptRuntime value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LxScriptRuntime>(value),
    );
  }
}

String _$lxScriptRuntimeHash() => r'e581816237569c4034c4c91f3184101021467104';
