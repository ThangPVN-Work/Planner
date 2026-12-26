const { existsSync } = require('node:fs');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

// Prefer Git Bash on Windows: the system bash.exe may launch WSL instead.
const gitBashCandidates = [
  process.env.ProgramFiles &&
    path.join(process.env.ProgramFiles, 'Git', 'bin', 'bash.exe'),
  process.env.LOCALAPPDATA &&
    path.join(process.env.LOCALAPPDATA, 'Programs', 'Git', 'bin', 'bash.exe'),
].filter(Boolean);
const bash =
  process.platform === 'win32'
    ? gitBashCandidates.find((candidate) => existsSync(candidate))
    : 'bash';

if (!bash) {
  console.error('Git Bash was not found. Install Git for Windows to use this generator.');
  process.exit(1);
}

const result = spawnSync(
  bash,
  ['scripts/generate-module.sh', ...process.argv.slice(2)],
  { cwd: path.resolve(__dirname, '..'), stdio: 'inherit' },
);
if (result.error) console.error(result.error.message);
if (result.status !== null && result.status > 255) {
  console.error(
    `Git Bash could not start (Windows exit code 0x${result.status.toString(16)}). Repair Git for Windows and retry.`,
  );
}
process.exit(result.status ?? 1);
