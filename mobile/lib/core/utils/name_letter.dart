import 'package:flutter/widgets.dart' show StringCharacters;

/// Words that name a person by their place in the family: the article is
/// theirs, not the person's («الوالد» و).
const _kin = {
  'الوالد', 'الوالدة', 'الأب', 'الأم', 'العريس', 'العروس', 'العروسة', //
  'الأهل',
  'الأخ', 'الأخت', 'العم', 'العمة', 'الخال', 'الخالة', 'الجد', 'الجدة',
};

/// Titles before a name: the letter is the name's («الحاج محمد» م).
const _titles = {
  'الحاج', 'الحاجة', 'الشيخ', 'الأستاذ', 'الأستاذة', 'الدكتور', //
  'الدكتورة', 'المهندس', 'المهندسة', 'الأخ', 'الأخت',
};

/// The avatar's letter for a name, one rule for every avatar in the app.
/// A name keeps its own first letter («الهام» ا، «الياس» ا); the article is
/// dropped only from a word of kinship («الوالد» و، «العروسة» ع), and a
/// title gives way to the name after it («الحاج محمد» م). RA-MO-75: «ال»
/// was dropped from any name, and the guests' avatars had their own rule.
String nameLetter(String name, {String empty = '؟'}) {
  final words = name.trim().split(RegExp(r'\s+'));
  final first = words.first;
  if (first.isEmpty) return empty;
  if (words.length > 1 && _titles.contains(first)) {
    return nameLetter(words.skip(1).join(' '), empty: empty);
  }
  final word = _kin.contains(first) ? first.substring(2) : first;
  return word.characters.first;
}

/// D177: the two letters a guest's avatar shows («أحمد محمد الحيمي» أ م):
/// the name's letter by [nameLetter]'s rule, then the first letter of the
/// word after it; one letter for a name of one word. The second word is
/// most often the family's («أحمد الحمدي» أ ح): its article is not its
/// letter.
String nameInitials(String name, {String empty = '؟'}) {
  var words = name.trim().split(RegExp(r'\s+'));
  if (words.first.isEmpty) return empty;
  if (words.length > 1 && _titles.contains(words.first)) {
    words = words.sublist(1);
  }
  final first = nameLetter(words.join(' '), empty: empty);
  if (words.length < 2) return first;
  final second = words[1];
  final next = second.startsWith('ال') && second.characters.length > 3
      ? second.substring(2)
      : second;
  return '$first ${next.characters.first}';
}

/// The name a greeting says («أهلًا محمد»): the first word of [name], or
/// nothing when that word names a role or kinship, not the person
/// (RA-MO-335: «أهلًا العريس», from a start whose «ايش اسمك؟» was answered
/// «العريس»). The greeting then says «أهلًا بك», as with no name.
String greetingName(String name) {
  final first = name.trim().split(RegExp(r'\s+')).first;
  return _kin.contains(first) ? '' : first;
}
