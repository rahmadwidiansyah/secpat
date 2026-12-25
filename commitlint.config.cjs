module.exports = {
  extends: ['@commitlint/config-conventional'],
  rules: {
    // Keep the type list from Conventional Commits and allow the scope used by
    // the monorepo (for example `mobile`, `server`, `dashboard`). The release
    // workflow only reacts to `mobile`.
    'header-max-length': [2, 'always', 120],
  },
};
