import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planner_frontend/app/di/core_providers.dart';
import 'package:planner_frontend/core/config/app_config.dart';
import 'package:planner_frontend/core/storage/preferences_store.dart';
import 'package:planner_frontend/features/tasks/presentation/views/task_detail_view.dart';
import 'package:planner_frontend/features/tasks/presentation/widgets/disnote_editor_panel.dart';

final class _FakePrefs implements PreferencesStore {
  final Map<String, Object> _m = {};
  @override
  Future<bool?> getBool(String key) async => _m[key] as bool?;
  @override
  Future<String?> getString(String key) async => _m[key] as String?;
  @override
  Future<void> remove(String key) async => _m.remove(key);
  @override
  Future<void> setBool(String key, bool value) async => _m[key] = value;
  @override
  Future<void> setString(String key, String value) async => _m[key] = value;
}

void main() {
  testWidgets('Editable task opens clean DisNoteEditorPanel with footer save', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(
            AppConfig.parse(
              environment: 'development',
              demoMode: true,
              rawBaseUrl: 'http://localhost:3000/api/v1',
            ),
          ),
          preferencesStoreProvider.overrideWithValue(_FakePrefs()),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: TaskDetailView(
              workspaceId: '674000000000000000000101',
              taskId: '674000000000000000000501',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Clean DisNoteEditorPanel is immediately ready without document title or block toolbar clutter
    expect(find.byType(DisNoteEditorPanel), findsOneWidget);
    expect(find.text('Tiêu đề tài liệu'), findsNothing);
    expect(find.text('Thêm khối'), findsNothing);
    expect(find.text('Lưu thay đổi'), findsOneWidget);
  });
}
