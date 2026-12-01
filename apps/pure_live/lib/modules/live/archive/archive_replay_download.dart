import 'dart:async' show StreamIterator;
import 'dart:convert' show utf8;
import 'dart:io' show Directory, File, HttpClient, HttpHeaders, IOSink, Platform;

import 'package:media_core/media_core.dart' show PlayerSource;

const int _kMaxPlaylistReads = 2;
const int _kMaxPlaylistBytes = 2 * 1024 * 1024;
const int _kPlaylistSniffBytes = 64;

/// Why a replay refused to download, in codes the page maps to copy.
enum ArchiveReplayDownloadFailure {
  /// The playlist asks for AES keys; segment decryption is not built.
  encrypted,

  /// The playlist is cut in a way a plain join cannot rebuild (fMP4 with an
  /// initialisation segment, byte ranges), or names no variant to read.
  playlist,

  /// A request failed or a stream broke mid-way (a cancel surfaces here too).
  network,
}

/// The failure the download stopped with.
final class ArchiveReplayDownloadException implements Exception {
  /// Creates the failure.
  ArchiveReplayDownloadException(this.code);

  /// Why the download stopped.
  final ArchiveReplayDownloadFailure code;

  @override
  String toString() => 'ArchiveReplayDownloadException($code)';
}

/// What an m3u8 document says, read out once so the download loop stays
/// plain: a master playlist points at one variant to re-read; a media
/// playlist lists the segments to fetch in order.
final class ArchiveReplayPlaylist {
  ArchiveReplayPlaylist._({
    required this.isMaster,
    required this.variant,
    required this.segments,
    required this.totalSeconds,
    required this.encrypted,
    required this.unsupported,
  });

  /// Reads [text] as an m3u8 document addressed at [base].
  ///
  /// A master playlist answers with its highest-bandwidth variant and
  /// nothing else; a media playlist answers with its segment list resolved
  /// against the document's own address, the summed `#EXTINF` seconds,
  /// whether it asks for decryption keys, and whether it is cut in a way a
  /// plain concatenation cannot rebuild (neither of which the download can
  /// honour).
  factory ArchiveReplayPlaylist.parse(String text, Uri base) {
    var encrypted = false;
    var unsupported = false;
    var totalSeconds = 0.0;
    final segments = <Uri>[];
    Uri? variant;
    var variantBandwidth = -1;
    var pendingBandwidth = -1;
    for (final raw in text.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      if (line.startsWith('#EXT-X-KEY')) {
        // `METHOD=NONE` is the honest "plain"; anything else needs keys the
        // downloader does not keep.
        if (!line.contains('METHOD=NONE')) encrypted = true;
        continue;
      }
      // An fMP4 playlist names an initialisation segment the media segments
      // are meaningless without, and a byte-range playlist addresses slices
      // of one file: joining what the segment lines alone say would write a
      // file nothing can open.
      if (line.startsWith('#EXT-X-MAP') || line.startsWith('#EXT-X-BYTERANGE')) {
        unsupported = true;
        continue;
      }
      if (line.startsWith('#EXTINF')) {
        final value = double.tryParse(line.substring(8).split(',').first.trim());
        if (value != null) totalSeconds += value;
        continue;
      }
      if (line.startsWith('#EXT-X-STREAM-INF')) {
        final match = RegExp(r'BANDWIDTH=(\d+)').firstMatch(line);
        pendingBandwidth = match == null ? 0 : int.tryParse(match.group(1)!) ?? 0;
        continue;
      }
      if (line.startsWith('#')) continue;
      final resolved = base.resolve(line);
      // The non-comment line after a `#EXT-X-STREAM-INF` is that variant's
      // address; the highest bandwidth seen wins.
      if (pendingBandwidth >= 0) {
        if (pendingBandwidth > variantBandwidth) {
          variantBandwidth = pendingBandwidth;
          variant = resolved;
        }
        pendingBandwidth = -1;
        continue;
      }
      segments.add(resolved);
    }
    final isMaster = variant != null;
    return ArchiveReplayPlaylist._(
      isMaster: isMaster,
      variant: variant,
      segments: segments,
      totalSeconds: totalSeconds,
      encrypted: encrypted,
      unsupported: unsupported,
    );
  }

  /// Whether the document was a master playlist.
  final bool isMaster;

  /// The master playlist's chosen variant (highest bandwidth); null on a
  /// media playlist.
  final Uri? variant;

  /// The media playlist's segments, resolved against the document address.
  final List<Uri> segments;

  /// The summed `#EXTINF` seconds; zero when none were said.
  final double totalSeconds;

  /// Whether the playlist asks for decryption keys.
  final bool encrypted;

  /// Whether the playlist is cut as fMP4 (an initialisation segment) or by
  /// byte ranges — shapes a segment-by-segment join cannot rebuild.
  final bool unsupported;
}

/// The transfer operations the window-scoped replay task depends on.
abstract interface class ArchiveReplayDownloading {
  /// Runs the download to a finished file and reports a 0–1 fraction, or null
  /// while the source withholds its size.
  Future<File> run({
    required PlayerSource source,
    required String title,
    required void Function(double? progress) onProgress,
  });

  /// Stops the active transfer so its partial file can be removed.
  void cancel();

  /// Stops the transfer and waits for its resources to close.
  Future<void> dispose();
}

final class _ArchiveReplayStream {
  const _ArchiveReplayStream({
    required this.iterator,
    required this.prefix,
    required this.total,
    required this.encoding,
  });

  final StreamIterator<List<int>> iterator;
  final List<int> prefix;
  final int total;
  final String? encoding;
}

final class _ArchiveReplayRead {
  const _ArchiveReplayRead.text(String this.text) : stream = null;
  const _ArchiveReplayRead.plain() : text = null, stream = null;
  const _ArchiveReplayRead.stream(_ArchiveReplayStream this.stream) : text = null;

  final String? text;
  final _ArchiveReplayStream? stream;
}

/// One replay download: the current rendition's address (an m3u8 playlist or
/// a plain stream) fetched to a finished-video file. One task at a time.
final class ArchiveReplayDownloader implements ArchiveReplayDownloading {
  /// Creates the downloader; [directory] is the finished-videos folder the
  /// file lands in.
  ArchiveReplayDownloader({required this.directory, this.sinkFactory});

  /// The folder the finished file is written to.
  final Directory directory;
  final IOSink Function(File file)? sinkFactory;

  HttpClient? _client;
  IOSink? _sink;
  Future<File>? _run;
  bool _cancelRequested = false;

  /// Whether a download is under way.
  bool get isRunning => _run != null;

  /// Runs the download to a file named after [title], reporting progress
  /// through [onProgress]; completes with the finished file. Throws
  /// [ArchiveReplayDownloadException] when the source refuses to be
  /// downloaded. A second call while one is running throws.
  @override
  Future<File> run({
    required PlayerSource source,
    required String title,
    required void Function(double? progress) onProgress,
  }) {
    if (_run != null) throw StateError('a replay download is already running');
    final run = _runTo(source: source, title: title, onProgress: onProgress);
    _run = run;
    return run.whenComplete(() => _run = null);
  }

  Future<File> _runTo({
    required PlayerSource source,
    required String title,
    required void Function(double? progress) onProgress,
  }) async {
    _cancelRequested = false;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    _client = client;
    File? partial;
    try {
      final headers = source.headers?.values ?? const <String, String>{};
      final base = source.uri;
      final file = File('${directory.path}${Platform.pathSeparator}${_fileName(title, base)}');
      partial = file;
      await directory.create(recursive: true);
      final sink = sinkFactory?.call(file) ?? file.openWrite();
      _sink = sink;

      var address = base;
      // A master playlist is re-read once, at the variant the document
      // itself ranks highest; cycles and longer chains are not replay shapes.
      ArchiveReplayPlaylist? playlist;
      _ArchiveReplayStream? progressive;
      final visited = <Uri>{};
      var reads = 0;
      while (true) {
        if (reads >= _kMaxPlaylistReads || !visited.add(address)) {
          throw ArchiveReplayDownloadException(ArchiveReplayDownloadFailure.playlist);
        }
        reads++;
        final read = await _read(client, address, headers);
        final stream = read.stream;
        if (stream != null) {
          if (address != base) {
            await stream.iterator.cancel();
            throw ArchiveReplayDownloadException(ArchiveReplayDownloadFailure.playlist);
          }
          progressive = stream;
          break;
        }
        final text = read.text;
        if (text == null) break;
        playlist = ArchiveReplayPlaylist.parse(text, address);
        if (playlist.encrypted) {
          throw ArchiveReplayDownloadException(ArchiveReplayDownloadFailure.encrypted);
        }
        if (playlist.unsupported) {
          throw ArchiveReplayDownloadException(ArchiveReplayDownloadFailure.playlist);
        }
        if (!playlist.isMaster) {
          if (playlist.segments.isEmpty) {
            throw ArchiveReplayDownloadException(ArchiveReplayDownloadFailure.playlist);
          }
          break;
        }
        final variant = playlist.variant;
        if (variant == null) {
          throw ArchiveReplayDownloadException(ArchiveReplayDownloadFailure.playlist);
        }
        address = variant;
      }
      if (progressive != null) {
        await _pipeChunks(progressive, sink, onProgress: onProgress);
      } else if (playlist == null || playlist.segments.isEmpty) {
        // Not a playlist at all: a plain stream (an mp4 or an flv) is one
        // progressive fetch the same sink takes.
        await _pipe(client, base, headers, sink, onProgress: onProgress);
      } else {
        final count = playlist.segments.length;
        for (var index = 0; index < count; index++) {
          _throwIfCancelled();
          await _pipe(
            client,
            playlist.segments[index],
            headers,
            sink,
            onProgress: (value) {
              // A segment whose length the server withheld reports null; the
              // walk stays honest rather than inventing a fraction.
              onProgress(value == null ? null : (index + value) / count);
            },
          );
        }
      }
      await sink.flush();
      // Closing the sink commits the complete file. A cancel that arrives
      // while those last bytes drain must not turn a finished take into a
      // partial and delete it; only failures before this point strike it.
      await sink.close();
      _sink = null;
      return file;
    } on ArchiveReplayDownloadException {
      await _strike(partial);
      rethrow;
    } on Object {
      await _strike(partial);
      throw ArchiveReplayDownloadException(ArchiveReplayDownloadFailure.network);
    } finally {
      _client?.close(force: true);
      _client = null;
    }
  }

  /// Asks the running download to stop; the run throws and the partial file
  /// is struck.
  @override
  void cancel() {
    if (_run == null) return;
    _cancelRequested = true;
    _client?.close(force: true);
  }

  /// Stops any running download and waits for it to wind down.
  @override
  Future<void> dispose() async {
    cancel();
    final run = _run;
    if (run != null) {
      try {
        await run;
      } on Object {
        // The run's own failure has already been reported to its caller.
      }
    }
  }

  Future<_ArchiveReplayRead> _read(HttpClient client, Uri address, Map<String, String> headers) async {
    final path = address.path.toLowerCase();
    if (path.endsWith('.mp4') || path.endsWith('.flv')) return const _ArchiveReplayRead.plain();
    final request = await client.getUrl(address);
    headers.forEach(request.headers.set);
    final response = await request.close();
    if (response.statusCode != 200) {
      throw ArchiveReplayDownloadException(ArchiveReplayDownloadFailure.network);
    }
    final contentType = response.headers.value(HttpHeaders.contentTypeHeader)?.toLowerCase() ?? '';
    final expectsPlaylist = path.endsWith('.m3u8') || contentType.contains('mpegurl');
    final iterator = StreamIterator<List<int>>(response);
    var handedOff = false;
    try {
      final prefix = <int>[];
      const magic = '#EXTM3U';
      var sniffed = false;
      while (!sniffed && await iterator.moveNext()) {
        final chunk = iterator.current;
        final remaining = _kPlaylistSniffBytes - prefix.length;
        prefix.addAll(chunk.take(remaining));
        final sample = utf8.decode(prefix, allowMalformed: true).replaceFirst('\uFEFF', '').trimLeft();
        if (sample.length < magic.length && magic.startsWith(sample)) continue;
        if (!sample.startsWith(magic)) {
          if (expectsPlaylist) {
            throw ArchiveReplayDownloadException(ArchiveReplayDownloadFailure.playlist);
          }
          handedOff = true;
          return _ArchiveReplayRead.stream(
            _ArchiveReplayStream(
              iterator: iterator,
              prefix: prefix,
              total: response.contentLength,
              encoding: response.headers.value(HttpHeaders.contentEncodingHeader)?.trim().toLowerCase(),
            ),
          );
        }
        sniffed = true;
        prefix.addAll(chunk.skip(remaining));
      }
      if (!sniffed) {
        if (expectsPlaylist) {
          throw ArchiveReplayDownloadException(ArchiveReplayDownloadFailure.playlist);
        }
        handedOff = true;
        return _ArchiveReplayRead.stream(
          _ArchiveReplayStream(
            iterator: iterator,
            prefix: prefix,
            total: response.contentLength,
            encoding: response.headers.value(HttpHeaders.contentEncodingHeader)?.trim().toLowerCase(),
          ),
        );
      }
      if (response.contentLength > _kMaxPlaylistBytes) {
        throw ArchiveReplayDownloadException(ArchiveReplayDownloadFailure.playlist);
      }
      final bytes = [...prefix];
      while (await iterator.moveNext()) {
        bytes.addAll(iterator.current);
        if (bytes.length > _kMaxPlaylistBytes) {
          throw ArchiveReplayDownloadException(ArchiveReplayDownloadFailure.playlist);
        }
      }
      try {
        return _ArchiveReplayRead.text(utf8.decode(bytes));
      } on FormatException {
        throw ArchiveReplayDownloadException(ArchiveReplayDownloadFailure.playlist);
      }
    } finally {
      if (!handedOff) await iterator.cancel();
    }
  }

  Future<void> _pipe(
    HttpClient client,
    Uri address,
    Map<String, String> headers,
    IOSink sink, {
    required void Function(double? progress) onProgress,
  }) async {
    final request = await client.getUrl(address);
    headers.forEach(request.headers.set);
    final response = await request.close();
    if (response.statusCode != 200) {
      throw ArchiveReplayDownloadException(ArchiveReplayDownloadFailure.network);
    }
    await _pipeChunks(
      _ArchiveReplayStream(
        iterator: StreamIterator<List<int>>(response),
        prefix: const [],
        total: response.contentLength,
        encoding: response.headers.value(HttpHeaders.contentEncodingHeader)?.trim().toLowerCase(),
      ),
      sink,
      onProgress: onProgress,
    );
  }

  Future<void> _pipeChunks(
    _ArchiveReplayStream stream,
    IOSink sink, {
    required void Function(double? progress) onProgress,
  }) async {
    var received = stream.prefix.length;
    if (stream.prefix.isNotEmpty) {
      sink.add(stream.prefix);
      onProgress(stream.total > 0 ? received / stream.total : null);
    }
    try {
      while (true) {
        _throwIfCancelled();
        final chunk = await stream.iterator.moveNext() ? stream.iterator.current : null;
        if (chunk == null) break;
        received += chunk.length;
        sink.add(chunk);
        onProgress(stream.total > 0 ? received / stream.total : null);
      }
      _throwIfCancelled();
      if (received == 0) {
        throw ArchiveReplayDownloadException(ArchiveReplayDownloadFailure.network);
      }
      final encoding = stream.encoding;
      final identity = encoding == null || encoding.isEmpty || encoding == 'identity';
      if (stream.total > 0 && received != stream.total && identity) {
        throw ArchiveReplayDownloadException(ArchiveReplayDownloadFailure.network);
      }
    } finally {
      await stream.iterator.cancel();
    }
  }

  void _throwIfCancelled() {
    if (_cancelRequested) throw ArchiveReplayDownloadException(ArchiveReplayDownloadFailure.network);
  }

  Future<void> _strike(File? file) async {
    final sink = _sink;
    _sink = null;
    if (sink != null) {
      try {
        await sink.close();
      } on Object {
        // The sink's own failure does not outshine the download's.
      }
    }
    if (file == null) return;
    try {
      if (file.existsSync()) await file.delete();
    } on Object {
      // A struck partial that would not leave is a disk orphans; the next
      // download starts a new name.
    }
  }

  String _fileName(String title, Uri base) {
    final slug = title.replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ').replaceAll(RegExp(r'\s+'), '_').trim();
    final stem = slug.isEmpty ? 'replay' : (slug.length > 40 ? slug.substring(0, 40) : slug);
    final path = base.path.toLowerCase();
    final extension = path.endsWith('.mp4')
        ? '.mp4'
        : path.endsWith('.flv')
        ? '.flv'
        : '.ts';
    final stamp = DateTime.now().millisecondsSinceEpoch;
    return 'archive-$stem-$stamp$extension';
  }
}
