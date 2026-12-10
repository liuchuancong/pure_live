/// The playback kernel: the chosen backend, the process-wide engine, the OS
/// media session, the iOS picture-in-picture lifecycle and the room's leave
/// verb.
library;

export 'audio/audio_arbiter.dart';
export 'backend/player_backend_providers.dart';
export 'ingest/live_ingest.dart';
export 'kernel/player_providers.dart';
export 'media_session/media_session_providers.dart';
export 'pip/system_pip_lifecycle.dart';
export 'room_leave/room_leave_provider.dart';
