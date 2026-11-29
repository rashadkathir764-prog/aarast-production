import 'package:aarast_mobile/core/storage/sensitive_value_vault.dart';

/// The phone's secure store, in memory: what was sealed, by key.
class MemorySensitiveValueVault implements SensitiveValueVault {
  final Map<String, String> values = <String, String>{};

  /// When set, every read and write fails, as a secure store that cannot be
  /// opened does.
  bool broken = false;

  @override
  Future<void> delete(String key) async {
    if (broken) throw StateError('secure store unavailable');
    values.remove(key);
  }

  @override
  Future<String?> read(String key) async {
    if (broken) throw StateError('secure store unavailable');
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (broken) throw StateError('secure store unavailable');
    values[key] = value;
  }
}
