import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'sensitive_value_vault.dart';

/// MOB-05: writes that wait on this phone for the network (a chat message,
/// a provider's offer), per account, kept in the phone's secure store rather
/// than in plain preferences, where anyone reading the app's files read the
/// words and the prices. One vault entry holds every account's list; it is
/// read once at start-up, so a read is from memory and stays synchronous,
/// and each write is saved behind the one before it.
class SealedQueueStore {
  SealedQueueStore._(this._vault, this._vaultKey, this._entries);

  /// A store that lives only in memory (tests, and a phone whose secure
  /// store cannot be read: its waiting writes then last until the app
  /// closes, as nothing else can be done with them).
  SealedQueueStore.inMemory() : this._(null, '', {});

  final SensitiveValueVault? _vault;
  final String _vaultKey;
  final Map<String, List<Map<String, dynamic>>> _entries;
  Future<void> _saveTail = Future<void>.value();

  /// Reads [vaultKey] and moves into it what an older version kept in plain
  /// preferences under [legacyPrefix] (one key per account), then removes
  /// those plain keys.
  static Future<SealedQueueStore> open({
    required SensitiveValueVault vault,
    required String vaultKey,
    SharedPreferences? legacyPreferences,
    String? legacyPrefix,
  }) async {
    final entries = _decode(await _readOrNull(vault, vaultKey));
    final legacyKeys = legacyPreferences == null || legacyPrefix == null
        ? const <String>[]
        : [
            for (final key in legacyPreferences.getKeys())
              if (key.startsWith(legacyPrefix)) key,
          ];
    final store = SealedQueueStore._(vault, vaultKey, entries);
    if (legacyKeys.isEmpty) return store;
    for (final key in legacyKeys) {
      final owner = key.substring(legacyPrefix!.length);
      final legacy = _decodeList(legacyPreferences!.getString(key));
      // The secure copy is the newer one when both exist.
      if (legacy.isNotEmpty && !(entries[owner]?.isNotEmpty ?? false)) {
        entries[owner] = legacy;
      }
    }
    // The plain copies stay until a start-up can seal them.
    if (!await store._save()) return store;
    for (final key in legacyKeys) {
      await legacyPreferences!.remove(key);
    }
    return store;
  }

  List<Map<String, dynamic>> read(String owner) => [
    for (final item in _entries[owner] ?? const <Map<String, dynamic>>[])
      Map<String, dynamic>.from(item),
  ];

  /// A secure store that refuses the save leaves the writes in memory for
  /// this run; the chat and the offers go on as they would.
  Future<void> write(String owner, List<Map<String, dynamic>> items) async {
    if (items.isEmpty) {
      _entries.remove(owner);
    } else {
      _entries[owner] = [
        for (final item in items) Map<String, dynamic>.from(item),
      ];
    }
    await _save();
  }

  /// How many writes wait, every account together.
  int countAll() =>
      _entries.values.fold(0, (count, items) => count + items.length);

  Future<void> clearAll() async {
    _entries.clear();
    await _save();
  }

  /// Saves what is in memory now, behind the saves before it; false when
  /// the secure store refused it.
  Future<bool> _save() {
    final vault = _vault;
    if (vault == null) return Future<bool>.value(true);
    final value = _entries.isEmpty ? null : jsonEncode(_entries);
    final next = _saveTail.then((_) async {
      try {
        if (value == null) {
          await vault.delete(_vaultKey);
        } else {
          await vault.write(_vaultKey, value);
        }
        return true;
      } on Object {
        return false;
      }
    });
    _saveTail = next;
    return next;
  }

  static Future<String?> _readOrNull(SensitiveValueVault vault, String key) async {
    try {
      return await vault.read(key);
    } on Object {
      return null;
    }
  }

  static Map<String, List<Map<String, dynamic>>> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return {
        for (final entry in decoded.entries)
          if (entry.value is List)
            entry.key.toString(): [
              for (final item in entry.value as List)
                if (item is Map) Map<String, dynamic>.from(item),
            ],
      };
    } on FormatException {
      return {};
    }
  }

  static List<Map<String, dynamic>> _decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map) Map<String, dynamic>.from(item),
      ];
    } on FormatException {
      return const [];
    }
  }
}
