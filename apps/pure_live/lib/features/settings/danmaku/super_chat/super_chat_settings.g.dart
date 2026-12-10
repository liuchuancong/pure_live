// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'super_chat_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the membership-cards switch; on by default, the reference's value.

@ProviderFor(SuperChatIncludesMembershipController)
final superChatIncludesMembershipProvider =
    SuperChatIncludesMembershipControllerProvider._();

/// Owns the membership-cards switch; on by default, the reference's value.
final class SuperChatIncludesMembershipControllerProvider
    extends $NotifierProvider<SuperChatIncludesMembershipController, bool> {
  /// Owns the membership-cards switch; on by default, the reference's value.
  SuperChatIncludesMembershipControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'superChatIncludesMembershipProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$superChatIncludesMembershipControllerHash();

  @$internal
  @override
  SuperChatIncludesMembershipController create() =>
      SuperChatIncludesMembershipController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$superChatIncludesMembershipControllerHash() =>
    r'869582e65bfd1210eb6f489a4e7f767f764ca2ad';

/// Owns the membership-cards switch; on by default, the reference's value.

abstract class _$SuperChatIncludesMembershipController extends $Notifier<bool> {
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
