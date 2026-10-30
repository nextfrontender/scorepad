import 'dart:async';
import 'dart:convert';

import 'json_database_storage.dart';
import 'json_database_storage_stub.dart'
    if (dart.library.io) 'json_database_storage_io.dart'
    if (dart.library.js_interop) 'json_database_storage_web.dart'
    as platform_storage;

enum SyncOperationStatus { pending, failed }

class PendingSyncOperation {
  const PendingSyncOperation({
    required this.id,
    required this.collection,
    required this.entityId,
    required this.operation,
    required this.version,
    required this.payload,
    required this.status,
    required this.attempts,
  });

  final String id;
  final String collection;
  final String entityId;
  final String operation;
  final int version;
  final Map<String, dynamic> payload;
  final SyncOperationStatus status;
  final int attempts;

  factory PendingSyncOperation.fromJson(Map<String, dynamic> json) =>
      PendingSyncOperation(
        id: json['id'] as String,
        collection: json['collection'] as String,
        entityId: json['entityId'] as String,
        operation: json['operation'] as String,
        version: json['version'] as int,
        payload: Map<String, dynamic>.from(json['payload'] as Map),
        status: SyncOperationStatus.values.byName(json['status'] as String),
        attempts: json['attempts'] as int? ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'collection': collection,
        'entityId': entityId,
        'operation': operation,
        'version': version,
        'payload': payload,
        'status': status.name,
        'attempts': attempts,
      };
}

abstract interface class JsonSyncTransport {
  Future<void> upload(PendingSyncOperation operation);
}

class LocalJsonDatabase {
  LocalJsonDatabase._(this._storage);
  LocalJsonDatabase.inMemory() : _storage = null;

  static const schemaVersion = 1;
  static const fileName = 'cricket_club_database.json';

  final JsonDatabaseStorage? _storage;
  Map<String, dynamic> _document = _emptyDocument();
  Future<void> _writeQueue = Future<void>.value();

  static Map<String, dynamic> _emptyDocument() => {
        'schemaVersion': schemaVersion,
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
        'collections': <String, dynamic>{},
        'outbox': <dynamic>[],
      };

  static Future<LocalJsonDatabase> open({
    JsonDatabaseStorage? storage,
  }) async {
    final database = LocalJsonDatabase._(
      storage ?? await platform_storage.PlatformJsonDatabaseStorage.create(),
    );
    await database._load();
    return database;
  }

  Future<void> _load() async {
    final contents = await _storage!.read();
    if (contents == null) {
      _document = _emptyDocument();
      await _save();
      return;
    }

    final decoded = jsonDecode(contents);
    if (decoded is! Map<String, dynamic> ||
        decoded['schemaVersion'] != schemaVersion ||
        decoded['collections'] is! Map ||
        decoded['outbox'] is! List) {
      throw const FormatException(
        'The local database has an unsupported or invalid format.',
      );
    }
    _document = decoded;
  }

  Future<Map<String, dynamic>?> read(String collection, String id) async {
    final record = _collection(collection)[id];
    if (record == null || record is! Map || record['deleted'] == true) {
      return null;
    }
    return Map<String, dynamic>.from(record);
  }

  Future<List<Map<String, dynamic>>> readAll(String collection) async {
    return _collection(collection)
        .values
        .whereType<Map>()
        .where((record) => record['deleted'] != true)
        .map((record) => Map<String, dynamic>.from(record))
        .toList(growable: false);
  }

  Future<void> put(
    String collection,
    String id,
    Map<String, dynamic> data, {
    bool queueSync = true,
  }) async {
    if (collection.trim().isEmpty || id.trim().isEmpty) {
      throw ArgumentError('Collection and record ID must not be empty.');
    }

    final decodedData = jsonDecode(jsonEncode(data));
    if (decodedData is! Map<String, dynamic>) {
      throw ArgumentError('Record data must be a JSON object.');
    }
    final records = _collection(collection);
    final previous = records[id];
    final now = DateTime.now().toUtc().toIso8601String();
    final version =
        previous is Map ? (previous['version'] as int? ?? 0) + 1 : 1;
    final record = <String, dynamic>{
      'id': id,
      'collection': collection,
      'createdAt': previous is Map ? previous['createdAt'] : now,
      'updatedAt': now,
      'version': version,
      'deleted': false,
      'syncStatus': queueSync ? 'pending' : 'synced',
      'data': decodedData,
    };
    records[id] = record;
    if (queueSync) {
      _enqueue(collection, id, 'upsert', version, record);
    }
    await _save();
  }

  Future<void> delete(
    String collection,
    String id, {
    bool queueSync = true,
  }) async {
    final records = _collection(collection);
    final previous = records[id];
    if (previous is! Map) return;
    final now = DateTime.now().toUtc().toIso8601String();
    final version = (previous['version'] as int? ?? 0) + 1;
    final record = <String, dynamic>{
      ...Map<String, dynamic>.from(previous),
      'updatedAt': now,
      'version': version,
      'deleted': true,
      'syncStatus': queueSync ? 'pending' : 'synced',
    };
    records[id] = record;
    if (queueSync) {
      _enqueue(collection, id, 'delete', version, record);
    }
    await _save();
  }

  List<PendingSyncOperation> pendingOperations() {
    return (_document['outbox'] as List)
        .whereType<Map>()
        .map((entry) => PendingSyncOperation.fromJson(
              Map<String, dynamic>.from(entry),
            ))
        .where((entry) => entry.status != SyncOperationStatus.failed)
        .toList(growable: false);
  }

  Future<void> retryFailedOperations() async {
    for (final entry in _document['outbox'] as List) {
      if (entry is Map && entry['status'] == SyncOperationStatus.failed.name) {
        entry['status'] = SyncOperationStatus.pending.name;
      }
    }
    await _save();
  }

  Future<int> syncPending(JsonSyncTransport transport) async {
    var completed = 0;
    while (true) {
      final next = pendingOperations().firstOrNull;
      if (next == null) return completed;

      try {
        await transport.upload(next);
      } catch (_) {
        await _markFailed(next.id);
        rethrow;
      }
      await _markSynced(next);
      completed++;
    }
  }

  Map<String, dynamic> _collection(String name) {
    final collections = _document['collections'] as Map<String, dynamic>;
    final collection = collections.putIfAbsent(name, () => <String, dynamic>{});
    if (collection is! Map<String, dynamic>) {
      throw FormatException('Invalid local collection "$name".');
    }
    return collection;
  }

  void _enqueue(
    String collection,
    String id,
    String operation,
    int version,
    Map<String, dynamic> payload,
  ) {
    final outbox = _document['outbox'] as List;
    outbox.removeWhere(
      (entry) =>
          entry is Map &&
          entry['collection'] == collection &&
          entry['entityId'] == id,
    );
    outbox.add({
      'id': '$collection:$id',
      'collection': collection,
      'entityId': id,
      'operation': operation,
      'version': version,
      'payload': payload,
      'status': SyncOperationStatus.pending.name,
      'attempts': 0,
    });
  }

  Future<void> _markSynced(PendingSyncOperation operation) async {
    final outbox = _document['outbox'] as List;
    outbox.removeWhere(
      (entry) => entry is Map && entry['id'] == operation.id,
    );
    final current = _collection(operation.collection)[operation.entityId];
    if (current is Map && current['version'] == operation.version) {
      current['syncStatus'] = 'synced';
    }
    await _save();
  }

  Future<void> _markFailed(String operationId) async {
    for (final entry in _document['outbox'] as List) {
      if (entry is Map && entry['id'] == operationId) {
        entry['status'] = SyncOperationStatus.failed.name;
        entry['attempts'] = (entry['attempts'] as int? ?? 0) + 1;
        break;
      }
    }
    await _save();
  }

  Future<void> _save() {
    final storage = _storage;
    if (storage == null) return Future<void>.value();
    final operation = _writeQueue.then((_) async {
      _document['updatedAt'] = DateTime.now().toUtc().toIso8601String();
      await storage.write(jsonEncode(_document));
    });
    _writeQueue = operation;
    return operation;
  }
}
