import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../../tool/merge_arb.dart';
import '../copy/copy_sources.dart' show dialectWords;

// D129 (docs/project/LANGUAGE.md): the app's words have one source. These
// hold it: the joined file is the parts' join, every word says where it
// shows, every word keeps the language's rules, and the words still typed
// inside the code only ever go down.

/// Words the language never writes (LANGUAGE.md §2, §6): dialect (the one
/// list, test/core/copy/copy_sources.dart), heavy officialese. Matched as
/// whole words.
const _banned = [
  ...dialectWords,
  'تبي',
  'يرجى',
  'الرجاء',
  'نرجو',
  'تعذّر',
  'تعذر',
  'مسكّر',
];

/// Latin letters allowed in a word the user reads (LANGUAGE.md §7).
const _latinAllowed = ['Google Play', 'WhatsApp', 'PDF'];

/// Files whose Arabic literals are data, not words the app says: place
/// names, the starter catalogs (written as data, moved by migration), and
/// the phone field's country names (D158).
const _dataFiles = {
  'lib/features/onboarding/data/yemen_administrative_fallback.dart',
  'lib/core/phone/phone_countries.dart',
};

/// The Arabic string literals still typed in lib/ outside lib/l10n. It may
/// only go down: each feature moved into lib/l10n/parts lowers it, and the
/// number is lowered with it in the same change.
///
/// D134 (Rashad, 2026-11-27): the approved home stays, so the home's own
/// words came back into the code (6872 before it, with the rejected home in
/// the arb parts). Still under the committed 7517. The home moves into the
/// arb parts when its turn comes (D129), and this goes down with it.
/// 2026-11-28: the day counts moved to the one tool (`arabicDays`).
/// 2026-11-29: the sign-in's words (D139) moved to parts/sign_in.arb.
/// 2026-11-29: the names of the queue's kinds of change moved to
/// parts/states.arb (`pendingChangeKind`, audit MOB-16).
/// 2026-12-05: «اخرج من حسابك» (one key for «حسابي» and the door, NEW-957)
/// and the provider's joining-step count (NEW-965) moved to sign_in.arb.
/// 2026-12-05: D158 took «نقبل الأرقام اليمنية فقط حاليًا» away.
/// 2026-12-05 (D173): the short figures' scale words («مليون», «ألف») left
/// the code with them.
/// 2026-12-05 (D177): the guests tab's new words went to parts/guests.arb,
/// and the occasions door's changing line left the code. Then the rows'
/// states (G8): «أكّدوا الحضور» went to parts/guests.arb, the row's spoken
/// line is joined once, and «بدون مجموعة» is one constant on the list.
/// 2026-12-05 (NEW-963): a membership's one name moved to account.arb
/// (`accountMemberName`, `accountMemberYou`), and the role words each entry
/// typed for itself left with it.
/// 2026-12-05 (NEW-968): the providers tab's words of the wedding and its
/// item, said in the reader's voice, moved to providers.arb; «للاطلاع فقط»
/// gave way to the viewer's one name.
/// 2026-12-05 (D174 B4): the estimates' «if» no longer names a promise (two
/// lines gone), and «لا شيء عليك حتى العرس» went to parts/money_items.arb.
/// 2026-12-06 (RA-MO-97): the start's failure screen moved to sign_in.arb
/// with its two new buttons.
/// 2026-12-06 (D185): «خطتك جاهزة» takes the questions' back bar, so its own
/// typed «رجوع» is gone.
/// 2026-12-06 (D174 B6-B8, B11): the money tab's heroes and the summary's
/// lines took their words from parts/money_tab.arb; the green card, «الصورة
/// كاملة», «يحتاج انتباهك», the late card and the old budget box left.
/// 2026-12-06 (D174 B9): «من أين» reads «معك» from the server; the phone's
/// own sum and its «صرفت منه» line left.
/// 2026-12-06 (D174 B5): the mahr's «needs a connection» reason left (it
/// waits on the phone now); its deferred part's words are in money_tab.arb.
/// 2026-12-06 (D174 B12): the agreement picker's «بقي عليه مبلغ» left; a
/// hidden remainder keeps its line with the one mark.
/// 2026-12-06: the tasks tab's «… خلال أسبوع» took its words from
/// parts/tasks.arb (tasksThisWeek), with «مهمتان» for two.
/// 2026-12-06: «اليوم / أمس» of a past day has one implementation
/// (arabicWhenDay); the bookings' and the sharing's copies left.
/// 2026-12-07 (D190): Codex's help screen took its words from
/// parts/support.arb, and the account photo's label from account.arb.
/// 2026-12-08 (D194): the sign-up password's words in parts/sign_in.arb;
/// (D195) the fixed «الأسعار بالريال اليمني» lines gave way to the
/// currency chips. (D199) The payments page's «المدفوع كله» in
/// money_tab.arb.
const _literalsLeft = 7042;

void main() {
  test('app_ar.arb is the join of lib/l10n/parts', () {
    final joined = mergeArbParts(Directory('lib/l10n/parts'));
    final current = File('lib/l10n/app_ar.arb').readAsStringSync();
    expect(
      jsonDecode(current),
      joined,
      reason: 'run `dart run tool/merge_arb.dart`, then `flutter gen-l10n`',
    );
  });

  test('every word keeps the language\'s rules', () {
    final arb =
        jsonDecode(File('lib/l10n/app_ar.arb').readAsStringSync())
            as Map<String, dynamic>;
    final problems = <String>[];
    for (final entry in arb.entries) {
      if (entry.key.startsWith('@')) continue;
      final value = entry.value as String;
      // The ICU frame (select/plural names, each case's label: `female{`,
      // `masculine{`, `=1{`, `cost_payment{`) is not the user's text.
      final words = value
          .replaceAll(RegExp(r'\{\s*\w+\s*,\s*(select|plural)\s*,'), '')
          .replaceAll(RegExp(r'(=\d+|\b[A-Za-z][A-Za-z_]*)\{'), '');
      for (final word in _banned) {
        if (RegExp('(^|[^؀-ۿ])$word(\$|[^؀-ۿ])').hasMatch(words)) {
          problems.add('${entry.key}: «$word»');
        }
      }
      var latin = words;
      for (final allowed in _latinAllowed) {
        latin = latin.replaceAll(allowed, '');
      }
      // Placeholders ({gender}, {count}) are the code's, not the user's.
      latin = latin.replaceAll(RegExp(r'\{\w+\}'), '');
      if (RegExp('[A-Za-z]').hasMatch(latin)) {
        problems.add('${entry.key}: Latin letters');
      }
      if (RegExp('[٠-٩]').hasMatch(words)) {
        problems.add('${entry.key}: Indic digits');
      }
      if (RegExp(r'ر\.س|SAR|USD|\$').hasMatch(words)) {
        problems.add('${entry.key}: a currency other than ر.ي');
      }
    }
    expect(problems, isEmpty);
  });

  test('a word that takes the reader\'s form names both', () {
    final arb =
        jsonDecode(File('lib/l10n/app_ar.arb').readAsStringSync())
            as Map<String, dynamic>;
    for (final entry in arb.entries) {
      if (entry.key.startsWith('@')) continue;
      final value = entry.value as String;
      if (!value.contains('{gender, select,')) continue;
      expect(value, contains('female{'), reason: entry.key);
      expect(value, contains('other{'), reason: entry.key);
    }
  });

  test('the Arabic words still typed in the code only go down', () {
    final count = arabicLiteralsLeft(Directory('lib'));
    expect(
      count,
      lessThanOrEqualTo(_literalsLeft),
      reason: 'new words go in lib/l10n/parts, not in the code',
    );
    expect(
      count,
      _literalsLeft,
      reason: 'fewer are left: lower _literalsLeft to $count',
    );
  });
}

/// Arabic string literals in lib/**/*.dart, outside lib/l10n and the data
/// files, on lines that are not comments.
int arabicLiteralsLeft(Directory lib) {
  final literal = RegExp(
    "'([^'\\\\\\n]|\\\\.)*'"
    '|'
    '"([^"\\\\\\n]|\\\\.)*"',
  );
  final arabic = RegExp('[؀-ۿ]');
  var count = 0;
  for (final file in lib.listSync(recursive: true).whereType<File>()) {
    final path = file.path.replaceAll('\\', '/');
    if (!path.endsWith('.dart')) continue;
    if (path.contains('lib/l10n/')) continue;
    if (_dataFiles.any(path.endsWith)) continue;
    for (final line in const LineSplitter().convert(file.readAsStringSync())) {
      final code = line.trimLeft();
      if (code.startsWith('//')) continue;
      for (final match in literal.allMatches(code)) {
        if (arabic.hasMatch(match.group(0)!)) count++;
      }
    }
  }
  return count;
}
