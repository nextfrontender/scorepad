import 'package:flutter_test/flutter_test.dart';
import 'package:fearless_falcons/data/local_json_database.dart';
import 'package:fearless_falcons/data/json_database_storage.dart';

void main() {
  late _MemoryJsonDatabaseStorage storage;
  late LocalJsonDatabase database;

  setUp(() async {
    storage = _MemoryJsonDatabaseStorage();
    database = await LocalJsonDatabase.open(storage: storage);
  });

  test('persists records and coalesces pending edits by record ID', () async {
    await database.put('matches', 'guest-match-1', {'runs': 12});
    await database.put('matches', 'guest-match-1', {'runs': 18});

    final reopened = await LocalJsonDatabase.open(storage: storage);
    final record = await reopened.read('matches', 'guest-match-1');

    expect(record?['data'], {'runs': 18});
    expect(record?['version'], 2);
    expect(reopened.pendingOperations(), hasLength(1));
    expect(reopened.pendingOperations().single.version, 2);
  });

  test('marks successfully uploaded records synced', () async {
    await database.put('fixtures', 'result-1', {'result': 'Won by 5 runs'});
    final transport = _RecordingTransport();

    final uploaded = await database.syncPending(transport);
    final record = await database.read('fixtures', 'result-1');

    expect(uploaded, 1);
    expect(transport.operations, hasLength(1));
    expect(record?['syncStatus'], 'synced');
    expect(database.pendingOperations(), isEmpty);
  });

  test('retains failed uploads for explicit retry', () async {
    await database.put('matches', 'match-1', {'runs': 2});

    await expectLater(
      database.syncPending(_FailingTransport()),
      throwsA(isA<StateError>()),
    );
    expect(database.pendingOperations(), isEmpty);

    await database.retryFailedOperations();
    expect(database.pendingOperations(), hasLength(1));
    expect(database.pendingOperations().single.attempts, 1);
  });
}

class _MemoryJsonDatabaseStorage implements JsonDatabaseStorage {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async {
    this.value = value;
  }
}

class _RecordingTransport implements JsonSyncTransport {
  final operations = <PendingSyncOperation>[];

  @override
  Future<void> upload(PendingSyncOperation operation) async {
    operations.add(operation);
  }
}

class _FailingTransport implements JsonSyncTransport {
  @override
  Future<void> upload(PendingSyncOperation operation) async {
    throw StateError('Test upload failure');
  }
}
