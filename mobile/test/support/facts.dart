import 'package:aarast_mobile/core/utils/facts_line.dart';

/// A test's expected « · » line written as a person reads it
/// ('بعد 5 أيام · على الوالد'), turned into the text the screen draws:
/// the app's own [factsLine], so a test never copies its spacing rule.
String facts(String line) => factsLine(line.split(' · '));
