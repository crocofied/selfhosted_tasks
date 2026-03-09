// Conditionally exports the right LocalDb implementation.
// On web: no-op stub (data lives only in API).
// On Android/mobile: sqflite-backed local database.
export 'local_db_stub.dart'
    if (dart.library.io) 'local_db_mobile.dart';
