import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { analyzeCommits } from '@semantic-release/commit-analyzer';

const require = createRequire(import.meta.url);
const config = require('../../release.config.cjs');

assert.deepEqual(config.branches, ['main']);
assert.equal(config.tagFormat, 'mobile-v${version}');

const analyzer = config.plugins.find(
  (plugin) => Array.isArray(plugin) && plugin[0] === '@semantic-release/commit-analyzer',
);
assert.ok(analyzer, 'commit-analyzer plugin missing');
const pluginConfig = analyzer[1];

const logger = { log: () => {}, error: () => {} };

async function releaseFor(messages) {
  return analyzeCommits(pluginConfig, {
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
  ['feat(mobile)!: redesign offline sync protocol', 'major'],
  ['fix(mobile): change sync contract\n\nBREAKING CHANGE: outbox format changed', 'major'],
  ['docs(mobile): update installation guide', null],
  ['test(mobile): add outbox regression tests', null],
  ['chore(mobile): bump pubspec', null],
  ['fix(server): resolve API validation error', null],
  ['feat(dashboard): redesign patrol monitor', null],
  ['ci: optimize docker build', null],
  ['feat(server)!: drop legacy endpoint', null],
  ['feat: add unscoped feature', null],
  ['fix: unscoped bugfix', null],
];

for (const [message, expected] of cases) {
  const actual = await releaseFor([message]);
  assert.equal(actual, expected, `${message} -> ${actual}, expected ${expected}`);
}

assert.equal(
  await releaseFor(['fix(mobile): one', 'feat(mobile): two']),
  'minor',
  'highest release wins across commits',
);
assert.equal(
  await releaseFor(['feat(mobile): two', 'fix(mobile): one']),
  'minor',
  'highest release wins regardless of order',
);
assert.equal(
  await releaseFor(['fix(mobile): one', 'feat(mobile)!: breaking']),
  'major',
  'breaking mobile change wins',
);
assert.equal(
  await releaseFor(['fix(mobile): one', 'fix(server): two']),
  'patch',
  'unrelated commits do not suppress mobile release',
);
assert.equal(
  await releaseFor(['fix(server): one', 'feat(dashboard): two']),
  null,
  'no eligible mobile commit means no release',
);
assert.equal(
  await releaseFor(['chore(release): set version references to v0.2.2']),
  null,
  'release bookkeeping must not trigger a mobile release',
);
assert.equal(await releaseFor([]), null, 'empty range means no release');

console.log(`Release rules OK: ${cases.length + 7} skenario`);
