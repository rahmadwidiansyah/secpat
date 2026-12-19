# syntax=docker/dockerfile:1.7

# --- 1. Dashboard SPA build ---------------------------------------------------
FROM node:24-alpine AS dashboard-build
WORKDIR /app
ARG VITE_API_BASE_URL=/api/v1
ENV VITE_API_BASE_URL=$VITE_API_BASE_URL
COPY apps/dashboard/package.json apps/dashboard/package-lock.json ./
RUN --mount=type=cache,target=/root/.npm \
    npm ci --ignore-scripts --no-audit --no-fund
COPY apps/dashboard/ ./
RUN npm run build

# --- 2. Laravel Composer vendor without dev packages --------------------------
FROM composer:2 AS vendor
WORKDIR /app
COPY apps/server/composer.json apps/server/composer.lock ./
RUN --mount=type=cache,target=/tmp/composer-cache \
    COMPOSER_CACHE_DIR=/tmp/composer-cache \
    composer install \
      --no-dev --no-interaction --no-progress --prefer-dist \
      --optimize-autoloader --no-scripts

# --- 3. Mono runtime: Nginx + PHP-FPM + Queue Worker + Scheduler --------------
FROM php:8.4-fpm-alpine AS runtime

RUN apk add --no-cache libpq nginx supervisor su-exec wget \
 && apk add --no-cache --virtual .build-deps $PHPIZE_DEPS postgresql-dev \
 && docker-php-ext-install -j"$(nproc)" pdo_pgsql opcache pcntl \
 && apk del .build-deps

COPY infra/deployment/server/php.ini /usr/local/etc/php/conf.d/99-secpat.ini
COPY infra/deployment/mono/php-fpm.conf /usr/local/etc/php-fpm.d/zz-secpat.conf
COPY infra/deployment/mono/nginx.conf /etc/nginx/nginx.conf
COPY infra/deployment/mono/supervisord.conf /etc/supervisord.conf
COPY infra/deployment/mono/docker-entrypoint.sh /usr/local/bin/docker-entrypoint
RUN chmod +x /usr/local/bin/docker-entrypoint

WORKDIR /var/www/html
COPY --chown=www-data:www-data apps/server/ ./
COPY --from=vendor --chown=www-data:www-data /app/vendor ./vendor
COPY --from=dashboard-build /app/dist /usr/share/nginx/html

# Seeders ship in the runtime image for manual execution, e.g.
#   su-exec www-data php artisan db:seed --class=TvriSiteSeeder --force
RUN test -f database/seeders/TvriSiteSeeder.php \
 && test -f database/seeders/TvriOperationalDemoSeeder.php

RUN mkdir -p \
      storage/app/private \
      storage/framework/cache \
      storage/framework/sessions \
      storage/framework/views \
      storage/logs \
      bootstrap/cache \
      /var/log/supervisor \
 && chown -R www-data:www-data storage bootstrap/cache

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
  CMD wget -qO- http://127.0.0.1/up >/dev/null || exit 1

ENTRYPOINT ["docker-entrypoint"]
CMD ["supervisord", "-n", "-c", "/etc/supervisord.conf"]
