#!/bin/sh
set -eu

mkdir -p \
  /var/www/html/storage/app/private \
  /var/www/html/storage/framework/cache \
  /var/www/html/storage/framework/sessions \
  /var/www/html/storage/framework/views \
  /var/www/html/storage/logs \
  /var/www/html/bootstrap/cache

chown -R www-data:www-data /var/www/html/storage /var/www/html/bootstrap/cache

if [ "${1:-}" = "supervisord" ]; then
  if [ "${SECPAT_SKIP_CACHE:-0}" != "1" ]; then
    su-exec www-data php /var/www/html/artisan package:discover --ansi >/dev/null 2>&1 || true
    su-exec www-data php /var/www/html/artisan config:cache
    su-exec www-data php /var/www/html/artisan route:cache
    su-exec www-data php /var/www/html/artisan view:cache
  fi

  if [ "${SECPAT_RUN_MIGRATIONS:-0}" = "1" ]; then
    su-exec www-data php /var/www/html/artisan migrate --force
  fi
fi

exec "$@"
