#!/usr/bin/env node
import { createHash } from 'node:crypto';
import { readdirSync, readFileSync, statSync, writeFileSync, mkdirSync, existsSync } from 'node:fs';
import { join, relative } from 'node:path';
import { spawnSync } from 'node:child_process';

const root = process.cwd();
const markerDir = join(root, '.wispbyte');
const markerPath = join(markerDir, 'build-cache.json');
const ignored = new Set(['node_modules', 'dist', '.git', '.turbo', '.vite', 'coverage']);
const hash = createHash('sha256');
const workspaces = [];

for (const file of ['package.json', 'package-lock.json']) {
  const path = join(root, file);
  if (existsSync(path)) {
    hash.update(file);
    hash.update(readFileSync(path));
  }
}

function walk(dir) {
  for (const name of readdirSync(dir).sort()) {
    if (ignored.has(name) || name === '.wispbyte') continue;
    const path = join(dir, name);
    const info = statSync(path);
    if (info.isDirectory()) walk(path);
    else if (info.isFile()) {
      hash.update(relative(root, path));
      hash.update(readFileSync(path));
    }
  }
}

for (const base of ['packages', 'apps']) {
  const folder = join(root, base);
  if (!existsSync(folder)) continue;
  for (const name of readdirSync(folder).sort()) {
    const dir = join(folder, name);
    const manifestPath = join(dir, 'package.json');
    if (!existsSync(manifestPath)) continue;
    const manifest = JSON.parse(readFileSync(manifestPath, 'utf8'));
    if (manifest.scripts?.build) workspaces.push({ dir, manifest });
    walk(dir);
  }
}

const fingerprint = hash.digest('hex');
let cached = null;
try {
  cached = JSON.parse(readFileSync(markerPath, 'utf8'));
} catch {}

const outputsExist = workspaces.every(({ dir, manifest }) =>
  !/(^|\\s)(vite|tsup|esbuild|webpack|rollup|node build\\.mjs)/.test(manifest.scripts.build) ||
  existsSync(join(dir, 'dist'))
);

if (cached?.fingerprint === fingerprint && outputsExist) {
  console.log('[StikSound] Build cache hit: workspace sources unchanged; skipping build.');
  process.exit(0);
}

console.log('[StikSound] Build cache miss: building changed workspaces...');
const result = spawnSync('npm', ['run', '--workspaces', '--if-present', 'build'], {
  cwd: root,
  stdio: 'inherit',
  shell: process.platform === 'win32'
});
if (result.error) throw result.error;
if (result.status !== 0) process.exit(result.status ?? 1);

mkdirSync(markerDir, { recursive: true });
writeFileSync(markerPath, JSON.stringify({ fingerprint, builtAt: new Date().toISOString() }, null, 2));
console.log('[StikSound] Build completed and cache saved.');
