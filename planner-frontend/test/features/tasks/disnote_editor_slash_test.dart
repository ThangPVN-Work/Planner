import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:planner_frontend/features/tasks/presentation/widgets/disnote_editor_panel.dart';

void main() {
  Widget buildSubject(DisNoteEditorController controller) {
    return ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: DisNoteEditorPanel(controller: controller),
          ),
        ),
      ),
    );
  }

  testWidgets('Typing / opens slash command menu and creates live checklist', (
    tester,
  ) async {
    final controller = DisNoteEditorController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildSubject(controller));
    // No preview/edit toggle button should exist in always-live mode.
    expect(find.text(AppStrings.editorXemTruoc), findsNothing);
    expect(find.text(AppStrings.editorSoanThao), findsNothing);

    await tester.enterText(find.byType(TextField), '/');
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.editorSlashTitle), findsOneWidget);
    expect(find.text(AppStrings.editorChecklist), findsOneWidget);

    await tester.tap(find.text(AppStrings.editorChecklist));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.check_box_outline_blank), findsOneWidget);
    expect(find.text(AppStrings.editorSlashTitle), findsNothing);

    // Clicking the checkbox toggles it live.
    await tester.tap(find.byIcon(Icons.check_box_outline_blank));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_box), findsOneWidget);
    expect(controller.buildDocument().blocks.first['type'], 'checklistItem');
    expect(
      (controller.buildDocument().blocks.first['props'] as Map)['checked'],
      isTrue,
    );
  });

  testWidgets('Slash query filters items and Enter creates live code block', (
    tester,
  ) async {
    final controller = DisNoteEditorController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildSubject(controller));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '/code');
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.editorMaCode), findsOneWidget);
    expect(find.text(AppStrings.editorSlashH1), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(controller.buildDocument().blocks.first['type'], 'codeBlock');
  });

  testWidgets('Escape dismisses slash menu and URL slash does not open it', (
    tester,
  ) async {
    final controller = DisNoteEditorController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildSubject(controller));
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'https://example.com');
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.editorSlashTitle), findsNothing);

    await tester.enterText(find.byType(TextField), '/');
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.editorSlashTitle), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.editorSlashTitle), findsNothing);
  });

  testWidgets('Typing markdown prefix converts block immediately in place', (
    tester,
  ) async {
    final controller = DisNoteEditorController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildSubject(controller));
    await tester.enterText(find.byType(TextField), '## Goal');
    await tester.pumpAndSettle();

    final block = controller.buildDocument().blocks.first;
    expect(block['type'], 'heading');
    expect((block['props'] as Map)['level'], 2);
    expect(find.text('Goal'), findsOneWidget);
  });

  testWidgets(
    'Pasting multi-line markdown converts to live blocks with 1, 2 numbering',
    (tester) async {
      final controller = DisNoteEditorController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(buildSubject(controller));
      await tester.enterText(
        find.byType(TextField),
        '## Mục tiêu\n'
        '- [x] Done task\n'
        '- [ ] Pending task\n'
        '### Ghi chú\n'
        '1. First item\n'
        '2. Second item\n'
        '> Important quote\n'
        '```dart\n'
        'final x = 1;\n'
        '```\n'
        '---',
      );
      await tester.pumpAndSettle();

      // Numbered list MUST start at 1., 2. (not block index 5., 6.).
      expect(find.text('1.'), findsOneWidget);
      expect(find.text('2.'), findsOneWidget);
      expect(find.byIcon(Icons.check_box), findsOneWidget);
      expect(find.byIcon(Icons.check_box_outline_blank), findsOneWidget);
      expect(find.text('dart'), findsOneWidget);
      expect(find.byType(Divider), findsOneWidget);

      final blocks = controller.buildDocument().blocks;
      final numbered = blocks
          .where((b) => b['type'] == 'numberedListItem')
          .toList();
      expect(numbered.length, 2);
      expect((numbered[0]['props'] as Map)['index'], 1);
      expect((numbered[1]['props'] as Map)['index'], 2);
    },
  );
}
