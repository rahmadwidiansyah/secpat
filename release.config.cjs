module.exports = {
  branches: ['main'],
  tagFormat: 'mobile-v${version}',
  plugins: [
    [
      '@semantic-release/commit-analyzer',
      {
        preset: 'conventionalcommits',
        presetConfig: {},
        // Scope `mobile` alone triggers Android releases. The explicit
        // catch-all prevents unrelated commits from falling back to the
        // default semantic-release rules.
        releaseRules: [
          { breaking: true, scope: 'mobile', release: 'major' },
          { type: 'feat', scope: 'mobile', release: 'minor' },
          { type: 'fix', scope: 'mobile', release: 'patch' },
          { type: 'perf', scope: 'mobile', release: 'patch' },
          // Suppress the default semantic-release rules for every scope other
          // than `mobile`, including unscoped commits (`scope: null`).
          { scope: '!mobile', release: false },
          { scope: null, release: false },
        ],
      },
    ],
    [
      '@semantic-release/release-notes-generator',
      {
        preset: 'conventionalcommits',
        presetConfig: {
          types: [
            { type: 'feat', section: 'Fitur baru', hidden: false },
            { type: 'fix', section: 'Perbaikan bug', hidden: false },
            { type: 'perf', section: 'Optimasi', hidden: false },
            { type: 'revert', section: 'Revert', hidden: false },
            { type: 'docs', section: 'Dokumentasi', hidden: true },
            { type: 'test', section: 'Pengujian', hidden: true },
            { type: 'chore', section: 'Housekeeping', hidden: true },
            { type: 'ci', section: 'CI', hidden: true },
            { type: 'build', section: 'Build', hidden: true },
            { type: 'style', section: 'Gaya', hidden: true },
            { type: 'refactor', section: 'Refactor', hidden: true },
          ],
        },
      },
    ],
    [
      '@semantic-release/exec',
      {
        prepareCmd:
          'bash scripts/release/prepare-android-release.sh "${nextRelease.version}" "${nextRelease.gitTag}"',
      },
    ],
    [
      '@semantic-release/github',
      {
        assets: [
          {
            path: 'release-dist/tvri-security-android-universal.apk',
            label: 'TVRI Security Android APK (universal)',
          },
          {
            path: 'release-dist/update-manifest.json',
            label: 'Android update manifest',
          },
          {
            path: 'release-dist/SHA256SUMS.txt',
            label: 'SHA-256 checksums',
          },
        ],
        successComment: false,
        failComment: false,
        releasedLabels: false,
      },
    ],
  ],
};
