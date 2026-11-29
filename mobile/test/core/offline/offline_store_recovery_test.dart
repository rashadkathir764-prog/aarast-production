import 'package:aarast_mobile/core/offline/offline_database_key_vault.dart';
import 'package:aarast_mobile/core/offline/offline_store_recovery.dart';
import 'package:flutter_test/flutter_test.dart';

// Audit MOB-02 (RA-MO-345): a lost key left the app shut on that phone. A
// key made afresh never opens the old file, and the open failed on every
// launch with nothing to do but clear the app's data by hand.
void main() {
  test('a file with no key behind it starts over; a kept key keeps it', () {
    expect(offlineStoreOrphaned(keyExisted: false, fileExists: true), isTrue);
    expect(offlineStoreOrphaned(keyExisted: true, fileExists: true), isFalse);
    expect(offlineStoreOrphaned(keyExisted: false, fileExists: false), isFalse);
  });

  test('only a file the key cannot read is reset, not any failure', () {
    expect(
      offlineStoreUnreadable(
        Exception(
          'DatabaseException(file is not a database: , while compiling: '
          'select count(*) from sqlite_master;)',
        ),
      ),
      isTrue,
    );
    expect(offlineStoreUnreadable(Exception('SQLITE_NOTADB')), isTrue);
    expect(offlineStoreUnreadable(Exception('database or disk is full')), isFalse);
    expect(offlineStoreUnreadable(StateError('database is locked')), isFalse);
  });

  test('the vault says whether the phone still holds the key', () async {
    final store = _MemoryStore();
    final vault = OfflineDatabaseKeyVault(store: store);
    expect(await vault.hasKey(), isFalse);
    await vault.readOrCreate();
    expect(await vault.hasKey(), isTrue);
  });
}

class _MemoryStore implements OfflineSecretStore {
  final Map<String, String> _values = {};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;
}
