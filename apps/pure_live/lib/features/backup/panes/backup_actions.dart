import 'dart:convert' show jsonDecode, utf8;
import 'dart:io' show Directory, File, FileSystemException;

import 'package:file_picker/file_picker.dart' show FilePicker;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;
import 'package:live_storage/live_storage.dart';
import 'package:open_file/open_file.dart' show OpenFile, ResultType;
import 'package:path/path.dart' as p;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/backup/cloud/service/legacy_backup_importer.dart' show LegacyBackupImporter;
import 'package:pure_live/features/backup/document/backup_document.dart';
import 'package:pure_live/features/backup/document/backup_repository.dart';
import 'package:pure_live/features/backup/webdav/accounts/webdav_accounts.dart';
import 'package:pure_live/features/backup/webdav/client/webdav_client.dart';
import 'package:pure_live/features/backup/webdav/settings/webdav_settings.dart' show webDavVault;
import 'package:pure_live/modules/iptv/library/iptv_controller.dart' show iptvLibraryProvider;
import 'package:pure_live/modules/live/multiview/wall/multiview_controller.dart' show multiviewProvider;

// The backup pane's actions, one function per row: capture the document,
// read and write it as a local file, apply a file or a downloaded one, and
// the three WebDAV verbs against the configured server.
//
// Failures surface as exceptions (`WebDavFailure` from the verbs, the
// rest as anything the file system or the store threw); the pane
// translates them into one toast each. A `null` document answer means
// "the payload was not a backup", distinct from a transport failure.

/// The pref key of the folder local backups live in; empty means the
/// default folder.
const String kBackupFolderPref = 'backup.dir';

/// The pref key of the user's word on secrets: whether the vault's cookies
/// and passwords may be offered to a backup, an upload or a sync at all.
/// Off by default; the picker hides the section while it is off.
const String kIncludeSecretsPref = 'backup.includeSecrets';

/// Whether the user allowed secrets into backups and syncs.
bool includeSecretsAllowed() {
  try {
    return StoragePrefs.getBool(kIncludeSecretsPref) ?? false;
  } on Object {
    return false;
  }
}

/// Stores the user's word on secrets.
Future<void> storeIncludeSecrets({required bool allowed}) => StoragePrefs.setBool(kIncludeSecretsPref, allowed);

/// The backup document built from the stores and settings as they are now,
/// carrying [sections]. The secrets drop out unless the user allowed them.
Future<BackupDocument> captureBackupDocument(WidgetRef ref, {Set<BackupSection> sections = BackupSection.all}) async {
  // A restore in progress is rewriting the stores this reads: the answer
  // would be half-old, half-new. The refusal words itself like the restore
  // path's own busy refusal, so every caller's existing handler says so.
  if (ref.read(backupRestoreLockProvider).busy) throw const BackupRestoreBusy();
  final repository = await ref.read(backupRepositoryProvider.future);
  final allowed = includeSecretsAllowed() ? sections : sections.difference(const {BackupSection.secrets});
  return repository.capture(sections: allowed);
}

/// Applies [document]: the stores restore section by section and the
/// settings keys are written back. Parsing happens first
/// (`BackupDocument.tryDecode`), so the pane can confirm on the decoded
/// counts before anything is touched.
Future<void> applyBackup(WidgetRef ref, BackupDocument document) async {
  final repository = await ref.read(backupRepositoryProvider.future);
  await repository.apply(document);
  // The restore writes prefs directly rather than through the settings
  // controllers, so this window must re-read them too; the other windows
  // hear the same writes over the store's change stream.
  if (document.hasSettings) refreshSettingsFromWidget(ref);
  refreshBackupDataProviders(document, invalidate: ref.invalidate);
  // The summary pane counts from the stores directly; a restore just moved
  // every count under it.
  ref.invalidate(backupSummaryProvider);
}

/// Makes the IPTV library and the multiview re-read their stores after a
/// restore touched them; the follows, history, areas and recorder pages
/// hear their stores' own change streams.
void refreshBackupDataProviders(BackupDocument document, {required void Function(ProviderOrFamily) invalidate}) {
  if (document.hasIptv) invalidate(iptvLibraryProvider);
  if (document.hasMultiview) invalidate(multiviewProvider);
}

// -- Local backup files ---------------------------------------------------

/// The folder the user picked, or '' when the default folder is in use.
String storedBackupFolder() => _stored(kBackupFolderPref).trim();

/// Stores [path] as the backup folder; '' resets it to the default.
Future<void> storeBackupFolder(String path) async {
  await StoragePrefs.setString(kBackupFolderPref, path);
}

/// Whether files can be written in [folder] (made when missing).
Future<bool> ensureWritableFolder(Directory folder) async {
  try {
    await folder.create(recursive: true);
    final probe = File(p.join(folder.path, '.pure_live_probe'));
    await probe.writeAsString('');
    await probe.delete();
    return true;
  } on FileSystemException {
    return false;
  }
}

/// Opens the system directory picker; answers the chosen path, or null
/// when the user cancelled. The picker answers a Uri — a `file` Uri on
/// desktop, a `content` Uri on Android — and desktop flows keep consuming
/// plain paths, so the file Uri converts back here.
Future<String?> pickBackupDirectory({required String dialogTitle, String? initialDirectory}) async {
  final directory = await FilePicker.pickDirectory(dialogTitle: dialogTitle, initialDirectory: initialDirectory);

  return directory?.toFilePath();
}

/// A backup found in the backup folder.
final class LocalBackupFile {
  /// Creates the entry.
  const LocalBackupFile({required this.file, required this.modified, required this.size});

  /// The file.
  final File file;

  /// Last change.
  final DateTime modified;

  /// Size in bytes.
  final int size;

  /// The file name.
  String get name => p.basename(file.path);

  /// Whether the name says it is a follows-only backup.
  bool get followsOnly => name.toLowerCase().startsWith('pure_live_follows');
}

/// The backups in [folder] (`pure_live*.json`), newest first. Throws
/// [FileSystemException] when the folder cannot be read.
Future<List<LocalBackupFile>> listBackupFiles(Directory folder) async {
  if (!folder.existsSync()) return const [];
  final found = <LocalBackupFile>[];
  await for (final entity in folder.list(followLinks: false)) {
    if (entity is! File) continue;
    final name = p.basename(entity.path).toLowerCase();
    if (!name.startsWith('pure_live') || !name.endsWith('.json')) continue;
    try {
      final stat = entity.statSync();
      found.add(LocalBackupFile(file: entity, modified: stat.modified, size: stat.size));
    } on FileSystemException {
      continue;
    }
  }
  found.sort((a, b) => b.modified.compareTo(a.modified));
  return found;
}

/// Writes [document] into [folder] under its stamped file name, adding
/// `_2`, `_3` … when that name is taken. Answers the file written.
///
/// The bytes land in a `.part` file first and are renamed into place only
/// once complete: a rename inside a folder is atomic, so a half-written
/// backup never appears in the list for a restore to choke on. A `.part`
/// fails the list's `.json` filter, and the next write over the same stamp
/// replaces it.
Future<File> writeBackupDocument(Directory folder, BackupDocument document) async {
  await folder.create(recursive: true);
  final name = BackupDocument.exportFileName(DateTime.now(), followsOnly: document.followsOnly);
  final file = freeBackupFile(folder, name);
  final part = File('${file.path}.part');
  await part.writeAsString(document.encode(), flush: true);
  await part.rename(file.path);
  return file;
}

/// A file named [name] in [folder] that does not exist yet.
File freeBackupFile(Directory folder, String name) {
  final base = p.basenameWithoutExtension(name);
  final extension = p.extension(name);
  var file = File(p.join(folder.path, name));
  for (var i = 2; file.existsSync(); i++) {
    file = File(p.join(folder.path, '${base}_$i$extension'));
  }
  return file;
}

/// The backup document in [bytes]: this app's own export, or a legacy
/// file (the reference app's `backupVersion` documents) carried over into
/// this app's shape, skipped sections named. Null when it is neither —
/// the callers say "not a backup" to that. Every restore path (the local
/// files, the WebDAV downloads, the cloud) decodes through here, so a
/// legacy document reads the same whichever way it travelled.
({BackupDocument document, List<String> skippedLegacy})? decodeBackupBytes(List<int> bytes) {
  final Object? root;
  try {
    root = jsonDecode(utf8.decode(bytes, allowMalformed: true));
  } on Object {
    return null;
  }
  if (root is! Map) return null;
  final typed = Map<String, Object?>.from(root);
  if (LegacyBackupImporter.looksLegacy(typed)) {
    final imported = LegacyBackupImporter.tryImport(typed);
    if (imported == null) return null;
    return (document: imported.document, skippedLegacy: imported.skipped);
  }
  final document = BackupDocument.tryFromJson(typed);
  if (document == null) return null;
  return (document: document, skippedLegacy: const <String>[]);
}

Future<({BackupDocument document, List<String> skippedLegacy})?> readBackupDocument(File file) async {
  final bytes = await file.readAsBytes();
  return decodeBackupBytes(bytes);
}

/// Deletes [file].
Future<void> deleteBackupFile(File file) => file.delete();

/// Reveals [folder] in the system file manager. Throws when the system
/// could not open it.
Future<void> openBackupFolder(Directory folder) async {
  final result = await OpenFile.open(folder.path);
  if (result.type != ResultType.done) throw StateError(result.message);
}

/// `yyyy-MM-dd HH:mm` in local time.
String formatBackupTime(DateTime time) {
  final local = time.toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
}

/// Human-readable size: B, KB, MB, GB or TB.
String formatBackupSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  const units = ['KB', 'MB', 'GB', 'TB'];
  var value = bytes / 1024;
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  return '${value.toStringAsFixed(1)} ${units[unit]}';
}

// -- WebDAV sync ----------------------------------------------------------

/// The client for one saved account, its password read from the vault.
///
/// A vault that never opened leaves the password empty; the server then
/// answers 401 and the page says so, which is the reference's behaviour.
Future<WebDavBackupClient> webDavClientFor(WidgetRef ref, WebDavAccount account) async {
  return WebDavBackupClient(
    url: account.url,
    username: account.user,
    password: await readAccountPassword(await webDavVault(ref), account.id),
  );
}

String _stored(String key) {
  try {
    return StoragePrefs.getString(key) ?? '';
  } on Object {
    return '';
  }
}
