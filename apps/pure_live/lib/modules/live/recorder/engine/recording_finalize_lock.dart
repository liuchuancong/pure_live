import 'dart:io' show Directory, File, FileMode, RandomAccessFile;

import 'package:path/path.dart' as p;

/// The file a take's post-processing holds while it joins, transcodes or
/// renames.
///
/// The lock is what makes the status cross-window: a take whose task says
/// `postProcessing` but whose lock can be acquired belongs to a process that
/// died, while a lock held by another window means its work is still real.
const String kFinalizeLockName = '.pure_live_finalizing.lock';

/// Takes an exclusive lock on [root]'s finalize marker.
///
/// Returns null when another process holds the lock, or when the marker could
/// not be written after taking it. The handle must be kept open until
/// [releaseFinalizeLock]; the marker stays on disk so another open always
/// refers to the same locked file.
Future<RandomAccessFile?> acquireFinalizeLock(Directory root) async {
  try {
    await root.create(recursive: true);
    final file = File(p.join(root.path, kFinalizeLockName));
    final handle = await file.open(mode: FileMode.append);
    try {
      await handle.lock();
    } on Object {
      await handle.close();
      return null;
    }
    try {
      await handle.setPosition(0);
      await handle.truncate(0);
      await handle.writeString('${DateTime.now().toUtc().toIso8601String()}\n');
      await handle.flush();
      return handle;
    } on Object {
      // Locked but the marker window failed: hand the hold back instead of
      // pinning this take's finalize for the rest of the process — the same
      // give-up the lock failure above keeps, so a later attempt (this
      // process's retry, or another window's probe) sees an unlocked marker.
      try {
        await handle.close();
      } on Object {
        // A handle that cannot close owns nothing else.
      }
      return null;
    }
  } on Object {
    // The claim sibling's rule: a probe that cannot answer for any reason
    // refuses rather than risks two takes on one room.
    return null;
  }
}

/// Releases [handle]. The marker deliberately remains on disk: deleting an
/// unlocked path would let a later window lock a different inode while another
/// process is still between its unlock and close.
Future<void> releaseFinalizeLock(RandomAccessFile? handle) async {
  if (handle != null) {
    try {
      await handle.unlock();
    } on Object {
      // The process is ending; the OS releases the lock anyway.
    }
    try {
      await handle.close();
    } on Object {
      // A handle that cannot close owns nothing else.
    }
  }
}

/// Whether another process holds [root]'s finalize lock.
///
/// The probe takes the lock and immediately releases it: success means no one
/// else is working, so a task still marked processing is stale. A missing
/// marker is also "not held"; an unreadable one is treated as held, because
/// the safe mistake is leaving a status alone.
Future<bool> hasLiveFinalizeLock(Directory root) async {
  final marker = File(p.join(root.path, kFinalizeLockName));
  if (!marker.existsSync()) return false;
  RandomAccessFile? handle;
  try {
    handle = await marker.open(mode: FileMode.append);
    await handle.lock();
    return false;
  } on Object {
    return true;
  } finally {
    if (handle != null) {
      try {
        await handle.unlock();
      } on Object {
        // Not held by this probe.
      }
      try {
        await handle.close();
      } on Object {
        // Closing a probe that never locked is harmless.
      }
    }
  }
}
