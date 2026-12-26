const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '..');
const args = process.argv.slice(2);
if (args.some((arg) => arg !== '--dry-run')) {
  console.error('Usage: npm run setup:structure -- [--dry-run]');
  process.exit(1);
}
const dryRun = args.includes('--dry-run');
const files = new Map();
const placeholder =
  '// Structure only: implement this file following PLANNER_BACKEND_SUPER_GUIDE.md.\nexport {};\n';

for (const name of ['database', 'firebase', 'redis', 'storage', 'github']) {
  const className = name[0].toUpperCase() + name.slice(1);
  files.set(
    `src/infrastructure/${name}/${name}.module.ts`,
    `import { Module } from '@nestjs/common';\n\n// Add providers and connections following the configuration guide.\n@Module({})\nexport class ${className}Module {}\n`,
  );
}
files.set(
  'src/modules/health/health.controller.ts',
  "import { Controller } from '@nestjs/common';\n\n// Add liveness/readiness endpoints following the configuration guide.\n@Controller('health')\nexport class HealthController {}\n",
);
files.set(
  'src/modules/health/health.module.ts',
  "import { Module } from '@nestjs/common';\nimport { HealthController } from './health.controller.js';\n\n@Module({ controllers: [HealthController] })\nexport class HealthModule {}\n",
);
for (const name of [
  'src/common/constants/app.constants.ts',
  'src/common/constants/environment.constants.ts',
  'src/common/constants/injection-tokens.constants.ts',
  'src/common/http/request-id.util.ts',
  'src/common/http/request-response-logging.interceptor.ts',
  'src/config/environment.validation.ts',
  'src/infrastructure/redis/redis-lifecycle.service.ts',
]) {
  files.set(name, placeholder);
}
files.set('secrets/.gitkeep', '');
files.set('.env', '# Local configuration. Do not commit secrets.\n');
files.set('.node-version', '22.19.0\n');
files.set('.nvmrc', '22.19.0\n');
files.set(
  '.editorconfig',
  'root = true\n\n[*]\ncharset = utf-8\nend_of_line = lf\ninsert_final_newline = true\nindent_style = space\nindent_size = 2\ntrim_trailing_whitespace = true\n\n[*.md]\ntrim_trailing_whitespace = false\n',
);

// Keep the public environment template consistent with the guide.
const guidePath = path.resolve(root, '../docs/backend/PLANNER_BACKEND_SUPER_GUIDE.md');
const guide = fs.readFileSync(guidePath, 'utf8');
const envTemplate = guide.match(/### 7\.1\.[\s\S]*?```dotenv\r?\n([\s\S]*?)```/);
if (!envTemplate) {
  console.error('Could not locate section 7.1 environment template in the guide.');
  process.exit(1);
}
files.set('.env.example', envTemplate[1].replace(/\r\n/g, '\n'));

for (const [relativePath, content] of files) {
  const target = path.join(root, relativePath);
  if (fs.existsSync(target)) {
    console.log(`skip ${relativePath} (already exists)`);
    continue;
  }
  if (!dryRun) {
    fs.mkdirSync(path.dirname(target), { recursive: true });
    fs.writeFileSync(target, content, { encoding: 'utf8', flag: 'wx' });
  }
  console.log(`${dryRun ? '[dry-run] create' : 'created'} ${relativePath}`);
}
console.log('\nStructure only. Configure infrastructure and wire modules into AppModule following the guide.');
