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

  testWidgets('Typing / opens slash command menu and inserts selected block', (
    tester,
  ) async {
    final controller = DisNoteEditorController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildSubject(controller));
    await tester.enterText(find.byType(TextField), '/');
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.editorSlashTitle), findsOneWidget);
    expect(find.text(AppStrings.editorChecklist), findsOneWidget);

    await tester.tap(find.text(AppStrings.editorChecklist));
    await tester.pumpAndSettle();

    expect(controller.textController.text, '- [ ] ');
    expect(find.text(AppStrings.editorSlashTitle), findsNothing);
  });

  testWidgets('Slash query filters items and Enter inserts active item', (
    tester,
  ) async {
    final controller = DisNoteEditorController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildSubject(controller));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Intro /code');
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.editorMaCode), findsOneWidget);
    expect(find.text(AppStrings.editorSlashH1), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(controller.textController.text, 'Intro ```\n\n```');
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

  testWidgets('Enter continues numbered and checklist items and clears empty', (
    tester,
  ) async {
    final controller = DisNoteEditorController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildSubject(controller));
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), '- [ ] Task 1');
    controller.textController.selection = const TextSelection.collapsed(
      offset: 12,
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(controller.textController.text, '- [ ] Task 1\n- [ ] ');

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(controller.textController.text, '- [ ] Task 1\n');

    await tester.enterText(find.byType(TextField), '1. First');
    controller.textController.selection = const TextSelection.collapsed(
      offset: 8,
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(controller.textController.text, '1. First\n2. ');
  });

  testWidgets('Preview toggle renders formatted blocks and toggles back', (
    tester,
  ) async {
    final controller = DisNoteEditorController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildSubject(controller));
    await tester.enterText(find.byType(TextField), '# Heading Demo');
    await tester.pump();

    await tester.tap(find.text(AppStrings.editorXemTruoc));
    await tester.pumpAndSettle();

    expect(find.text('Heading Demo'), findsOneWidget);
    expect(find.text(AppStrings.editorSoanThao), findsOneWidget);

    await tester.tap(find.text(AppStrings.editorSoanThao));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
  });
}
