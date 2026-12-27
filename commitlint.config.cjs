module.exports = {
  extends: ['@commitlint/config-conventional'],
  rules: {
    // Keep the type list from Conventional Commits and allow the scope used by
    // the monorepo (for example `mobile`, `server`, `dashboard`, `infra`). The
    // unified release pipeline reacts to release-worthy commits in any scope;
    // `chore(release)` from semantic-release-bot remains valid and non-rilis.
    'header-max-length': [2, 'always', 120],
  },
};
