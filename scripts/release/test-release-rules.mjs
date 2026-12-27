import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { analyzeCommits } from '@semantic-release/commit-analyzer';

const require = createRequire(import.meta.url);
const config = require('../../release.config.cjs');

assert.deepEqual(config.branches, ['main']);
assert.equal(config.tagFormat, 'v${version}');

const pluginNames = config.plugins.map((plugin) => (Array.isArray(plugin) ? plugin[0] : plugin));
assert.deepEqual(
  pluginNames,
  [
    '@semantic-release/commit-analyzer',
    '@semantic-release/release-notes-generator',
    '@semantic-release/changelog',
    '@semantic-release/exec',
    '@semantic-release/git',
    '@semantic-release/github',
  ],
  'plugin order must keep changelog -> exec -> git -> github',
);

function pluginConfig(name) {
  const entry = config.plugins.find(
    (plugin) => Array.isArray(plugin) && plugin[0] === name,
  );
  assert.ok(entry, `${name} plugin missing`);
  return entry[1] ?? {};
}

const analyzerConfig = pluginConfig('@semantic-release/commit-analyzer');
const changelogConfig = pluginConfig('@semantic-release/changelog');
const execConfig = pluginConfig('@semantic-release/exec');
const gitConfig = pluginConfig('@semantic-release/git');
const githubConfig = pluginConfig('@semantic-release/github');

assert.equal(changelogConfig.changelogFile, 'CHANGELOG.md');
assert.equal(changelogConfig.changelogTitle, '# Changelog');

assert.equal(
  execConfig.prepareCmd,
  'bash scripts/release/prepare-monorepo-release.sh "${nextRelease.version}" "${nextRelease.gitTag}"',
);
assert.equal(execConfig.publishCmd, undefined, 'Docker build/push must run in prepare before tagging');

assert.equal(gitConfig.message, 'chore(release): v${nextRelease.version} [skip ci]');
assert.deepEqual(gitConfig.assets, [
  'CHANGELOG.md',
  'package.json',
  'apps/dashboard/package.json',
  'apps/dashboard/src/lib/apkRelease.ts',
  'apps/mobile/pubspec.yaml',
  'apps/mobile/lib/core/theme/app_tokens.dart',
  'infra/docker/compose.mono.yaml',
  'infra/docker/.env.mono.example',
]);
assert.deepEqual(
  githubConfig.assets.map((asset) => asset.path),
  [
    'release-dist/tvri-security-android-universal.apk',
    'release-dist/update-manifest.json',
    'release-dist/SHA256SUMS.txt',
  ],
);
assert.equal(githubConfig.successComment, false);
assert.equal(githubConfig.failComment, false);
assert.equal(githubConfig.releasedLabels, false);

const logger = { log: () => {}, error: () => {} };

async function releaseFor(messages) {
  return analyzeCommits(analyzerConfig, {
    cwd: process.cwd(),
    logger,
    commits: messages.map((message, index) => ({
      hash: `test-${index}`,
      message,
    })),
  });
}

const cases = [
  ['fix(mobile): repair patrol photo upload', 'patch'],
  ['feat(mobile): add patrol update center', 'minor'],
  ['perf(mobile): optimize checkpoint image loading', 'patch'],
  ['revert(mobile): undo patrol checkpoint change', 'patch'],
  ['feat(mobile)!: redesign offline sync protocol', 'major'],
  ['fix(mobile): change sync contract\n\nBREAKING CHANGE: outbox format changed', 'major'],
  ['fix(server): resolve API validation error', 'patch'],
  ['feat(dashboard): redesign patrol monitor', 'minor'],
  ['feat(infra): enable automatic migrations on boot', 'minor'],
  ['perf(server): cache dashboard aggregates', 'patch'],
  ['fix(infra): harden container entrypoint', 'patch'],
  ['feat(server)!: drop legacy endpoint', 'major'],
  ['fix(dashboard): adjust admin form\n\nBREAKING CHANGE: field renamed', 'major'],
  ['feat: add unscoped feature', 'minor'],
  ['fix: unscoped bugfix', 'patch'],
  ['feat!: breaking unscoped feature', 'major'],
  ['docs(mobile): update installation guide', null],
  ['test(server): add outbox regression tests', null],
  ['chore(mobile): bump pubspec', null],
  ['ci(infra): optimize docker build', null],
  ['build(server): update composer dependencies', null],
  ['style(dashboard): format overview cards', null],
  ['refactor(server): extract update helper', null],
  ['chore: housekeeping', null],
  ['chore(release): v0.3.1 [skip ci]', null],
  ['chore(release): v0.4.0 [skip ci]', null],
];

let scenarioCount = 0;
for (const [message, expected] of cases) {
  const actual = await releaseFor([message]);
  assert.equal(actual, expected, `${message} -> ${actual}, expected ${expected}`);
  scenarioCount++;
}

const multiCases = [
  [['fix(mobile): one', 'feat(mobile): two'], 'minor', 'highest release wins across commits'],
  [['feat(mobile): two', 'fix(mobile): one'], 'minor', 'highest release wins regardless of order'],
  [['fix(mobile): one', 'feat(mobile)!: breaking'], 'major', 'breaking change wins'],
  [['feat(server): api', 'fix(dashboard): ui'], 'minor', 'multiple scopes combine release level'],
  [['chore(server): cleanup', 'fix(infra): deploy'], 'patch', 'housekeeping does not suppress release'],
  [['chore(release): v0.4.0 [skip ci]', 'docs(server): guide'], null, 'bot and docs commits do not release'],
  [[], null, 'empty range means no release'],
];

for (const [messages, expected, label] of multiCases) {
  const actual = await releaseFor(messages);
  assert.equal(actual, expected, `${label}: ${actual}, expected ${expected}`);
  scenarioCount++;
}

console.log(`Release rules OK: ${scenarioCount} skenario`);
