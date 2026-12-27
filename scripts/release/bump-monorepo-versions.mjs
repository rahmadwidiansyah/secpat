#!/usr/bin/env node
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const SCRIPT_DIR = dirname(fileURLToPath(import.meta.url));
const DEFAULT_ROOT = resolve(SCRIPT_DIR, '..', '..');
const APK_ASSET = 'tvri-security-android-universal.apk';

function fail(message) {
  console.error(`bump-monorepo-versions: ${message}`);
  process.exit(1);
}

const [version, versionCode, tag, rootArg] = process.argv.slice(2);

if (!version || !versionCode || !tag) {
  fail('usage: bump-monorepo-versions.mjs <version> <versionCode> <tag> [rootDir]');
}
if (!/^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)$/.test(version)) {
  fail(`versi SemVer tidak valid: '${version}'`);
}
if (!/^[1-9]\d*$/.test(versionCode)) {
  fail(`versionCode harus bilangan bulat positif: '${versionCode}'`);
}
if (tag !== `v${version}`) {
  fail(`tag '${tag}' harus sama dengan 'v${version}'`);
}

const root = resolve(rootArg || DEFAULT_ROOT);
const repository = process.env.GITHUB_REPOSITORY || 'rahmadwidiansyah/secpat';
if (!/^[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+$/.test(repository)) {
  fail(`GITHUB_REPOSITORY tidak valid: '${repository}'`);
}

const apkUrl = `https://github.com/${repository}/releases/download/${tag}/${APK_ASSET}`;

function updateFile(relativePath, transform, verify) {
  const file = resolve(root, relativePath);
  let source;
  try {
    source = readFileSync(file, 'utf8');
  } catch (error) {
    fail(`tidak dapat membaca ${relativePath}: ${error.message}`);
  }

  const next = transform(source);
  if (typeof next !== 'string') {
    fail(`${relativePath}: transform tidak mengembalikan isi file`);
  }
  if (!verify(next)) {
    fail(`${relativePath}: hasil pembaruan tidak valid`);
  }

  if (next !== source) {
    writeFileSync(file, next, 'utf8');
    console.log(`updated ${relativePath}`);
  } else {
    console.log(`unchanged ${relativePath}`);
  }
}

function updatePackageJson(source) {
  return source.replace(/("version"\s*:\s*")[^"]*(")/, `$1${version}$2`);
}

function verifyPackageJson(source) {
  try {
    const parsed = JSON.parse(source);
    return parsed.version === version;
  } catch {
    return false;
  }
}

function updateApkRelease(source) {
  const blockPattern = /export const FALLBACK_APK_RELEASE: ApkRelease = \{[\s\S]*?\n\};/;
  const match = source.match(blockPattern);
  if (!match) {
    fail('block FALLBACK_APK_RELEASE tidak ditemukan di apps/dashboard/src/lib/apkRelease.ts');
  }

  let block = match[0];
  if (!/\btag:\s*'[^']*'/.test(block) || !/\burl:\s*'[^']*'/.test(block)) {
    fail('field tag/url FALLBACK_APK_RELEASE tidak ditemukan');
  }
  block = block
    .replace(/(\btag:\s*')[^']*(')/, `$1${tag}$2`)
    .replace(/(\burl:\s*')[^']*(')/, `$1${apkUrl}$2`);

  return source.replace(match[0], block);
}

function verifyApkRelease(source) {
  return source.includes(`tag: '${tag}'`) && source.includes(`url: '${apkUrl}'`);
}

function updatePubspec(source) {
  if (!/^version:\s*\S+\s*$/m.test(source)) {
    fail('baris version tidak ditemukan di apps/mobile/pubspec.yaml');
  }
  return source.replace(/^version:\s*\S+\s*$/m, `version: ${version}+${versionCode}`);
}

function verifyPubspec(source) {
  return source.includes(`version: ${version}+${versionCode}`);
}

function updateAppTokens(source) {
  if (!/const String appVersion = '[^']*';/.test(source)) {
    fail('konstanta appVersion tidak ditemukan di apps/mobile/lib/core/theme/app_tokens.dart');
  }
  return source.replace(/const String appVersion = '[^']*';/, `const String appVersion = '${version}';`);
}

function verifyAppTokens(source) {
  return source.includes(`const String appVersion = '${version}';`);
}

function updateComposeMono(source) {
  if (!/\$\{SECPAT_VERSION:-[^}]*\}/.test(source)) {
    fail('referensi ${SECPAT_VERSION:-...} tidak ditemukan di infra/docker/compose.mono.yaml');
  }
  return source.replace(/\$\{SECPAT_VERSION:-[^}]*\}/, `\${SECPAT_VERSION:-${tag}}`);
}

function verifyComposeMono(source) {
  return source.includes(`\${SECPAT_VERSION:-${tag}}`);
}

function updateEnvMonoExample(source) {
  if (!/^SECPAT_VERSION=.*$/m.test(source)) {
    fail('baris SECPAT_VERSION tidak ditemukan di infra/docker/.env.mono.example');
  }
  let next = source.replace(/^SECPAT_VERSION=.*$/m, `SECPAT_VERSION=${tag}`);
  next = next.replace(/(ghcr\.io\/[^\s:]+:)(v\d+\.\d+\.\d+)/g, `$1${tag}`);
  return next;
}

function verifyEnvMonoExample(source) {
  return source.includes(`SECPAT_VERSION=${tag}`);
}

updateFile('package.json', updatePackageJson, verifyPackageJson);
updateFile('apps/dashboard/package.json', updatePackageJson, verifyPackageJson);
updateFile('apps/dashboard/src/lib/apkRelease.ts', updateApkRelease, verifyApkRelease);
updateFile('apps/mobile/pubspec.yaml', updatePubspec, verifyPubspec);
updateFile('apps/mobile/lib/core/theme/app_tokens.dart', updateAppTokens, verifyAppTokens);
updateFile('infra/docker/compose.mono.yaml', updateComposeMono, verifyComposeMono);
updateFile('infra/docker/.env.mono.example', updateEnvMonoExample, verifyEnvMonoExample);

console.log(`Versi monorepo diselaraskan ke ${tag} (${version}+${versionCode})`);
