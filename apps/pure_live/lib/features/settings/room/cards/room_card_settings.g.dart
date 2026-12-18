// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_card_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the card appearance under `interface.roomCard`.
///
/// One set serves phones, desktops and TVs alike: the designs are the same
/// card and row everywhere, so a choice made on one device holds on the next.

@ProviderFor(RoomCardSettingsController)
final roomCardSettingsProvider = RoomCardSettingsControllerProvider._();

/// Owns the card appearance under `interface.roomCard`.
///
/// One set serves phones, desktops and TVs alike: the designs are the same
/// card and row everywhere, so a choice made on one device holds on the next.
final class RoomCardSettingsControllerProvider
    extends $NotifierProvider<RoomCardSettingsController, RoomCardAppearance> {
  /// Owns the card appearance under `interface.roomCard`.
  ///
  /// One set serves phones, desktops and TVs alike: the designs are the same
  /// card and row everywhere, so a choice made on one device holds on the next.
  RoomCardSettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'roomCardSettingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$roomCardSettingsControllerHash();

  @$internal
  @override
  RoomCardSettingsController create() => RoomCardSettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RoomCardAppearance value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RoomCardAppearance>(value),
    );
  }
}

String _$roomCardSettingsControllerHash() =>
    r'6e03f680e24845d497199b8bf5ba3e382c52a0a4';

/// Owns the card appearance under `interface.roomCard`.
///
/// One set serves phones, desktops and TVs alike: the designs are the same
/// card and row everywhere, so a choice made on one device holds on the next.

abstract class _$RoomCardSettingsController
    extends $Notifier<RoomCardAppearance> {
  RoomCardAppearance build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<RoomCardAppearance, RoomCardAppearance>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<RoomCardAppearance, RoomCardAppearance>,
              RoomCardAppearance,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
