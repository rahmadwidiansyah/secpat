#!/bin/sh
set -eu

# Cache Laravel bootstrapping once per container start. Environment comes from
# the runtime, never from a baked .env file.
if [ "${SECPAT_SKIP_CACHE:-0}" != "1" ]; then
  php artisan package:discover --ansi >/dev/null 2>&1 || true
  php artisan config:cache
  php artisan route:cache
  php artisan view:cache
fi

exec "$@"
