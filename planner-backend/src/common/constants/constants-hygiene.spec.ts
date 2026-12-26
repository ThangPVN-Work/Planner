import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import ts from 'typescript';

function controllerFiles(directory: string): string[] {
  return readdirSync(directory, { withFileTypes: true }).flatMap((entry) => {
    const name = join(directory, entry.name);
    return entry.isDirectory()
      ? controllerFiles(name)
      : name.endsWith('.controller.ts')
        ? [name]
        : [];
  });
}

it('keeps HTTP resource paths in route constants instead of controller literals', () => {
  const violations: string[] = [];
  const decorators = new Set([
    'Controller',
    'Get',
    'Post',
    'Put',
    'Patch',
    'Delete',
  ]);
  for (const file of controllerFiles(
    fileURLToPath(new URL('../../modules/', import.meta.url)),
  )) {
    const source = ts.createSourceFile(
      file,
      readFileSync(file, 'utf8'),
      ts.ScriptTarget.Latest,
      true,
    );
    const visit = (node: ts.Node): void => {
      if (
        ts.isCallExpression(node) &&
        ts.isIdentifier(node.expression) &&
        decorators.has(node.expression.text) &&
        node.arguments[0]
      ) {
        const inspect = (argument: ts.Node): void => {
          if (ts.isStringLiteralLike(argument)) {
            const location = source.getLineAndCharacterOfPosition(
              argument.getStart(source),
            );
            violations.push(file + ':' + String(location.line + 1));
          }
          ts.forEachChild(argument, inspect);
        };
        inspect(node.arguments[0]);
      }
      ts.forEachChild(node, visit);
    };
    visit(source);
  }
  expect(violations).toEqual([]);
});
