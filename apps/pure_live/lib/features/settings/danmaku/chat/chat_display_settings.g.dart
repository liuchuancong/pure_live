// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_display_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the gift-line switch; on by default, the reference's value.

@ProviderFor(ChatShowGiftsController)
final chatShowGiftsProvider = ChatShowGiftsControllerProvider._();

/// Owns the gift-line switch; on by default, the reference's value.
final class ChatShowGiftsControllerProvider
    extends $NotifierProvider<ChatShowGiftsController, bool> {
  /// Owns the gift-line switch; on by default, the reference's value.
  ChatShowGiftsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chatShowGiftsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chatShowGiftsControllerHash();

  @$internal
  @override
  ChatShowGiftsController create() => ChatShowGiftsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$chatShowGiftsControllerHash() =>
    r'6ef382f75e83f2db17249a120d79aaf37f8e7eeb';

/// Owns the gift-line switch; on by default, the reference's value.

abstract class _$ChatShowGiftsController extends $Notifier<bool> {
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

/// Owns the valuable-gifts switch; off by default, the reference's value.

@ProviderFor(ChatGiftsAboveTierController)
final chatGiftsAboveTierProvider = ChatGiftsAboveTierControllerProvider._();

/// Owns the valuable-gifts switch; off by default, the reference's value.
final class ChatGiftsAboveTierControllerProvider
    extends $NotifierProvider<ChatGiftsAboveTierController, bool> {
  /// Owns the valuable-gifts switch; off by default, the reference's value.
  ChatGiftsAboveTierControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chatGiftsAboveTierProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chatGiftsAboveTierControllerHash();

  @$internal
  @override
  ChatGiftsAboveTierController create() => ChatGiftsAboveTierController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$chatGiftsAboveTierControllerHash() =>
    r'5d497676083ae7f73be95a24604655133a5c4936';

/// Owns the valuable-gifts switch; off by default, the reference's value.

abstract class _$ChatGiftsAboveTierController extends $Notifier<bool> {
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

/// Owns the chat column's fold switch. The preference used to live in the
/// global playback settings under `playback.chatCollapsed`; the first read of
/// an empty key adopts that value and retires the old one, the way the
/// storage folders took over their own rows.

@ProviderFor(ChatCollapsedController)
final chatCollapsedProvider = ChatCollapsedControllerProvider._();

/// Owns the chat column's fold switch. The preference used to live in the
/// global playback settings under `playback.chatCollapsed`; the first read of
/// an empty key adopts that value and retires the old one, the way the
/// storage folders took over their own rows.
final class ChatCollapsedControllerProvider
    extends $NotifierProvider<ChatCollapsedController, bool> {
  /// Owns the chat column's fold switch. The preference used to live in the
  /// global playback settings under `playback.chatCollapsed`; the first read of
  /// an empty key adopts that value and retires the old one, the way the
  /// storage folders took over their own rows.
  ChatCollapsedControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chatCollapsedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chatCollapsedControllerHash();

  @$internal
  @override
  ChatCollapsedController create() => ChatCollapsedController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$chatCollapsedControllerHash() =>
    r'4d393d8c2928e51ceeb3f9ea1f8c200472d03bd2';

/// Owns the chat column's fold switch. The preference used to live in the
/// global playback settings under `playback.chatCollapsed`; the first read of
/// an empty key adopts that value and retires the old one, the way the
/// storage folders took over their own rows.

abstract class _$ChatCollapsedController extends $Notifier<bool> {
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
