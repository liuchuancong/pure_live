// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'clipboard_rooms.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the clipboard-room switch.

@ProviderFor(DetectClipboardRoomsController)
final detectClipboardRoomsProvider = DetectClipboardRoomsControllerProvider._();

/// Owns the clipboard-room switch.
final class DetectClipboardRoomsControllerProvider
    extends $NotifierProvider<DetectClipboardRoomsController, bool> {
  /// Owns the clipboard-room switch.
  DetectClipboardRoomsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'detectClipboardRoomsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$detectClipboardRoomsControllerHash();

  @$internal
  @override
  DetectClipboardRoomsController create() => DetectClipboardRoomsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$detectClipboardRoomsControllerHash() =>
    r'6f86c74a41fede80c495936048309c16adfe4f34';

/// Owns the clipboard-room switch.

abstract class _$DetectClipboardRoomsController extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
