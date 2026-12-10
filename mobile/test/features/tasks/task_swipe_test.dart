import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/offline/local_database_json.dart';
import 'package:aarast_mobile/core/offline/offline_sync_service.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/features/tasks/data/task_timeline_api.dart';
import 'package:aarast_mobile/features/tasks/providers/task_timeline_provider.dart';
import 'package:aarast_mobile/features/tasks/screens/task_timeline_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Owner 2026-12-09: a task is finished with a swipe one way and moved to
// another day with a swipe the other way; the row stays where it is.

const _planId = 'guest-plan-swipe';

Future<TaskTimelineProvider> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final authStorage = AuthStorage(preferences);
  final apiClient = ApiClient(tokenProvider: authStorage.readAccessToken);
  final database = JsonLocalDatabase(preferences);
  await database.initialize();
  final offline = OfflineSyncService(database: database, apiClient: apiClient);
  await offline.refreshStatus();
  final provider = TaskTimelineProvider(
    TaskTimelineApi(apiClient, offline: offline),
  );
  await provider.createTask(
    weddingPlanId: _planId,
    title: 'اختر المصور',
    dueDate: DateTime(2030, 1, 1),
    taskCategory: 'GENERAL',
  );
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AuthStorage>.value(value: authStorage),
        ChangeNotifierProvider<OfflineSyncService>.value(value: offline),
        ChangeNotifierProvider<TaskTimelineProvider>.value(value: provider),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: TaskTimelineScreen(weddingPlanId: _planId),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return provider;
}

Finder get _swipe => find.byWidgetPredicate(
  (widget) =>
      widget.key is ValueKey<String> &&
      (widget.key! as ValueKey<String>).value.startsWith('task-swipe-'),
);

void main() {
  testWidgets('a swipe the other way asks for the new day', (tester) async {
    await _pump(tester);
    expect(_swipe, findsOneWidget);
    await tester.drag(_swipe, const Offset(260, 0));
    await tester.pumpAndSettle();
    expect(find.text('إلى متى تؤجلها؟'), findsOneWidget);
    expect(find.text('اختر المصور'), findsWidgets, reason: 'the row stays');
  });

  testWidgets('a swipe from the start finishes the task', (tester) async {
    final provider = await _pump(tester);
    await tester.drag(_swipe, const Offset(-260, 0));
    await tester.pumpAndSettle();
    expect(provider.tasks.single.isOpen, isFalse);
    expect(find.text('تراجع'), findsOneWidget);
  });
}
