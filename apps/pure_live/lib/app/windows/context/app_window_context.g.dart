// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_window_context.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The current view's context; overridden by every `AppWindowRoot`.

@ProviderFor(appWindowContext)
final appWindowContextProvider = AppWindowContextProvider._();

/// The current view's context; overridden by every `AppWindowRoot`.

final class AppWindowContextProvider
    extends
        $FunctionalProvider<
          AppWindowContext,
          AppWindowContext,
          AppWindowContext
        >
    with $Provider<AppWindowContext> {
  /// The current view's context; overridden by every `AppWindowRoot`.
  AppWindowContextProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appWindowContextProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appWindowContextHash();

  @$internal
  @override
  $ProviderElement<AppWindowContext> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppWindowContext create(Ref ref) {
    return appWindowContext(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppWindowContext value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppWindowContext>(value),
    );
  }
}

String _$appWindowContextHash() => r'e5d52c6338f3a19821e9d755db5af78976cc1da7';
