// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recorder_platform_filter.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The platform the recorder centre's lists are cut to: the subscriptions and
/// the recorded files both read this one choice, and the picker offers the
/// union of the sites the two hold, so a site either page holds is pickable
/// from either page. 'all' is every site. Only the centre answers to it — a
/// module's own recordings page (IPTV) reads it nowhere.

@ProviderFor(RecorderPlatformFilterController)
final recorderPlatformFilterProvider =
    RecorderPlatformFilterControllerProvider._();

/// The platform the recorder centre's lists are cut to: the subscriptions and
/// the recorded files both read this one choice, and the picker offers the
/// union of the sites the two hold, so a site either page holds is pickable
/// from either page. 'all' is every site. Only the centre answers to it — a
/// module's own recordings page (IPTV) reads it nowhere.
final class RecorderPlatformFilterControllerProvider
    extends $NotifierProvider<RecorderPlatformFilterController, String> {
  /// The platform the recorder centre's lists are cut to: the subscriptions and
  /// the recorded files both read this one choice, and the picker offers the
  /// union of the sites the two hold, so a site either page holds is pickable
  /// from either page. 'all' is every site. Only the centre answers to it — a
  /// module's own recordings page (IPTV) reads it nowhere.
  RecorderPlatformFilterControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recorderPlatformFilterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recorderPlatformFilterControllerHash();

  @$internal
  @override
  RecorderPlatformFilterController create() =>
      RecorderPlatformFilterController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$recorderPlatformFilterControllerHash() =>
    r'adf854ebd555a613736a632ce824fccaa7a8b53e';

/// The platform the recorder centre's lists are cut to: the subscriptions and
/// the recorded files both read this one choice, and the picker offers the
/// union of the sites the two hold, so a site either page holds is pickable
/// from either page. 'all' is every site. Only the centre answers to it — a
/// module's own recordings page (IPTV) reads it nowhere.

abstract class _$RecorderPlatformFilterController extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String, String>,
              String,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
