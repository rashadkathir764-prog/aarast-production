/// A line of facts read as one («بعد 5 أيام · الدفعة الثانية · على الوالد»)
/// breaks only between its facts, never inside a short one: a narrow phone
/// left «على» at a line's end and «الوالد» alone on the next.
///
/// A fact of up to three words keeps its spaces from breaking (no-break
/// spaces, as an amount does, D118); a longer one, a name or a note, still
/// wraps, so it is never cut. The « · » stays with the fact before it, so a
/// line never starts with it. Empty facts are left out.
///
/// The one implementation: every on-screen « · » line goes through it. A
/// text that leaves the app (a WhatsApp message) keeps plain spaces.
String factsLine(Iterable<String> facts) => [
  for (final fact in facts)
    if (fact.trim().isNotEmpty) _keepTogether(fact.trim()),
].join(_separator);

/// What [factsLine] puts between two facts: a no-break space before the dot,
/// an ordinary one after it, the only place the line may break.
const _separator = '\u{a0}· ';

/// A fact that is itself a facts line (a request's line inside a row's) is
/// kept as built: its own facts are already together, and its breaks after
/// each dot must stay breaks.
String _keepTogether(String fact) {
  if (fact.contains(_separator)) return fact;
  return fact.split(' ').length <= _shortFactWords
      ? fact.replaceAll(' ', '\u{a0}')
      : fact;
}

/// The longest fact kept on one line: «بعد 21 يومًا», «الباقي يوم العقد».
const _shortFactWords = 3;
