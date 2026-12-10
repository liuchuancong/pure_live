// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'log_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The in-memory log ring, replayed on listen and republished when new
/// records land. One list serves the toolbox's log page and anything else
/// that needs a diagnostic snapshot.

@ProviderFor(appLogRecords)
final appLogRecordsProvider = AppLogRecordsProvider._();

/// The in-memory log ring, replayed on listen and republished when new
/// records land. One list serves the toolbox's log page and anything else
/// that needs a diagnostic snapshot.

final class AppLogRecordsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<LogRecord>>,
          List<LogRecord>,
          Stream<List<LogRecord>>
        >
    with $FutureModifier<List<LogRecord>>, $StreamProvider<List<LogRecord>> {
  /// The in-memory log ring, replayed on listen and republished when new
  /// records land. One list serves the toolbox's log page and anything else
  /// that needs a diagnostic snapshot.
  AppLogRecordsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appLogRecordsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appLogRecordsHash();

  @$internal
  @override
  $StreamProviderElement<List<LogRecord>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<LogRecord>> create(Ref ref) {
    return appLogRecords(ref);
  }
}

String _$appLogRecordsHash() => r'a6be9c9e7212083d659604d02b46603286c38546';
