import 'dart:async';

import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/features/settings/data/settings_api.dart';
import 'package:aarast_mobile/features/settings/models/user_settings.dart';
import 'package:aarast_mobile/features/settings/providers/settings_provider.dart';
import 'package:flutter_test/flutter_test.dart';

// Review 2026-12-09: a read asked before a save answered after it, with the
// old values, and the switch he had just saved went back.
void main() {
  test('a read asked before a save does not undo it', () async {
    final api = _SlowReadApi();
    final settings = SettingsProvider(api);
    // The first read settles the page.
    api.answerAtOnce = true;
    await settings.loadSettings();
    expect(settings.settings?.taskRemindersEnabled, isTrue);

    api.answerAtOnce = false;
    final reading = settings.loadSettings();
    settings.updateDraft(_settings(taskReminders: false));
    expect(await settings.saveSettings(), isTrue);
    api.release();
    await reading;

    expect(settings.settings?.taskRemindersEnabled, isFalse);
    expect(settings.draft?.taskRemindersEnabled, isFalse);
  });
}

UserSettings _settings({required bool taskReminders}) => UserSettings.fromJson({
  'id': 'settings-1',
  'userId': 'user-1',
  'pushEnabled': true,
  'taskRemindersEnabled': taskReminders,
  'paymentRemindersEnabled': true,
  'providerMessagesEnabled': true,
});

class _SlowReadApi extends SettingsApi {
  _SlowReadApi() : super(ApiClient(tokenProvider: () async => null));

  bool answerAtOnce = true;
  final _held = Completer<void>();
  void release() => _held.complete();

  @override
  Future<UserSettings?> cachedSettings() async => null;

  @override
  Future<UserSettings> getSettings() async {
    if (!answerAtOnce) await _held.future;
    return _settings(taskReminders: true);
  }

  @override
  Future<UserSettings> updateSettings(UserSettings settings) async => settings;
}
