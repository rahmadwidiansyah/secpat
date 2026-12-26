#!/bin/sh
set -eu

# Cache Laravel bootstrapping and run pending migrations once per runtime
# container start (skip one-off utility commands such as key:generate).
# Environment comes from the runtime, never from a baked .env file.
is_runtime_cmd=0
case "${1:-}" in
  php-fpm) is_runtime_cmd=1 ;;
  php)
    case "${2:-}:${3:-}" in
      artisan:queue:work|artisan:schedule:work|/var/www/html/artisan:queue:work|/var/www/html/artisan:schedule:work)
        is_runtime_cmd=1
        ;;
    esac
    ;;
esac

if [ "$is_runtime_cmd" = "1" ]; then
  if [ "${SECPAT_SKIP_CACHE:-0}" != "1" ]; then
    php /var/www/html/artisan package:discover --ansi >/dev/null 2>&1 || true
    php /var/www/html/artisan config:cache
    php /var/www/html/artisan route:cache
    php /var/www/html/artisan view:cache
  fi

  if [ "${SECPAT_RUN_MIGRATIONS:-1}" = "1" ]; then
    php /var/www/html/artisan db:auto-migrate
  fi
fi

exec "$@"
