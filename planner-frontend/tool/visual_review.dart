import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planner_frontend/app/app.dart';
import 'package:planner_frontend/app/di/core_providers.dart';
import 'package:planner_frontend/app/di/repository_providers.dart';
import 'package:planner_frontend/app/shell/planner_shell.dart';
import 'package:planner_frontend/core/config/app_config.dart';
import 'package:planner_frontend/core/storage/preferences_store.dart';

class PreviewPrefs implements PreferencesStore {
  final data = <String, Object>{};
  @override
  Future<bool?> getBool(String key) async => data[key] as bool?;
  @override
  Future<String?> getString(String key) async => data[key] as String?;
  @override
  Future<void> remove(String key) async => data.remove(key);
  @override
  Future<void> setBool(String key, bool value) async => data[key] = value;
  @override
  Future<void> setString(String key, String value) async => data[key] = value;
}

void main() {
  for (final width in [1440.0, 393.0]) {
    testWidgets('capture $width', (tester) async {
      tester.view.physicalSize = Size(width, width < 500 ? 852 : 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final lexend = FontLoader('Lexend')
        ..addFont(rootBundle.load('assets/fonts/Lexend-VariableFont_wght.ttf'));
      await lexend.load();
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(
                AppConfig.parse(
                  environment: 'development',
                  rawBaseUrl: 'http://localhost:3000/api/v1',
                ),
              ),
              preferencesStoreProvider.overrideWithValue(PreviewPrefs()),
            ],
            child: const PlannerApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> capture(String name) async {
        expect(tester.takeException(), isNull, reason: name);
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject() as RenderRepaintBoundary;
          final picture = await boundary.toImage(pixelRatio: 1);
          final bytes = await picture.toByteData(
            format: ui.ImageByteFormat.png,
          );
          await Directory('build/visual-review').create(recursive: true);
          await File('build/visual-review/${width.toInt()}-$name.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
          picture.dispose();
        });
        await tester.pumpAndSettle();
      }

      await capture('welcome');
      await tester.ensureVisible(find.text('Bắt đầu'));
      await tester.tap(find.text('Bắt đầu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xem trước giao diện mẫu (Demo Mode)'));
      await tester.pumpAndSettle();
      await capture('dashboard');
      final router = GoRouter.of(tester.element(find.byType(PlannerShell)));
      const w = '/workspaces/674000000000000000000101';
      final container = ProviderScope.containerOf(
        tester.element(find.byType(PlannerShell)),
      );
      final reviewTask =
          (await container
                  .read(taskRepositoryProvider)
                  .getTask(
                    workspaceId: '674000000000000000000101',
                    taskId: '674000000000000000000505',
                  ))
              .valueOrNull!;
      for (final page in <String, String>{
        'board': '$w/tasks',
        'review':
            '$w/tasks/${reviewTask.id}/review/${reviewTask.currentUpdateId}',
        'list': '$w/tasks?view=list',
        'calendar': '$w/tasks?view=calendar',
        'new': '$w/tasks/new',
        'detail': '$w/tasks/674000000000000000000501',
        'progress': '$w/tasks/674000000000000000000501/progress',
        'queue': '$w/tasks?view=queue',
        'topics': '$w/tasks?view=topics',
        'settings': '$w/settings',
        'members': '$w/members',
        'import': '$w/tasks?view=import',
        'profile': '/profile',
      }.entries) {
        router.go(page.value);
        await tester.pumpAndSettle();
        await capture(page.key);
      }
    });
  }
}
