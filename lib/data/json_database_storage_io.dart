import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'json_database_storage.dart';

class PlatformJsonDatabaseStorage implements JsonDatabaseStorage {
  PlatformJsonDatabaseStorage(this._file);

  static const fileName = 'cricket_club_database.json';

  final File _file;

  static Future<PlatformJsonDatabaseStorage> create() async {
    final directory = await getApplicationSupportDirectory();
    await directory.create(recursive: true);
    return PlatformJsonDatabaseStorage(
      File('${directory.path}${Platform.pathSeparator}$fileName'),
    );
  }

  @override
  Future<String?> read() async {
    if (!await _file.exists()) return null;
    return _file.readAsString();
  }

  @override
  Future<void> write(String value) async {
    final temporaryFile = File('${_file.path}.tmp');
    await temporaryFile.writeAsString(value, flush: true);
    await temporaryFile.rename(_file.path);
  }
}
