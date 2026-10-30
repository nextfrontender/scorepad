import 'json_database_storage.dart';

class PlatformJsonDatabaseStorage implements JsonDatabaseStorage {
  static Future<PlatformJsonDatabaseStorage> create() =>
      Future<PlatformJsonDatabaseStorage>.error(
        UnsupportedError('No local JSON storage is available on this platform.'),
      );

  @override
  Future<String?> read() => Future<String?>.error(
        UnsupportedError('No local JSON storage is available on this platform.'),
      );

  @override
  Future<void> write(String value) => Future<void>.error(
        UnsupportedError('No local JSON storage is available on this platform.'),
      );
}
