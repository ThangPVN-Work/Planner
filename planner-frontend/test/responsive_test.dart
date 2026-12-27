import 'dart:convert';
import 'dart:typed_data';

import 'package:planner_frontend/core/platform/file_selection_gateway.dart';
import 'package:go_router/go_router.dart';
import 'package:planner_frontend/app/di/repository_providers.dart';
import 'package:planner_frontend/app/shell/planner_shell.dart';
import 'package:planner_frontend/features/tasks/presentation/views/task_board_view.dart';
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

class _ImportFilePicker implements FileSelectionGateway {
  @override
  Future<ImportFile?> pickImport() async => (
    name: 'tasks.json',
    bytes: Uint8List.fromList(
      utf8.encode(
        '{"tasks":[{"title":"Công việc trên điện thoại","due_date":"2030-01-05","status":"To Do"}]}',
      ),
    ),
  );
  @override
  Future<SelectedImageFile?> pickTaskImage() async => null;
}

void main() {
  for (final width in [320.0, 390.0, 768.0, 844.0, 1440.0]) {
    testWidgets('Web work flows fit ${width}px with readable text', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, width == 844 ? 430 : 900);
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
            fileSelectionGatewayProvider.overrideWithValue(_ImportFilePicker()),
          ],
          child: MediaQuery(
            data: MediaQueryData(
              size: Size(width, width == 844 ? 430 : 900),
              textScaler: TextScaler.linear(width < 400 ? 1.2 : 1),
            ),
            child: const PlannerApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'welcome');
      await tester.ensureVisible(find.text('Bắt đầu'));
      await tester.tap(find.text('Bắt đầu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xem trước giao diện mẫu (Demo Mode)'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'workspaces');
      final router = GoRouter.of(tester.element(find.byType(PlannerShell)));
      router.go('/workspaces/674000000000000000000101/tasks');
      await tester.pumpAndSettle();
      if (find.byType(TaskBoardView).evaluate().isEmpty) {
        throw StateError('Board not found');
      }
      expect(tester.takeException(), isNull, reason: 'board');
      if (width < 1000) {
        await tester.tap(find.byTooltip('Bộ lọc'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'expanded filters');
        await tester.tap(find.byTooltip('Bộ lọc'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Tạo task'));
      } else {
        await tester.tap(find.text('Task mới'));
      }
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: '${width}px create-task-dialog',
      );
      await tester.tap(find.byTooltip('Đóng'));
      await tester.pumpAndSettle();
      if (width < 400) {
        tester.view.physicalSize = Size(width, 640);
        tester.view.viewInsets = const FakeViewPadding(bottom: 260);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'board with keyboard');
        tester.view.resetViewInsets();
        tester.view.physicalSize = Size(width, 900);
        await tester.pumpAndSettle();
      }
      final board = tester.widget<TaskBoardView>(find.byType(TaskBoardView));
      final root = '/workspaces/${board.workspaceId}';
      final container = ProviderScope.containerOf(
        tester.element(find.byType(PlannerShell)),
      );
      final task =
          (await container
                  .read(taskRepositoryProvider)
                  .getTask(
                    workspaceId: board.workspaceId,
                    taskId: '674000000000000000000505',
                  ))
              .valueOrNull!;
      router.go('$root/tasks/${task.id}/review/${task.currentUpdateId}');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'review');
      for (final path in [
        '/tasks?view=list',
        '/tasks?view=calendar',
        '/tasks?view=gantt',
        '/tasks?view=mine',
        '/tasks?view=queue',
        '/tasks?view=notifications',
        '/tasks?view=topics',
        '/tasks?view=import',
        '/tasks/new',
        '/tasks/674000000000000000000501',
        '/tasks/674000000000000000000501/progress',
        '/tasks/674000000000000000000502',
        '/members',
        '/settings',
        '/repositories',
      ]) {
        router.go(root + path);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '${width}px $path');
        if (path == '/tasks?view=import') {
          for (final label in [
            'Chọn JSON (.json)',
            'Kiểm tra dữ liệu',
            'Bỏ qua 0 dòng và xem trước',
            'Tạo 1 task',
          ]) {
            await tester.scrollUntilVisible(
              find.text(label),
              180,
              scrollable: find
                  .descendant(
                    of: find.byKey(const ValueKey('task-import-scroll')),
                    matching: find.byType(Scrollable),
                  )
                  .first,
              maxScrolls: 40,
            );
            await tester.ensureVisible(find.text(label).first);
            await tester.pumpAndSettle();
            await tester.tap(find.text(label).first);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: 'import $label');
          }
          expect(find.text('Đã tạo'), findsWidgets);
        }
      }
    });
  }
}
