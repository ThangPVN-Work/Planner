import 'package:analyzer/dart/ast/ast.dart';

const uiProperties = {
  'text',
  'label',
  'tooltip',
  'hintText',
  'labelText',
  'errorText',
  'helperText',
  'title',
  'message',
  'confirmLabel',
  'cancelLabel',
  'semanticsLabel',
  'alt',
  'subtitle',
  'successMessage',
  'loadingMessage',
  'emptyMessage',
  'description',
};
const englishLabels = {
  'Planner',
  'Board',
  'List',
  'Calendar',
  'Gantt',
  'My tasks',
  'Workspace',
  'Owner',
  'Member',
  'Admin',
  'Topic',
  'Status',
  'Label',
  'Deadline',
  'Dashboard',
  'Repositories',
  'To Do',
  'In Progress',
  'In Review',
  'Done',
  'Completed',
  'GitHub',
  'Google',
  'Butter',
  'Teal',
  'Green',
  'Coral',
  'Red',
  'Neutral',
  'Cao',
  'Import task',
  'Topic & Label',
  'Email Google',
  'Tham gia workspace',
  'Workspace Owner',
  'Workspace Member',
};
bool hasVietnamese(String value) => RegExp(r'[À-ỹĐđ]').hasMatch(value);

bool isDisplayString(StringLiteral node) {
  if (node.parent is Directive || node.parent is AdjacentStrings) return false;
  final text = node is StringInterpolation
      ? node.elements
            .whereType<InterpolationString>()
            .map((e) => e.value)
            .join()
      : node.stringValue ?? '';
  if (text.trim().isEmpty || RegExp(r'^[\s/.,:;|_\-]*$').hasMatch(text)) {
    return false;
  }
  if (hasVietnamese(text) || englishLabels.contains(text)) return true;
  bool mapValue = false;
  for (AstNode? p = node.parent; p != null; p = p.parent) {
    if (p is IndexExpression &&
        p.index.offset <= node.offset &&
        p.index.end >= node.end) {
      return false;
    }
    if (p is MapLiteralEntry) {
      if (p.key.offset <= node.offset && p.key.end >= node.end) return false;
      mapValue = true;
    }
    if (mapValue &&
        p is VariableDeclaration &&
        {"menu", "modes", "priorities"}.contains(p.name.lexeme)) {
      return true;
    }
    if (p is MethodDeclaration &&
        p.isGetter &&
        p.name.lexeme.toLowerCase().contains("label")) {
      return true;
    }
    if (p is InterpolationExpression || p is DartPattern || p is FunctionBody) {
      return false;
    }
    if (p is BinaryExpression &&
        {'==', '!=', '<', '>', '<=', '>='}.contains(p.operator.lexeme)) {
      return false;
    }
    if (p is NamedArgument && uiProperties.contains(p.name.lexeme)) return true;
    if (p is ArgumentList) {
      final parent = p.parent;
      final type = parent is InstanceCreationExpression
          ? parent.constructorName.type.toSource().split('.').last
          : parent is MethodInvocation
          ? parent.methodName.name
          : '';
      final index = type == 'Failure' ? 1 : 0;
      if (!{
            'Text',
            'plannerField',
            'filter',
            'FormatException',
            'StateError',
            'ArgumentError',
            'Failure',
          }.contains(type) ||
          p.arguments.length <= index) {
        return false;
      }
      final argument = p.arguments[index];
      return argument.offset <= node.offset && argument.end >= node.end;
    }
    if (p is Statement || p is ClassDeclaration || p is CompilationUnit) {
      return false;
    }
  }
  return false;
}
