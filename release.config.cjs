module.exports = {
  branches: ['main'],
  tagFormat: 'v${version}',
  plugins: [
    [
      '@semantic-release/commit-analyzer',
      {
        preset: 'conventionalcommits',
        presetConfig: {},
        // Semua scope monorepo (server, dashboard, mobile, infra, atau tanpa
        // scope) mengikuti aturan SemVer yang sama. Tipe housekeeping dibuat
        // eksplisit false agar fallback default analyzer tidak memicu rilis.
        releaseRules: [
          { breaking: true, release: 'major' },
          { revert: true, release: 'patch' },
          { type: 'revert', release: 'patch' },
          { type: 'feat', release: 'minor' },
          { type: 'fix', release: 'patch' },
          { type: 'perf', release: 'patch' },
          { type: 'docs', release: false },
          { type: 'test', release: false },
          { type: 'chore', release: false },
          { type: 'ci', release: false },
          { type: 'build', release: false },
          { type: 'style', release: false },
          { type: 'refactor', release: false },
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
      '@semantic-release/changelog',
      {
        changelogFile: 'CHANGELOG.md',
        changelogTitle: '# Changelog',
      },
    ],
    [
      '@semantic-release/exec',
      {
        prepareCmd:
          'bash scripts/release/prepare-monorepo-release.sh "${nextRelease.version}" "${nextRelease.gitTag}"',
      },
    ],
    [
      '@semantic-release/git',
      {
        message: 'chore(release): v${nextRelease.version} [skip ci]',
        assets: [
          'CHANGELOG.md',
          'package.json',
          'apps/dashboard/package.json',
          'apps/dashboard/src/lib/apkRelease.ts',
          'apps/mobile/pubspec.yaml',
          'apps/mobile/lib/core/theme/app_tokens.dart',
          'infra/docker/compose.mono.yaml',
          'infra/docker/.env.mono.example',
        ],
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
