/// The module's name for the shared debounced re-read, kept for the callers
/// that still reach it through the station.
library;

import 'package:pure_live/shared/utils/storage_reload.dart';

/// A controller's debounced re-read of a store key, the shared one.
typedef VodStorageReload = StorageReload;
