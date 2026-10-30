import 'package:web/web.dart' as web;

import 'json_database_storage.dart';

class PlatformJsonDatabaseStorage implements JsonDatabaseStorage {
  static const storageKey = 'cricket_club_database.json';

  static Future<PlatformJsonDatabaseStorage> create() async =>
      PlatformJsonDatabaseStorage();

  @override
  Future<String?> read() async => web.window.localStorage.getItem(storageKey);

  @override
  Future<void> write(String value) async {
    web.window.localStorage.setItem(storageKey, value);
  }
}
