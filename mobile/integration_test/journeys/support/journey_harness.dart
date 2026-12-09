// Real-app journey walks (docs/qa/JOURNEY_WALKS.md).
//
// Boots the actual application through `lib/main.dart` (real providers, real
// ApiClient, real local backend), signs in with a demo account the way a
// person does, and saves a PNG plus the visible text of every screen visited.
//
// Each step is a soft assertion: a failing step is recorded with its reason
// and screenshot, the walk goes on where it can, and the test fails at the end
// if any step failed. A failing step is a finding, not a harness bug.
//
// Inputs (all through --dart-define, nothing is stored in the repository):
//   AARAST_API_BASE_URL  the local API, e.g. http://127.0.0.1:3215
//   DEMO_PASSWORD        the password the demo seed was run with
//   AARAST_WALKS_DIR     where the screenshots and reports are written
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:aarast_mobile/core/experience_v3/aarast_journey.dart'
    show JourneyTextField;
import 'package:aarast_mobile/core/experience_v3/aarast_journey_money_hero.dart'
    show JourneyMoneyHero;
import 'package:aarast_mobile/features/notifications/notifications_api.dart'
    show NotificationsProvider, resolveNotificationRouteTarget;
import 'package:aarast_mobile/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const demoPassword = String.fromEnvironment('DEMO_PASSWORD');
const walksDirectory = String.fromEnvironment('AARAST_WALKS_DIR');
const apiBaseUrl = String.fromEnvironment('AARAST_API_BASE_URL');

/// The dev OTP code of the local API (`AUTH_OTP_MODE=dev`).
const devOtpCode = '123456';

/// The phone the designs are drawn for.
const phoneSurface = Size(390, 844);

/// A narrower phone or a larger text for one run (AGENTS.md: every screen
/// works at 320 and 420 and at 1.3), passed by walks.ps1 from
/// AARAST_WALK_WIDTH and AARAST_WALK_TEXT_SCALE. Empty keeps [phoneSurface]
/// and the machine's own text size.
const _walkWidth = String.fromEnvironment('AARAST_WALK_WIDTH');
const _walkTextScale = String.fromEnvironment('AARAST_WALK_TEXT_SCALE');

Size get walkSurface {
  final width = double.tryParse(_walkWidth);
  return width == null ? phoneSurface : Size(width, phoneSurface.height);
}

enum StepResult { pass, fail }

class WalkStep {
  WalkStep(this.number, this.id, this.title);

  final int number;
  final String id;
  final String title;
  StepResult result = StepResult.pass;
  final List<String> problems = [];
  final List<String> notes = [];
  String? screenshot;

  Map<String, Object?> toJson() => {
    'number': number,
    'id': id,
    'title': title,
    'result': result.name,
    'problems': problems,
    'notes': notes,
    'screenshot': screenshot,
  };
}

/// One walk of one journey: its steps, screenshots and report.
class JourneyWalk {
  JourneyWalk(this.tester, this.journey);

  final WidgetTester tester;
  final String journey;
  final List<WalkStep> steps = [];
  WalkStep? _current;
  int _shot = 0;
  ErrorWidgetBuilder? _errorWidgetBuilder;
  void Function(FlutterErrorDetails)? _flutterErrorHandler;

  Directory get _dir {
    final root = walksDirectory.isEmpty
        ? '${Directory.systemTemp.path}${Platform.pathSeparator}aarast-walks'
        : walksDirectory;
    return Directory('$root${Platform.pathSeparator}$journey');
  }

  // ---------------------------------------------------------------- boot

  /// Starts the real app from a clean phone: no session, no saved plan.
  /// With [keepLocalData] (D85) the phone keeps what the previous walk left
  /// on it: the session and the plan's copy, as a phone that lost the
  /// server would.
  Future<void> boot({bool keepLocalData = false}) async {
    final dir = _dir;
    if (dir.existsSync()) dir.deleteSync(recursive: true);
    dir.createSync(recursive: true);
    if (demoPassword.isEmpty) {
      throw StateError(
        'Pass --dart-define=DEMO_PASSWORD=<the password the demo seed used>.',
      );
    }
    if (apiBaseUrl.isEmpty) {
      throw StateError(
        'Pass --dart-define=AARAST_API_BASE_URL=http://127.0.0.1:3215.',
      );
    }
    if (!keepLocalData) {
      final preferences = await SharedPreferences.getInstance();
      await preferences.clear();
      try {
        await const FlutterSecureStorage().deleteAll();
      } on Object catch (error) {
        // ignore: avoid_print
        print('WALK $journey secure storage not cleared: $error');
      }
    }
    await tester.binding.setSurfaceSize(walkSurface);
    final textScale = double.tryParse(_walkTextScale);
    if (textScale != null) {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
    }
    _errorWidgetBuilder = ErrorWidget.builder;
    _flutterErrorHandler = FlutterError.onError;
    await app.main();
    await settle(seconds: 4);
  }

  // ------------------------------------------------------------ waiting

  /// Pumps real frames for [seconds] (the network is real, so time is too).
  Future<void> settle({double seconds = 1.5}) async {
    final end = DateTime.now().add(
      Duration(milliseconds: (seconds * 1000).round()),
    );
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Pumps until [finder] shows or [seconds] pass. True when it showed.
  Future<bool> waitFor(Finder finder, {double seconds = 15}) async {
    final end = DateTime.now().add(
      Duration(milliseconds: (seconds * 1000).round()),
    );
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 100));
      if (finder.evaluate().isNotEmpty) {
        await settle(seconds: 0.8);
        return true;
      }
    }
    return false;
  }

  // ------------------------------------------------------------ finders

  Finder text(String value) {
    // Nonbreaking spaces and bidi isolates change layout, not the amount or
    // words a person reads. Keep every digit and punctuation exact.
    final pattern = RegExp.escape(value).replaceAllMapped(
      RegExp(r'\s+'),
      (_) => r'[\s\u00a0\u202f\u200e\u200f\u2066-\u2069]+',
    );
    return find.textContaining(RegExp(pattern), findRichText: true);
  }

  bool sees(String value) => text(value).evaluate().isNotEmpty;

  /// Every text on screen, top to bottom, as a person would read it.
  List<String> visibleTexts() {
    final seen = <String>[];
    for (final element in find.byType(RichText).evaluate()) {
      final widget = element.widget as RichText;
      final value = widget.text.toPlainText().trim();
      if (value.isEmpty) continue;
      // Icon glyphs are private-use characters, not words.
      if (value.runes.every((r) => r >= 0xE000 && r <= 0xF8FF)) continue;
      seen.add(value.replaceAll('\n', ' '));
    }
    for (final element in find.byType(EditableText).evaluate()) {
      final widget = element.widget as EditableText;
      final value = widget.controller.text.trim();
      if (value.isNotEmpty && !widget.obscureText) seen.add('[حقل] $value');
    }
    return seen;
  }

  // ------------------------------------------------------------- steps

  /// One step a person takes. [body] navigates and checks; a thrown error or
  /// a [expectSee] miss marks the step FAIL without stopping the walk.
  Future<void> step(
    String id,
    String title,
    Future<void> Function() body, {
    bool screenshot = true,
  }) async {
    final step = WalkStep(steps.length + 1, id, title);
    steps.add(step);
    _current = step;
    try {
      await body();
    } on Object catch (error, stack) {
      step.result = StepResult.fail;
      step.problems.add('توقف الخطوة: ${_short(error)}');
      // «Bad state: No element» alone named no line (2026-12-09): the
      // frames that are the walk's or the app's own say where it threw.
      final frames = stack.toString().split('\n');
      final mine = frames.where(
        (line) =>
            line.contains('aarast_mobile/') ||
            line.contains('integration_test/journeys'),
      );
      final own = (mine.isEmpty ? frames : mine).take(8);
      // ignore: avoid_print
      print('WALK $journey $id STACK\n${own.join('\n')}');
    }
    if (screenshot) {
      try {
        step.screenshot = await capture(id);
      } on Object catch (error) {
        step.notes.add('ما انحفظت الصورة: ${_short(error)}');
      }
    }
    _current = null;
    // ignore: avoid_print
    print(
      'WALK $journey ${step.number.toString().padLeft(2, '0')} $id '
      '${step.result.name.toUpperCase()}'
      '${step.problems.isEmpty ? '' : ' :: ${step.problems.join(' | ')}'}',
    );
  }

  void fail(String problem) {
    final step = _current;
    if (step == null) throw StateError(problem);
    step.result = StepResult.fail;
    step.problems.add(problem);
  }

  void note(String value) => _current?.notes.add(value);

  // Test-only state cleared by boot(), preserved only by the offline walk.
  static const _offlineMoneyKey = '__aarast_walks_money_before_disconnect';

  Future<void> rememberMoneyHero() async {
    final shown = _moneyHeroShown();
    final figure = num.tryParse(
      shown?.figure.replaceAll(RegExp(r'[^0-9.]'), '') ?? '',
    );
    if (shown == null ||
        figure == null ||
        !figure.isFinite ||
        shown.title.trim().isEmpty) {
      fail('ما ظهر مبلغ ووحدة صالحان قبل فصل الخادم');
      return;
    }
    await (await SharedPreferences.getInstance()).setStringList(
      _offlineMoneyKey,
      [shown.figure, shown.title],
    );
    note('قبل فصل الخادم: ${shown.figure} ${shown.title}');
  }

  /// The money tab's hero as the reader sees it: its title and its figure
  /// with the currency (D176: «عليك حتى العرس»; it was the share hero).
  ({String figure, String title})? _moneyHeroShown() {
    final hero = find.byKey(const ValueKey('money-summary-hero'));
    if (hero.evaluate().isEmpty) return null;
    final figure = find.descendant(
      of: hero,
      matching: find.byKey(const ValueKey('money-hero-figure')),
    );
    if (figure.evaluate().isEmpty) return null;
    final text = tester.widget<Text>(figure.first);
    final shown = text.data ?? text.textSpan?.toPlainText() ?? '';
    return (figure: shown, title: tester.widget<JourneyMoneyHero>(hero).title);
  }

  Future<void> expectRememberedMoneyHero() async {
    final expected = (await SharedPreferences.getInstance()).getStringList(
      _offlineMoneyKey,
    );
    if (expected == null || expected.length != 2) {
      fail('شغّل offline_prime قبل فحص المال دون خادم');
      return;
    }
    final shown = _moneyHeroShown();
    if (shown == null ||
        shown.figure != expected[0] ||
        shown.title != expected[1]) {
      fail(
        'تغيّر المبلغ بعد فصل الخادم: ${shown?.figure} ${shown?.title} بدل ${expected.join(' ')}',
      );
      return;
    }
    expectSee(expected[0]);
    expectSee(expected[1]);
  }

  /// A money hero's column: its [label] over its [value] (2026-12-08),
  /// each its own text, inside one hero's columns.
  bool expectColumn(String label, String value, {String? why}) {
    final columns = find.byKey(const ValueKey('money-hero-columns'));
    bool inColumns(Finder text) =>
        find.descendant(of: columns, matching: text).evaluate().isNotEmpty;
    // The value as it starts: «4» for a figure the walk knows only roughly.
    if (inColumns(text(label)) && inColumns(text(value))) {
      return true;
    }
    fail('ما يظهر «$label» فوق «$value»${why == null ? '' : ' ($why)'}');
    return false;
  }

  /// The user must see [value] on this screen.
  bool expectSee(String value, {String? why}) {
    if (sees(value)) return true;
    fail('ما يظهر «$value»${why == null ? '' : ' ($why)'}');
    return false;
  }

  /// The user must NOT see [value] here (privacy, wrong role, stale text).
  bool expectNotSee(String value, {String? why, Finder? within}) {
    if (within != null && within.evaluate().length != 1) {
      fail('ما تحددت مساحة الفحص مرة واحدة${why == null ? '' : ' ($why)'}');
      return false;
    }
    final matches = within == null
        ? text(value)
        : find.descendant(of: within, matching: text(value));
    if (matches.evaluate().isEmpty) return true;
    fail('يظهر «$value» وما لازم${why == null ? '' : ' ($why)'}');
    return false;
  }

  /// Taps the first visible [label] (a button, a tab, a card line).
  Future<bool> tapText(
    String label, {
    double wait = 2,
    bool last = false,
    bool required = true,
  }) async {
    var finder = text(label);
    if (finder.evaluate().isEmpty) {
      await _scrollUntilVisible(finder);
      finder = text(label);
    }
    if (finder.evaluate().isEmpty) {
      if (required) fail('ما فيه «$label» يُضغط');
      return false;
    }
    final target = last ? finder.last : finder.first;
    await tester.ensureVisible(target);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(target, warnIfMissed: false);
    await settle(seconds: wait);
    return true;
  }

  Future<bool> tapKey(
    String key, {
    double wait = 2,
    bool required = true,
  }) async {
    final finder = find.byKey(ValueKey(key));
    if (finder.evaluate().isEmpty) await _scrollUntilVisible(finder);
    if (finder.evaluate().isEmpty) {
      if (required) fail('ما فيه زر ($key)');
      return false;
    }
    await tester.ensureVisible(finder.first);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(finder.first, warnIfMissed: false);
    await settle(seconds: wait);
    return true;
  }

  /// Whether the guests tab offers a way to add a guest: the header «+» where
  /// the screen keeps one (a helper's plan), or the plan's floating quick-add,
  /// which on that tab opens the guest form directly (a8ff4d4 dropped the
  /// owner's header «+» because it duplicated the floating one).
  bool get seesAddGuest =>
      find.byKey(const ValueKey('guests-add')).evaluate().isNotEmpty ||
      find.byKey(const ValueKey('aarast-quick-action')).evaluate().isNotEmpty;

  /// Opens the guest form through whichever add path [seesAddGuest] found.
  Future<bool> tapAddGuest({double wait = 3}) async {
    if (find.byKey(const ValueKey('guests-add')).evaluate().isNotEmpty) {
      return tapKey('guests-add', wait: wait);
    }
    // D187: the floating «+» steps aside while the page is read downwards
    // and takes no touch then; a tap at its place lands on what lies under
    // it (the tabs at 320). A person scrolls up a little and it comes back.
    for (var i = 0; i < 3 && _quickAddAside; i++) {
      final scrollables = find.byType(Scrollable).hitTestable();
      if (scrollables.evaluate().isEmpty) break;
      await tester.drag(
        scrollables.first,
        const Offset(0, 120),
        warnIfMissed: false,
      );
      await settle(seconds: 0.6);
    }
    if (_quickAddAside) {
      fail('زر الإضافة العائم ما رجع بعد التمرير لفوق');
      return false;
    }
    return tapKey('aarast-quick-action', wait: wait);
  }

  /// Whether the floating «+» is stepped aside (it ignores touches then).
  bool get _quickAddAside {
    final button = find.byKey(const ValueKey('aarast-quick-action'));
    if (button.evaluate().isEmpty) return false;
    return find
        .ancestor(of: button, matching: find.byType(IgnorePointer))
        .evaluate()
        .any((element) => (element.widget as IgnorePointer).ignoring);
  }

  /// Finds a guest the way a person finds one among a hundred: «دوّر» and
  /// the name (RA-MO-16: the list is one long list, not paged). True when
  /// the name shows as a row, not only in the search box.
  Future<bool> searchGuest(String name) async {
    final box = find.descendant(
      of: find.byKey(const ValueKey('guests-search-field')),
      matching: find.byType(EditableText),
    );
    if (box.evaluate().isEmpty && !await tapKey('guests-search', wait: 1)) {
      return false;
    }
    if (box.evaluate().isEmpty) {
      fail('ما انفتح البحث في الضيوف');
      return false;
    }
    await tester.enterText(box.first, name);
    await settle(seconds: 1.5);
    return _guestRowNamed(name).evaluate().isNotEmpty;
  }

  /// Opens the guest [name] from the search.
  Future<bool> openGuest(String name, {double wait = 3}) async {
    if (!await searchGuest(name)) {
      fail('ما يظهر «$name» في البحث');
      return false;
    }
    await tester.tap(_guestRowNamed(name).first, warnIfMissed: false);
    await settle(seconds: wait);
    return true;
  }

  /// The name as a row draws it: a Text, which the search box is not.
  Finder _guestRowNamed(String name) =>
      find.byWidgetPredicate((widget) => widget is Text && widget.data == name);

  /// Taps [label] inside the widget keyed [key] (a card, a header).
  Future<bool> tapWithin(
    String key,
    String label, {
    double wait = 2,
    bool required = true,
  }) async {
    final finder = find.descendant(
      of: find.byKey(ValueKey(key)),
      matching: text(label),
    );
    if (finder.evaluate().isEmpty) {
      if (required) fail('ما فيه «$label» داخل ($key)');
      return false;
    }
    await tester.tap(finder.first, warnIfMissed: false);
    await settle(seconds: wait);
    return true;
  }

  /// Taps the button whose tooltip starts with [prefix] (icon buttons).
  Future<bool> tapTooltip(
    String prefix, {
    double wait = 2,
    bool required = true,
  }) async {
    final finder = find.byWidgetPredicate(
      (widget) =>
          widget is Tooltip && (widget.message ?? '').startsWith(prefix),
    );
    if (finder.evaluate().isEmpty) {
      if (required) fail('ما فيه زر «$prefix»');
      return false;
    }
    await tester.tap(finder.first, warnIfMissed: false);
    await settle(seconds: wait);
    return true;
  }

  /// Taps a tab of the bottom bar (the plan's five, or the provider's).
  Future<bool> tab(String label, {double wait = 3}) async {
    final bars = find.byWidgetPredicate((widget) {
      final name = widget.runtimeType.toString();
      return name == 'AarastPlanNavigationBar' ||
          name == 'ProviderPortalBottomNav';
    });
    final finder = find.descendant(of: bars, matching: text(label));
    if (finder.evaluate().isEmpty) {
      fail('ما فيه تبويب «$label» في الشريط السفلي');
      return false;
    }
    await tester.tap(finder.first, warnIfMissed: false);
    await settle(seconds: wait);
    return true;
  }

  Future<bool> tapIcon(
    IconData icon, {
    double wait = 2,
    bool required = true,
  }) async {
    final finder = find.byIcon(icon);
    if (finder.evaluate().isEmpty) {
      if (required) fail('ما فيه الأيقونة المطلوبة');
      return false;
    }
    await tester.tap(finder.first, warnIfMissed: false);
    await settle(seconds: wait);
    return true;
  }

  /// The way back a person has: the app bar's back arrow, else the system
  /// back (Escape on desktop does nothing, so the router pop is used).
  Future<void> back({double wait = 1.5}) async {
    final backButton = find.byTooltip('رجوع');
    if (backButton.evaluate().isNotEmpty) {
      await tester.tap(backButton.first, warnIfMissed: false);
    } else {
      final nav = find.byType(BackButton);
      if (nav.evaluate().isNotEmpty) {
        await tester.tap(nav.first, warnIfMissed: false);
      } else {
        await tester.binding.handlePopRoute();
      }
    }
    await settle(seconds: wait);
  }

  /// Scrolls the main list down by [pixels], like a thumb.
  Future<void> scroll({double pixels = 500}) async {
    final scrollables = find.byType(Scrollable).hitTestable();
    if (scrollables.evaluate().isEmpty) return;
    await tester.drag(
      scrollables.first,
      Offset(0, -pixels),
      warnIfMissed: false,
    );
    await settle(seconds: 0.8);
  }

  /// Scrolls until [finder] is built: what a narrow phone puts under its
  /// edge, a person scrolls to.
  Future<void> scrollTo(Finder finder) => _scrollUntilVisible(finder);

  /// Looks up the page first (a header scrolled away), then down.
  Future<void> _scrollUntilVisible(Finder finder) async {
    for (final dy in [450.0, -350.0]) {
      for (var i = 0; i < 7 && finder.evaluate().isEmpty; i++) {
        final scrollables = find.byType(Scrollable).hitTestable();
        if (scrollables.evaluate().isEmpty) return;
        await tester.drag(
          scrollables.first,
          Offset(0, dy),
          warnIfMissed: false,
        );
        await settle(seconds: 0.4);
      }
    }
  }

  /// Taps the control a screen reader names [label] (an avatar button).
  Future<bool> tapSemantics(
    String label, {
    double wait = 2,
    bool required = true,
  }) async {
    final finder = find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == label,
    );
    if (finder.evaluate().isEmpty) {
      if (required) fail('ما فيه زر «$label»');
      return false;
    }
    await tester.tap(finder.first, warnIfMissed: false);
    await settle(seconds: wait);
    return true;
  }

  Future<void> enterField(String label, String value) async {
    // Every field is the kit's one field box (D118): its label sits beside
    // the typed line, inside the same JourneyTextField.
    final field = find.descendant(
      of: find.ancestor(
        of: text(label),
        matching: find.byType(JourneyTextField),
      ),
      matching: find.byType(EditableText),
    );
    // Under the edge of a narrow phone (320, text 1.3) a lazy form has not
    // built it yet: the walk scrolls to it as a person would.
    if (field.evaluate().isEmpty) await _scrollUntilVisible(field);
    // A field that is not on the screen is a failed step. It was typed into
    // the first field that was, and the step passed on the wrong input.
    if (field.evaluate().isEmpty) {
      fail('ما فيه خانة «$label»');
      return;
    }
    final target = field.first;
    // Built under the edge is not on screen: a tap there landed on
    // something else, and the form lost the field before the typing
    // (2026-12-09, «العربون المستلم» at 320). It is brought into view first.
    await tester.ensureVisible(target);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(target, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.enterText(target, value);
    await tester.pump(const Duration(milliseconds: 150));
  }

  /// Direct navigation, only where a person has no button to the screen.
  /// Every use is written in the step's notes as a finding.
  Future<void> goTo(String location, {double wait = 3}) async {
    final element = find.byType(Navigator).evaluate().first;
    note('وصلنا للشاشة برابط مباشر $location (ما لقينا زر)');
    GoRouter.of(element).go(location);
    await settle(seconds: wait);
  }

  /// Back to a tab after [openEachNotice], which leaves the app on the notices
  /// page with no back stack and no bottom bar.
  Future<void> leaveTo(String location, {double wait = 3}) async {
    GoRouter.of(find.byType(Navigator).evaluate().first).go(location);
    await settle(seconds: wait);
  }

  String? currentLocation() {
    final navigators = find.byType(Navigator).evaluate();
    if (navigators.isEmpty) return null;
    try {
      // The router's state follows a push too; the route information does not.
      return GoRouter.of(navigators.first).state.uri.toString();
    } on Object {
      return null;
    }
  }

  /// B-19: taps every notice on the list (rows keyed `<keyPrefix><id>`),
  /// checks the app lands on the screen the notice names, not on the error
  /// page, and comes back to [home] for the next one. Opening a notice reads
  /// it (the only thing the walk changes). Each landing is written in the
  /// step's notes.
  Future<void> openEachNotice({
    required String keyPrefix,
    required String home,
    int limit = 12,
  }) async {
    final element = find.byType(Navigator).evaluate().first;
    final notices = [
      ...Provider.of<NotificationsProvider>(
        element,
        listen: false,
      ).notifications,
    ];
    var opened = 0;
    for (final notice in notices) {
      if (opened >= limit) break;
      final row = find.byKey(ValueKey('$keyPrefix${notice.id}'));
      if (row.evaluate().isEmpty) await _scrollUntilVisible(row);
      if (row.evaluate().isEmpty) continue;
      final expected = resolveNotificationRouteTarget(notice);
      await tester.ensureVisible(row.first);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(row.first, warnIfMissed: false);
      await settle(seconds: 3);
      opened += 1;
      final landed = currentLocation();
      await capture('notice_$opened');
      final errorPage = find.byWidgetPredicate(
        (widget) => widget.runtimeType.toString() == 'RouterErrorScreen',
      );
      if (expected == null) {
        fail('تنبيه «${notice.title}» ما له شاشة');
      } else if (errorPage.evaluate().isNotEmpty) {
        fail('تنبيه «${notice.title}» فتح صفحة الخطأ ($expected)');
      } else if (landed == null ||
          !_sameScreen(Uri.parse(landed), Uri.parse(expected))) {
        fail('تنبيه «${notice.title}» فتح $landed بدل $expected');
      } else {
        note('${notice.type} «${notice.title}» → $landed');
      }
      // Close the pushed detail as a person does. Replacing its URL with go
      // can preserve the list while leaving its pending push unfinished.
      await back(wait: 3);
      final returned = currentLocation();
      if (returned != home) {
        fail('الرجوع من تنبيه «${notice.title}» وصل $returned بدل $home');
        break;
      }
    }
    if (opened == 0) fail('ما فيه تنبيه يُفتح في القائمة');
  }

  /// The same screen: the same path, or the requests page a quote link of
  /// the providers' list opens (`/providers?quoteId=` passes the plan's).
  static bool _sameScreen(Uri landed, Uri expected) {
    if (landed.path == expected.path) {
      return expected.queryParameters.entries.every(
        (entry) => landed.queryParameters[entry.key] == entry.value,
      );
    }
    final quoteId = expected.queryParameters['quoteId'];
    return expected.path == '/providers' &&
        quoteId != null &&
        landed.path.endsWith('/providers/requests') &&
        landed.queryParameters['quote'] == quoteId;
  }

  // ------------------------------------------------------------ sign in

  /// Signs in by phone and password as a person does, then picks [context]
  /// (a visible text on the «أين تدخل؟» card) when the account holds several.
  /// The sign-in itself (inside the current step): welcome → «عندي حساب» →
  /// phone and password → the dev OTP when asked.
  Future<void> signInOnly(String phone) async {
    if (!await waitFor(
      find.byKey(const ValueKey('login-submit')),
      seconds: 4,
    )) {
      // The welcome gateway: its «عندي حساب» way in.
      for (final label in ['عندي حساب', 'تسجيل الدخول', 'دخول']) {
        if (await tapText(label, required: false, wait: 2.5)) break;
      }
    }
    if (!await waitFor(
      find.byKey(const ValueKey('login-submit')),
      seconds: 8,
    )) {
      fail('ما وصلنا لشاشة الدخول من الترحيب');
      return;
    }
    // D194: sign-in is the number and its password, always; no code is
    // sent unless the server asks to prove the number.
    final phoneField = find.descendant(
      of: find.byKey(const ValueKey('login-phone')),
      matching: find.byType(EditableText),
    );
    final passwordField = find.descendant(
      of: find.byKey(const ValueKey('login-password')),
      matching: find.byType(EditableText),
    );
    if (phoneField.evaluate().isEmpty || passwordField.evaluate().isEmpty) {
      fail('شاشة الدخول بلا حقل الجوال أو كلمة المرور');
      return;
    }
    await tester.enterText(phoneField, phone);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.enterText(passwordField, demoPassword);
    await tester.pump(const Duration(milliseconds: 150));
    await tapKey('login-submit', wait: 4);
    // A second factor when the API asks for it.
    if (sees('رمز') &&
        find.byType(EditableText).evaluate().isNotEmpty &&
        find.byKey(const ValueKey('login-submit')).evaluate().isEmpty) {
      await tester.enterText(find.byType(EditableText).first, devOtpCode);
      await settle(seconds: 4);
    }
    await settle(seconds: 2);
    if (find.byKey(const ValueKey('login-submit')).evaluate().isNotEmpty) {
      fail('بقينا في شاشة الدخول بعد الضغط');
    }
  }

  Future<void> signIn(String phone, {String? pickContext}) async {
    await step('auth-login', 'الدخول برقم $phone', () async {
      await signInOnly(phone);
      if (pickContext != null) {
        if (await waitFor(text(pickContext), seconds: 8)) {
          if (sees('أين تدخل؟') || sees('أين تدخلين؟')) {
            await tapText(pickContext, wait: 4);
          }
        }
      }
      await settle(seconds: 3);
      if (find.byKey(const ValueKey('login-submit')).evaluate().isNotEmpty) {
        fail('بقينا في شاشة الدخول بعد الضغط');
      }
    });
  }

  /// After a sign-out: the welcome or the login screen, nothing else.
  Future<bool> waitSignedOut() async {
    final end = DateTime.now().add(const Duration(seconds: 10));
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 200));
      if (sees('عندي حساب') ||
          find.byKey(const ValueKey('login-submit')).evaluate().isNotEmpty) {
        await settle(seconds: 0.8);
        return true;
      }
    }
    fail('بعد الخروج ما رجعنا لشاشة الترحيب أو الدخول');
    return false;
  }

  // --------------------------------------------------------- screenshot

  /// Saves what the phone shows now as `<nn>_<name>.png` (and `.txt`, the
  /// visible text), cropped to the 390x844 phone surface.
  Future<String> capture(String name) async {
    await settle(seconds: 0.6);
    _shot++;
    final base =
        '${_dir.path}${Platform.pathSeparator}'
        '${_shot.toString().padLeft(2, '0')}_${_safe(name)}';
    final renderView = tester.binding.renderViews.first;
    final layer = renderView.debugLayer! as OffsetLayer;
    final logical = renderView.size;
    final bounds = MatrixUtils.transformRect(
      renderView.configuration.toMatrix(),
      Offset.zero & logical,
    );
    final ratio = (logical.width * 2) / bounds.width;
    final image = await layer.toImage(bounds, pixelRatio: ratio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    await File('$base.png').writeAsBytes(bytes!.buffer.asUint8List());
    final where = currentLocation();
    await File('$base.txt').writeAsString(
      [if (where != null) '# $where', ...visibleTexts()].join('\n'),
    );
    return '$base.png';
  }

  // ------------------------------------------------------------- report

  /// Writes report.json and fails the test when any step failed.
  Future<void> finish() async {
    final failed = steps.where((s) => s.result == StepResult.fail).toList();
    final report = {
      'journey': journey,
      'api': apiBaseUrl,
      'finishedAt': DateTime.now().toIso8601String(),
      'passed': steps.length - failed.length,
      'failed': failed.length,
      'steps': steps.map((s) => s.toJson()).toList(),
    };
    await File(
      '${_dir.path}${Platform.pathSeparator}report.json',
    ).writeAsString(const JsonEncoder.withIndent('  ').convert(report));
    // The app installs its own error screen and handler
    // (AarastBuildErrorBoundary, lib/app.dart). Its dispose restores the
    // builder it saw at initState, which after a sign-in is the previous
    // boundary's (finding in JOURNEY_WALKS.md), so the tree is unmounted
    // first and the test binding's own builder put back after.
    await tester.pumpWidget(const SizedBox.shrink());
    if (_errorWidgetBuilder != null) ErrorWidget.builder = _errorWidgetBuilder!;
    FlutterError.onError = _flutterErrorHandler;
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    // ignore: avoid_print
    print(
      'WALK $journey DONE ${steps.length - failed.length}/${steps.length} '
      'steps passed',
    );
    expect(
      failed.map((s) => '${s.number} ${s.id}: ${s.problems.join(' | ')}'),
      isEmpty,
      reason: 'Journey "$journey" has failing steps (see report.json).',
    );
  }

  static String _safe(String value) =>
      value.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_');

  static String _short(Object error) {
    final text = error.toString().replaceAll('\n', ' ');
    return text.length > 300 ? '${text.substring(0, 300)}…' : text;
  }
}
