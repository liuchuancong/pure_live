import 'package:pure_live/shared/utils/download_file.dart';

export 'package:pure_live/shared/utils/download_file.dart' show freeDownloadFile;

/// The archive's file name: the shared rule over the station's own fallback
/// word.
String vodDownloadFileName({
  required String title,
  required String part,
  int index = 1,
  int parts = 1,
  String extension = 'mp4',
}) =>
    downloadFileName(title: title, part: part, index: index, parts: parts, extension: extension, fallback: 'bilibili');
