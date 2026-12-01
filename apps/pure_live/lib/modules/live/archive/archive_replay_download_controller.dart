import 'dart:async' show unawaited;
import 'dart:io' show Directory;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core/media_core.dart' show PlayerSource;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/modules/live/archive/archive_replay_download.dart';

/// The folder the window's replay download writes into.
final archiveReplayDownloadDirectoryProvider = Provider<Directory>((ref) => ref.watch(appPathsProvider).videos);

/// The replay download's place in the window, independent of the player route.
enum ArchiveReplayDownloadPhase { idle, running, done, failed, canceled }

/// The one replay download a window can keep running while its viewer browses.
final class ArchiveReplayDownloadState {
  const ArchiveReplayDownloadState({
    this.phase = ArchiveReplayDownloadPhase.idle,
    this.title = '',
    this.fileName = '',
    this.filePath = '',
    this.progress,
    this.error,
  });

  final ArchiveReplayDownloadPhase phase;
  final String title;
  final String fileName;
  final String filePath;
  final double? progress;
  final ArchiveReplayDownloadFailure? error;

  bool get isRunning => phase == ArchiveReplayDownloadPhase.running;

  ArchiveReplayDownloadState copyWith({
    ArchiveReplayDownloadPhase? phase,
    String? title,
    String? fileName,
    String? filePath,
    double? progress,
    bool clearProgress = false,
    ArchiveReplayDownloadFailure? error,
    bool clearError = false,
  }) => ArchiveReplayDownloadState(
    phase: phase ?? this.phase,
    title: title ?? this.title,
    fileName: fileName ?? this.fileName,
    filePath: filePath ?? this.filePath,
    progress: clearProgress ? null : (progress ?? this.progress),
    error: clearError ? null : (error ?? this.error),
  );
}

/// Owns a replay transfer for the window rather than the page that started it.
final class ArchiveReplayDownloadController extends Notifier<ArchiveReplayDownloadState> {
  ArchiveReplayDownloadController({this.downloaderFactory});

  final ArchiveReplayDownloading Function(Directory directory)? downloaderFactory;

  ArchiveReplayDownloading? _downloader;
  Future<void>? _active;
  String? _directoryPath;
  bool _cancelRequested = false;

  @override
  ArchiveReplayDownloadState build() {
    ref.onDispose(() => unawaited(_downloader?.dispose() ?? Future<void>.value()));
    return const ArchiveReplayDownloadState();
  }

  ArchiveReplayDownloading _downloaderFor(Directory directory) {
    if (_downloader != null && _directoryPath == directory.path) return _downloader!;
    final downloader = downloaderFactory?.call(directory) ?? ArchiveReplayDownloader(directory: directory);
    final previous = _downloader;
    if (previous != null) unawaited(previous.dispose());
    _downloader = downloader;
    _directoryPath = directory.path;
    return downloader;
  }

  /// Starts [source], or leaves the current transfer alone when one is active.
  Future<void> start({required PlayerSource source, required String title}) async {
    if (state.isRunning) return;
    _cancelRequested = false;
    state = ArchiveReplayDownloadState(phase: ArchiveReplayDownloadPhase.running, title: title, progress: 0);
    late final Future<void> operation;
    operation = _run(source: source, title: title).whenComplete(() {
      if (identical(_active, operation)) _active = null;
    });
    _active = operation;
    await operation;
  }

  Future<void> _run({required PlayerSource source, required String title}) async {
    try {
      final file = await _downloaderFor(ref.read(archiveReplayDownloadDirectoryProvider)).run(
        source: source,
        title: title,
        onProgress: (value) {
          if (!ref.mounted || _cancelRequested) return;
          state = state.copyWith(progress: value, clearProgress: value == null);
        },
      );
      if (!ref.mounted) return;
      state = state.copyWith(
        phase: ArchiveReplayDownloadPhase.done,
        fileName: file.uri.pathSegments.last,
        filePath: file.path,
        clearProgress: true,
        clearError: true,
      );
    } on ArchiveReplayDownloadException catch (failure) {
      if (!ref.mounted) return;
      state = state.copyWith(
        phase: _cancelRequested ? ArchiveReplayDownloadPhase.canceled : ArchiveReplayDownloadPhase.failed,
        error: failure.code,
        clearProgress: true,
      );
    } on Object {
      if (!ref.mounted) return;
      state = state.copyWith(
        phase: _cancelRequested ? ArchiveReplayDownloadPhase.canceled : ArchiveReplayDownloadPhase.failed,
        clearProgress: true,
      );
    }
  }

  /// Stops the active transfer and waits for its partial file to be removed.
  Future<void> cancel() async {
    if (!state.isRunning) return;
    _cancelRequested = true;
    _downloader?.cancel();
    await _active;
  }
}

/// The window's replay download task.
final archiveReplayDownloadProvider = NotifierProvider<ArchiveReplayDownloadController, ArchiveReplayDownloadState>(
  ArchiveReplayDownloadController.new,
);
