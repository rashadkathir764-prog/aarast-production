import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/features/shell/widgets/aarast_plan_chrome.dart';
import 'package:aarast_mobile/features/shell/widgets/plan_quick_add.dart';
import 'package:aarast_mobile/features/shell/widgets/plan_quick_add_sheet.dart';
import 'package:aarast_mobile/features/shell/widgets/plan_shell_chrome.dart';
import 'package:aarast_mobile/features/shell/screens/wedding_plan_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../support/app_text_scale.dart';

void main() {
  test('nested money routes own the full viewport', () {
    expect(shouldDisplayPlanShellChrome('/wedding-plans/plan-1/money'), isTrue);
    expect(
      shouldDisplayPlanShellChrome('/wedding-plans/plan-1/money/budget'),
      isFalse,
    );
    expect(
      shouldDisplayPlanShellChrome(
        '/wedding-plans/plan-1/money/categories/category-1',
      ),
      isFalse,
    );
  });

  testWidgets('navigation announces unread badge counts once', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          bottomNavigationBar: AarastPlanNavigationBar(
            items: const [
              AarastNavigationItem(
                icon: LucideIcons.messagesSquare,
                label: 'الرسائل',
                badge: 12,
              ),
            ],
            activeIndex: 0,
            onSelected: (_) {},
          ),
        ),
      ),
    );

    expect(
      find.bySemanticsLabel('الرسائل، إشعارات غير مقروءة: 12'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('الرسائل'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'plan shell adds no title of its own and keeps the tab below the status bar',
    (tester) async {
      // Every tab names itself in its own header, so the shell only owns
      // the status bar inset (DECISIONS D10).
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 24);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: appTextScaler(1.8)),
            child: child!,
          ),
          home: PlanShellChrome(
            activeIndex: 1,
            onTabSelected: (_) {},
            body: const Align(
              alignment: Alignment.topCenter,
              child: Text('محتوى المال'),
            ),
          ),
        ),
      );

      expect(find.textContaining('· الأسبوع'), findsNothing);
      expect(find.textContaining('القسم الحالي'), findsNothing);
      expect(tester.getTopLeft(find.text('محتوى المال')).dy, 24);
      expect(tester.takeException(), isNull);
    },
  );

  Widget tasksChrome({
    required int rows,
    VoidCallback? onTap,
    VoidCallback? onLongPress,
  }) => MaterialApp(
    theme: AppTheme.light(),
    home: PlanShellChrome(
      activeIndex: 2,
      onTabSelected: (_) {},
      onQuickAdd: onTap ?? () {},
      onQuickAddLongPress: onLongPress,
      body: ListView.builder(
        itemExtent: 72,
        itemCount: rows,
        itemBuilder: (context, index) => Text('مهمة $index'),
      ),
    ),
  );

  testWidgets(
    'the «+» floats at the RTL side in the tab colour, with its word while '
    'nothing lies under it',
    (tester) async {
      // D33: the owner keeps the floating button.
      tester.view.physicalSize = const Size(320, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var taps = 0;
      var longPresses = 0;

      await tester.pumpWidget(
        tasksChrome(
          rows: 3,
          onTap: () => taps += 1,
          onLongPress: () => longPresses += 1,
        ),
      );
      await tester.pumpAndSettle();

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.extendBody, isFalse);
      expect(
        scaffold.floatingActionButtonLocation,
        FloatingActionButtonLocation.endFloat,
      );
      final fab = find.byKey(const ValueKey('aarast-quick-action'));
      expect(find.text('إضافة مهمة'), findsOneWidget);
      expect(find.bySemanticsLabel('إضافة مهمة'), findsOneWidget);
      expect(tester.getRect(fab).left, lessThan(32));
      final decoration =
          tester.widget<AnimatedContainer>(fab).decoration! as BoxDecoration;
      expect(decoration.color, AarastV3Color.primary);
      // The tab starts at the top; no bar sits above it.
      expect(tester.getTopLeft(find.text('مهمة 0')).dy, 0);

      await tester.tap(fab);
      await tester.longPress(fab);
      expect(taps, 1);
      expect(longPresses, 1);
      expect(tester.takeException(), isNull);
    },
  );

  // D112 (Q-23), the owner's word: the amounts of a row sit at the same
  // side as the button, and its word covered them on the money, tasks and
  // guests tabs. The word shows only where the page is short enough to have
  // nothing under it; a page that runs under the button gets the sign alone.
  testWidgets('a page that runs under the «+» gets the sign alone, and the '
      'word comes back when the page is short again', (tester) async {
    tester.view.physicalSize = const Size(320, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(tasksChrome(rows: 20));
    await tester.pumpAndSettle();
    final fab = find.byKey(const ValueKey('aarast-quick-action'));
    expect(find.text('إضافة مهمة'), findsNothing);
    expect(find.bySemanticsLabel('إضافة مهمة'), findsOneWidget);
    expect(tester.getSize(fab), const Size(52, 52));

    // Scrolling does not bring the word back over the rows.
    await tester.drag(find.byType(ListView), const Offset(0, -260));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.text('إضافة مهمة'), findsNothing);

    await tester.pumpWidget(tasksChrome(rows: 2));
    await tester.pumpAndSettle();
    expect(find.text('إضافة مهمة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // D187, Rashad 2026-12-06: «تداخل زر الإضافة العائم مع المحتوى». The «+»
  // steps aside while the person reads down, and comes back on the way up
  // and at the page's end, where the list keeps room for it.
  testWidgets('the «+» steps aside while reading down and comes back on the '
      'way up and at the end', (tester) async {
    tester.view.physicalSize = const Size(320, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var taps = 0;

    await tester.pumpWidget(tasksChrome(rows: 20, onTap: () => taps += 1));
    await tester.pumpAndSettle();
    final fab = find.byKey(const ValueKey('aarast-quick-action'));
    final shown = tester.getRect(fab);
    double opacity() => tester
        .widget<AnimatedOpacity>(
          find.ancestor(of: fab, matching: find.byType(AnimatedOpacity)),
        )
        .opacity;
    expect(opacity(), 1);

    // Reading down: out of the way, no touch, not read aloud.
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(opacity(), 0);
    expect(tester.getRect(fab).top, greaterThan(shown.top));
    bool silent() => tester
        .widget<ExcludeSemantics>(
          find
              .ancestor(of: fab, matching: find.byType(ExcludeSemantics))
              .first,
        )
        .excluding;
    expect(silent(), isTrue);
    await tester.tapAt(shown.center);
    expect(taps, 0);

    // Up a little: back at once.
    await tester.drag(find.byType(ListView), const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(opacity(), 1);
    expect(tester.getRect(fab), shown);
    expect(silent(), isFalse);

    // Down to the very end: it stays, the list keeps room under it.
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(opacity(), 1);
    await tester.tap(fab);
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });

  // Seen on a phone (SM-S938B, 2026-12-06): a sheet opened from a tab is
  // drawn in the tab's own navigator, under the shell's «+», which covered
  // «اختاري يومًا» in the postpone sheet. The «+» steps aside while a sheet
  // is open and comes back when it closes.
  testWidgets('the «+» steps aside while a sheet from the tab is open', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: PlanShellChrome(
          activeIndex: 2,
          onTabSelected: (_) {},
          onQuickAdd: () => taps += 1,
          body: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => showJourneySheet<void>(
                    context: context,
                    builder: (_) => const JourneySheetBody(
                      title: 'إلى متى تؤجلها؟',
                      children: [SizedBox(height: 300)],
                    ),
                  ),
                  child: const Text('أجّلها'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final fab = find.byKey(const ValueKey('aarast-quick-action'));
    final shown = tester.getRect(fab);
    double opacity() => tester
        .widget<AnimatedOpacity>(
          find.ancestor(of: fab, matching: find.byType(AnimatedOpacity)),
        )
        .opacity;
    expect(opacity(), 1);

    await tester.tap(find.text('أجّلها'));
    await tester.pumpAndSettle();
    expect(find.text('إلى متى تؤجلها؟'), findsOneWidget);
    expect(opacity(), 0);
    await tester.tapAt(shown.center);
    expect(taps, 0);

    Navigator.of(tester.element(find.text('إلى متى تؤجلها؟'))).pop();
    await tester.pumpAndSettle();
    expect(opacity(), 1);
    await tester.tap(fab);
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('with less motion asked for, the «+» steps aside without a '
      'slide', (tester) async {
    tester.view.physicalSize = const Size(320, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(tasksChrome(rows: 20));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pump();
    final slide = tester.widget<AnimatedSlide>(
      find.ancestor(
        of: find.byKey(const ValueKey('aarast-quick-action')),
        matching: find.byType(AnimatedSlide),
      ),
    );
    expect(slide.duration, Duration.zero);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a long tab kept behind does not take the word from the short '
      'tab in front', (tester) async {
    tester.view.physicalSize = const Size(320, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: PlanShellChrome(
          activeIndex: 2,
          onTabSelected: (_) {},
          onQuickAdd: () {},
          body: IndexedStack(
            index: 0,
            children: [
              ListView(children: const [Text('مهمة وحيدة')]),
              ListView.builder(
                itemExtent: 72,
                itemCount: 40,
                itemBuilder: (context, index) => Text('ضيف $index'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('إضافة مهمة'), findsOneWidget);
  });

  testWidgets('each tab names its «+» and all wear the plan colour', (
    tester,
  ) async {
    Future<void> pumpTab(int index) => tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: PlanShellChrome(
          activeIndex: index,
          onTabSelected: (_) {},
          onQuickAdd: () {},
          body: const SizedBox.expand(),
        ),
      ),
    );

    for (final (index, label) in [
      (0, 'إضافة'),
      // The money «+» opens four choices (2026-11-17).
      (1, 'اتفاق أو دفعة'),
      (2, 'إضافة مهمة'),
      (3, 'إضافة ضيف'),
    ]) {
      await pumpTab(index);
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
      final decoration =
          tester
                  .widget<AnimatedContainer>(
                    find.byKey(const ValueKey('aarast-quick-action')),
                  )
                  .decoration!
              as BoxDecoration;
      expect(decoration.color, AarastV3Color.primary, reason: label);
    }
  });

  testWidgets('the home «+» is the sign alone, and still says «إضافة» aloud', (
    tester,
  ) async {
    // RA-MO-129: on a 390-wide phone the labelled «+ إضافة» sat on the money
    // card's verdict and cut it mid-word. Its word named nothing: the sheet
    // it opens names the choices.
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: PlanShellChrome(
          activeIndex: 0,
          onTabSelected: (_) {},
          onQuickAdd: () {},
          body: const SizedBox.expand(),
        ),
      ),
    );

    final fab = find.byKey(const ValueKey('aarast-quick-action'));
    expect(find.text('إضافة'), findsNothing);
    expect(find.bySemanticsLabel('إضافة'), findsOneWidget);
    expect(tester.getSize(fab), const Size(52, 52));
  });

  testWidgets('no «+» without a handler, and none over the keyboard', (
    tester,
  ) async {
    Future<void> pump({VoidCallback? onQuickAdd, double keyboard = 0}) =>
        tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(viewInsets: EdgeInsets.only(bottom: keyboard)),
              child: child!,
            ),
            home: PlanShellChrome(
              activeIndex: 0,
              onTabSelected: (_) {},
              onQuickAdd: onQuickAdd,
              body: const SizedBox.expand(),
            ),
          ),
        );

    await pump();
    expect(find.byKey(const ValueKey('aarast-quick-action')), findsNothing);
    await pump(onQuickAdd: () {});
    expect(find.byKey(const ValueKey('aarast-quick-action')), findsOneWidget);
    await pump(onQuickAdd: () {}, keyboard: 300);
    expect(find.byKey(const ValueKey('aarast-quick-action')), findsNothing);
  });

  testWidgets(
    'the «+» sheet is a journey sheet that scrolls on a short enlarged-text viewport',
    (tester) async {
      tester.view.physicalSize = const Size(320, 280);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      PlanQuickAddKind? picked;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: appTextScaler(1.8)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async {
                    picked = await showPlanQuickAddSheet(
                      context,
                      actions: planQuickAddActions(
                        planId: 'sheet-plan',
                        tabIndex: 1,
                        canManageMoney: true,
                        offerAgreementActions: true,
                      ),
                    );
                  },
                  child: const Text('فتح'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('فتح'));
      await tester.pumpAndSettle();

      expect(find.byType(JourneySheetBody), findsOneWidget);
      expect(find.text('ماذا تضيف؟'), findsOneWidget);
      expect(find.text('الأنسب الآن'), findsOneWidget);
      final last = find.text('إضافة بند');
      expect(last.hitTestable(), findsNothing);

      await tester.dragUntilVisible(
        last,
        find.byType(SingleChildScrollView),
        const Offset(0, -80),
      );
      await tester.pumpAndSettle();
      expect(last.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(last);
      await tester.pumpAndSettle();
      expect(picked, PlanQuickAddKind.category);
      expect(find.byType(JourneySheetBody), findsNothing);
    },
  );
}
