import 'package:go_router/go_router.dart';
import 'package:planner_frontend/app/shell/planner_shell.dart';
import 'package:planner_frontend/app/di/repository_providers.dart';
import 'package:planner_frontend/features/tasks/domain/entities/task_status.dart';
import 'package:planner_frontend/features/tasks/presentation/view_models/task_tools_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planner_frontend/app/app.dart';
import 'package:planner_frontend/app/di/core_providers.dart';
import 'package:planner_frontend/core/config/app_config.dart';
import 'package:planner_frontend/core/storage/preferences_store.dart';

final class _FakePreferencesStore implements PreferencesStore {
  final Map<String, Object> _map = {};

  @override
  Future<bool?> getBool(String key) async => _map[key] as bool?;

  @override
  Future<String?> getString(String key) async => _map[key] as String?;

  @override
  Future<void> remove(String key) async => _map.remove(key);

  @override
  Future<void> setBool(String key, bool value) async => _map[key] = value;

  @override
  Future<void> setString(String key, String value) async => _map[key] = value;
}

void main() {
  testWidgets(
    'Renders Figma LoginView and navigates through Demo Mode screens',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final config = AppConfig.parse(
        environment: 'development',
        rawBaseUrl: 'http://localhost:3000/api/v1',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWithValue(config),
            preferencesStoreProvider.overrideWithValue(_FakePreferencesStore()),
          ],
          child: const PlannerApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bắt đầu'), findsOneWidget);
      await tester.tap(find.text('Bắt đầu'));
      await tester.pumpAndSettle();
      // Verify Figma 01 Auth screen elements
      expect(find.text('Chào mừng đến Planner'), findsOneWidget);
      expect(find.text('Tiếp tục với Google'), findsOneWidget);

      // Activate Demo Mode to inspect authenticated Figma screens
      final demoBtn = find.text('Xem trước giao diện mẫu (Demo Mode)');
      expect(demoBtn, findsOneWidget);
      await tester.tap(demoBtn);
      await tester.pumpAndSettle();

      // Verify Workspace List screen loaded with Planner Team
      expect(find.text('Workspace của bạn'), findsOneWidget);
      expect(find.text('Planner Team'), findsWidgets);

      // Enter Kanban Board of Planner Team
      await tester.tap(find.text('Mở workspace').first);
      await tester.pumpAndSettle();

      expect(find.text('To Do'), findsOneWidget);
      expect(find.text('In Progress'), findsOneWidget);
      expect(find.text('In Review'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);

      Future<void> tapTarget(Finder finder) async {
        await tester.ensureVisible(finder.first);
        await tester.tap(finder.first);
        await tester.pumpAndSettle();
      }

      await tapTarget(find.text('Task mới'));
      expect(find.text('Tạo task mới'), findsOneWidget);
      await tapTarget(find.byTooltip('Đóng'));
      await tapTarget(find.text('Board'));
      await tapTarget(find.text('PLN-2'));
      expect(find.textContaining('Lưu tiến độ'), findsOneWidget);
      await tapTarget(find.byTooltip('Đóng'));
      await tapTarget(find.text('PLN-1'));
      await tapTarget(find.text('Mở lại trực tiếp'));
      await tapTarget(find.text('Quay lại'));
      await tapTarget(find.byTooltip('Đóng'));
      await tapTarget(find.byTooltip('Thông báo'));
      expect(find.text('Đánh dấu đã đọc'), findsOneWidget);
      await tapTarget(find.text('Đánh dấu đã đọc'));
      expect(find.textContaining('0 chưa đọc'), findsOneWidget);
      await tapTarget(find.byTooltip('Quản lý workspace'));
      await tapTarget(find.text('Topic & Label'));
      await tapTarget(find.text('Board'));

      // Switch to Hierarchical List View
      await tester.tap(find.text('List'));
      await tester.pumpAndSettle();

      expect(find.text('Deadline'), findsOneWidget);
      for (final label in [
        'Calendar',
        'Gantt',
        'My tasks',
        'Trung tâm duyệt',
        'Import task',
      ]) {
        await tester.tap(find.text(label).first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (label == 'Calendar') {
          expect(find.text('Hôm nay'), findsOneWidget);
          await tester.tap(find.text('Tuần'));
          await tester.pumpAndSettle();
        }
      }
      expect(find.text('Chọn file Excel hoặc JSON'), findsOneWidget);
    },
  );
  for (final width in [390.0, 1440.0]) {
    testWidgets('Owner reviews immutable submissions at ${width}px', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWithValue(
              AppConfig.parse(
                environment: 'development',
                rawBaseUrl: 'http://localhost:3000/api/v1',
              ),
            ),
            preferencesStoreProvider.overrideWithValue(_FakePreferencesStore()),
          ],
          child: const PlannerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Bắt đầu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bắt đầu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xem trước giao diện mẫu (Demo Mode)'));
      await tester.pumpAndSettle();
      final element = tester.element(find.byType(PlannerShell));
      final router = GoRouter.of(element);
      final container = ProviderScope.containerOf(element);
      final repo = container.read(taskRepositoryProvider);
      const w = '674000000000000000000101';
      const t = '674000000000000000000505';
      final task = (await repo.getTask(workspaceId: w, taskId: t)).valueOrNull!;
      final url = '/workspaces/$w/tasks/$t/review/${task.currentUpdateId}';
      router.go(url);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yêu cầu sửa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yêu cầu sửa').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Nhập tiến độ 0–99% và lý do yêu cầu sửa.'),
        findsOneWidget,
      );
      final dialog = find.byType(AlertDialog);
      final fields = find.descendant(
        of: dialog,
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.first, '70');
      await tester.enterText(fields.last, 'Bổ sung kiểm thử lỗi và phân quyền');
      await tester.tap(find.text('Yêu cầu sửa').last);
      await tester.pumpAndSettle();
      final returned = (await repo.getTask(
        workspaceId: w,
        taskId: t,
      )).valueOrNull!;
      expect(returned.status, TaskStatus.inProgress);
      expect(returned.progress, 70);
      router.go('/workspaces/$w/tasks');
      await tester.pumpAndSettle();
      router.go(url);
      await tester.pumpAndSettle();
      expect(find.text('Duyệt hoàn thành'), findsNothing);
      const another = '674000000000000000000507';
      final pending = (await repo.getTask(
        workspaceId: w,
        taskId: another,
      )).valueOrNull!;
      router.go(
        '/workspaces/$w/tasks/$another/review/${pending.currentUpdateId}',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Duyệt hoàn thành'));
      await tester.pumpAndSettle();
      expect(
        (await repo.getTask(
          workspaceId: w,
          taskId: another,
        )).valueOrNull!.status,
        TaskStatus.done,
        reason: tester
            .widgetList<Text>(find.byType(Text))
            .map((t) => t.data)
            .join("\\n"),
      );
      final history = await container.read(reviewHistoryProvider(w).future);
      expect(
        history.any(
          (event) => event.type == 'approved' && event.taskId == another,
        ),
        isTrue,
      );
      expect(
        history.any(
          (event) => event.type == 'changes_requested' && event.taskId == t,
        ),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
