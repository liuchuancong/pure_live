// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'twitch_languages_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the Twitch directory filter; an empty list means every language.

@ProviderFor(TwitchLanguagesController)
final twitchLanguagesProvider = TwitchLanguagesControllerProvider._();

/// Owns the Twitch directory filter; an empty list means every language.
final class TwitchLanguagesControllerProvider
    extends $NotifierProvider<TwitchLanguagesController, List<String>> {
  /// Owns the Twitch directory filter; an empty list means every language.
  TwitchLanguagesControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'twitchLanguagesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$twitchLanguagesControllerHash();

  @$internal
  @override
  TwitchLanguagesController create() => TwitchLanguagesController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<String>>(value),
    );
  }
}

String _$twitchLanguagesControllerHash() =>
    r'32b45f58532b96f7621ea9673b3a4a9b749a2c70';

/// Owns the Twitch directory filter; an empty list means every language.

abstract class _$TwitchLanguagesController extends $Notifier<List<String>> {
  List<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<String>, List<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<String>, List<String>>,
              List<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
