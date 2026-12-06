import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_text_scale.dart';
import '../support/screen_reader.dart';

// Flutter's accessibility guidelines on the screens Codex changed
// (phase/product-ux-quality), at the phone size 360x800 and at the project's
// judging text scale 1.3. Every guideline is run on its own so one failing
// guideline does not hide the others; each result prints one `A11Y` line.

/// The text scales the screens are judged at.
const a11yScales = <double>[1.0, 1.3];

/// 360x800 logical points at pixel ratio 1.
void phoneSize(WidgetTester tester, {double width = 360, double height = 800}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height);
  addTearDown(tester.view.reset);
}

/// The app's root as the tests know it: Arabic, right to left, the real
/// theme and the text scale the app would give a screen.
Widget a11yApp({required Widget home, required double scale}) {
  return MaterialApp(
    theme: AppTheme.light(),
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: appTextScaler(scale)),
      child: child!,
    ),
    home: home,
  );
}

/// Runs the four guidelines on the screen as it is now and returns the ones
/// that failed (`name: first line of the reason`).
Future<List<String>> runGuidelines(
  WidgetTester tester,
  String screen,
  double scale,
) async {
  final guidelines = <String, AccessibilityGuideline>{
    'androidTapTarget': androidTapTargetGuideline,
    'iOSTapTarget': iOSTapTargetGuideline,
    'labeledTapTarget': labeledTapTargetGuideline,
    'textContrast': textContrastGuideline,
  };
  final failures = <String>[];
  for (final entry in guidelines.entries) {
    try {
      await expectLater(tester, meetsGuideline(entry.value));
      // ignore: avoid_print
      print('A11Y PASS $screen @$scale ${entry.key}');
    } on TestFailure catch (error) {
      final reason = (error.message ?? '').replaceAll('\n', ' | ');
      // Only the nodes and their sizes: the rects and the sizes found.
      final nodes = RegExp(
        r'Rect\.fromLTRB\([^)]*\)|but found Size\([^)]*\)',
      ).allMatches(reason).map((m) => m.group(0)).join(' ');
      final short = reason.length > 160
          ? '${reason.substring(0, 160)} ... $nodes'
          : reason;
      // ignore: avoid_print
      print('A11Y FAIL $screen @$scale ${entry.key}: $short');
      failures.add('$screen @$scale ${entry.key}: $short');
    }
  }
  // RA-MO-361: no button a screen reader cannot press.
  try {
    expectEveryButtonActs();
    // ignore: avoid_print
    print('A11Y PASS $screen @$scale everyButtonActs');
  } on TestFailure catch (error) {
    final reason = (error.message ?? '').replaceAll('\n', ' | ');
    // ignore: avoid_print
    print('A11Y FAIL $screen @$scale everyButtonActs: $reason');
    failures.add('$screen @$scale everyButtonActs: $reason');
  }
  return failures;
}
