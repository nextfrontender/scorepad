abstract interface class JsonDatabaseStorage {
  Future<String?> read();
  Future<void> write(String value);
}
