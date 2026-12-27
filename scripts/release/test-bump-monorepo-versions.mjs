import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { copyFileSync, mkdirSync, mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const scriptDir = dirname(fileURLToPath(import.meta.url));
const repoRoot = resolve(scriptDir, '..', '..');
const scriptPath = join(scriptDir, 'bump-monorepo-versions.mjs');

const fixtures = [
  'package.json',
  'apps/dashboard/package.json',
  'apps/dashboard/src/lib/apkRelease.ts',
  'apps/mobile/pubspec.yaml',
  'apps/mobile/lib/core/theme/app_tokens.dart',
  'infra/docker/compose.mono.yaml',
  'infra/docker/.env.mono.example',
];

function makeFixture() {
  const root = mkdtempSync(join(tmpdir(), 'secpat-bump-'));
  for (const relative of fixtures) {
    const target = join(root, relative);
    mkdirSync(dirname(target), { recursive: true });
    copyFileSync(join(repoRoot, relative), target);
  }
  return root;
}

function run(root, args, env = {}) {
  return spawnSync(process.execPath, [scriptPath, ...args, root], {
    encoding: 'utf8',
    env: {
      ...process.env,
      GITHUB_REPOSITORY: 'rahmadwidiansyah/secpat',
      ...env,
    },
  });
}

function snapshot(root) {
  return Object.fromEntries(
    fixtures.map((relative) => [relative, readFileSync(join(root, relative), 'utf8')]),
  );
}

const root = makeFixture();
try {
  const first = run(root, ['0.4.0', '4000', 'v0.4.0']);
  assert.equal(first.status, 0, first.stderr);
  assert.match(first.stdout, /updated package\.json/);
  assert.match(first.stdout, /Versi monorepo diselaraskan ke v0\.4\.0/);

  const afterFirst = snapshot(root);
  assert.equal(JSON.parse(afterFirst['package.json']).version, '0.4.0');
  assert.equal(JSON.parse(afterFirst['apps/dashboard/package.json']).version, '0.4.0');
  assert.match(
    afterFirst['apps/dashboard/src/lib/apkRelease.ts'],
    /tag: 'v0\.4\.0'/,
  );
  assert.match(
    afterFirst['apps/dashboard/src/lib/apkRelease.ts'],
    /url: 'https:\/\/github\.com\/rahmadwidiansyah\/secpat\/releases\/download\/v0\.4\.0\/tvri-security-android-universal\.apk'/,
  );
  assert.match(afterFirst['apps/mobile/pubspec.yaml'], /^version: 0\.4\.0\+4000$/m);
  assert.match(
    afterFirst['apps/mobile/lib/core/theme/app_tokens.dart'],
    /const String appVersion = '0\.4\.0';/,
  );
  assert.match(
    afterFirst['infra/docker/compose.mono.yaml'],
    /\$\{SECPAT_VERSION:-v0\.4\.0\}/,
  );
  assert.match(afterFirst['infra/docker/.env.mono.example'], /^SECPAT_VERSION=v0\.4\.0$/m);
  assert.match(
    afterFirst['infra/docker/.env.mono.example'],
    /ghcr\.io\/rahmadwidiansyah\/secpat:v0\.4\.0/,
  );

  const second = run(root, ['0.4.0', '4000', 'v0.4.0']);
  assert.equal(second.status, 0, second.stderr);
  assert.match(second.stdout, /unchanged package\.json/);
  assert.deepEqual(snapshot(root), afterFirst, 'second run must be idempotent');

  const customRepoRoot = makeFixture();
  try {
    const custom = run(customRepoRoot, ['1.2.3', '1002003', 'v1.2.3'], {
      GITHUB_REPOSITORY: 'example-org/custom-repo',
    });
    assert.equal(custom.status, 0, custom.stderr);
    const apkRelease = readFileSync(
      join(customRepoRoot, 'apps/dashboard/src/lib/apkRelease.ts'),
      'utf8',
    );
    assert.match(
      apkRelease,
      /https:\/\/github\.com\/example-org\/custom-repo\/releases\/download\/v1\.2\.3\/tvri-security-android-universal\.apk/,
    );
  } finally {
    rmSync(customRepoRoot, { recursive: true, force: true });
  }

  const invalidCases = [
    [['0.4.0', '4000', 'v0.4.1'], /harus sama dengan/],
    [['0.4', '4000', 'v0.4'], /SemVer tidak valid/],
    [['0.4.0', '0', 'v0.4.0'], /versionCode harus bilangan bulat positif/],
  ];
  for (const [args, expectedError] of invalidCases) {
    const result = run(root, args);
    assert.notEqual(result.status, 0, `expected failure for ${args.join(' ')}`);
    assert.match(result.stderr, expectedError);
  }
  assert.deepEqual(snapshot(root), afterFirst, 'failed runs must not modify files');

  const missingRoot = makeFixture();
  try {
    rmSync(join(missingRoot, 'infra/docker/compose.mono.yaml'));
    const missing = run(missingRoot, ['0.5.0', '5000', 'v0.5.0']);
    assert.notEqual(missing.status, 0);
    assert.match(missing.stderr, /compose\.mono\.yaml/);
  } finally {
    rmSync(missingRoot, { recursive: true, force: true });
  }

  console.log('Bump versions OK: update semua referensi, idempoten, validasi input, custom repo');
} finally {
  rmSync(root, { recursive: true, force: true });
}
