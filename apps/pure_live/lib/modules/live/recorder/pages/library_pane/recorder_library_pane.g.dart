// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recorder_library_pane.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The library's inline search word, shared by the pane and the toolbar that
/// may sit in its host page's header. The family arg keys the word per
/// recorder scope: the live centre and the IPTV centre each host this pane,
/// and a word typed in one must not filter the other — the centre tab's own
/// family isolation, reused.

@ProviderFor(RecorderLibrarySearchController)
final recorderLibrarySearchProvider = RecorderLibrarySearchControllerFamily._();

/// The library's inline search word, shared by the pane and the toolbar that
/// may sit in its host page's header. The family arg keys the word per
/// recorder scope: the live centre and the IPTV centre each host this pane,
/// and a word typed in one must not filter the other — the centre tab's own
/// family isolation, reused.
final class RecorderLibrarySearchControllerProvider
    extends $NotifierProvider<RecorderLibrarySearchController, String> {
  /// The library's inline search word, shared by the pane and the toolbar that
  /// may sit in its host page's header. The family arg keys the word per
  /// recorder scope: the live centre and the IPTV centre each host this pane,
  /// and a word typed in one must not filter the other — the centre tab's own
  /// family isolation, reused.
  RecorderLibrarySearchControllerProvider._({
    required RecorderLibrarySearchControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'recorderLibrarySearchProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$recorderLibrarySearchControllerHash();

  @override
  String toString() {
    return r'recorderLibrarySearchProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  RecorderLibrarySearchController create() => RecorderLibrarySearchController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is RecorderLibrarySearchControllerProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recorderLibrarySearchControllerHash() =>
    r'2c890c255d8eaf6110073f82022cd21aa5b050bf';

/// The library's inline search word, shared by the pane and the toolbar that
/// may sit in its host page's header. The family arg keys the word per
/// recorder scope: the live centre and the IPTV centre each host this pane,
/// and a word typed in one must not filter the other — the centre tab's own
/// family isolation, reused.

final class RecorderLibrarySearchControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          RecorderLibrarySearchController,
          String,
          String,
          String,
          String
        > {
  RecorderLibrarySearchControllerFamily._()
    : super(
        retry: null,
        name: r'recorderLibrarySearchProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// The library's inline search word, shared by the pane and the toolbar that
  /// may sit in its host page's header. The family arg keys the word per
  /// recorder scope: the live centre and the IPTV centre each host this pane,
  /// and a word typed in one must not filter the other — the centre tab's own
  /// family isolation, reused.

  RecorderLibrarySearchControllerProvider call(String scope) =>
      RecorderLibrarySearchControllerProvider._(argument: scope, from: this);

  @override
  String toString() => r'recorderLibrarySearchProvider';
}

/// The library's inline search word, shared by the pane and the toolbar that
/// may sit in its host page's header. The family arg keys the word per
/// recorder scope: the live centre and the IPTV centre each host this pane,
/// and a word typed in one must not filter the other — the centre tab's own
/// family isolation, reused.

abstract class _$RecorderLibrarySearchController extends $Notifier<String> {
  late final _$args = ref.$arg as String;
  String get scope => _$args;

  String build(String scope);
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
    return element.handleCreate(ref, () => build(_$args));
  }
}
