# syntax=docker/dockerfile:1.7

# --- Vendor stage: composer dependencies without dev packages -------------
FROM composer:2 AS vendor
WORKDIR /app
COPY apps/server/composer.json apps/server/composer.lock ./
RUN --mount=type=cache,target=/tmp/composer-cache \
    COMPOSER_CACHE_DIR=/tmp/composer-cache \
    composer install \
      --no-dev --no-interaction --no-progress --prefer-dist \
      --optimize-autoloader --no-scripts

# --- Runtime stage: PHP-FPM for API and queue workers ---------------------
FROM php:8.4-fpm-alpine AS runtime
RUN apk add --no-cache libpq \
 && apk add --no-cache --virtual .build-deps $PHPIZE_DEPS postgresql-dev \
 && docker-php-ext-install -j"$(nproc)" pdo_pgsql opcache pcntl \
 && apk del .build-deps

COPY infra/deployment/server/php.ini /usr/local/etc/php/conf.d/99-secpat.ini
COPY infra/deployment/server/docker-entrypoint.sh /usr/local/bin/docker-entrypoint
RUN chmod +x /usr/local/bin/docker-entrypoint

WORKDIR /var/www/html
COPY --chown=www-data:www-data apps/server/ ./
COPY --from=vendor --chown=www-data:www-data /app/vendor ./vendor
RUN mkdir -p storage/framework/cache storage/framework/sessions storage/framework/views \
      storage/logs bootstrap/cache \
 && chown -R www-data:www-data storage bootstrap/cache

USER www-data
EXPOSE 9000
ENTRYPOINT ["docker-entrypoint"]
CMD ["php-fpm"]

# --- Web stage: nginx serving the Laravel public directory ---------------
FROM nginx:1.27-alpine AS web
COPY infra/reverse-proxy/nginx/default.conf /etc/nginx/conf.d/default.conf
COPY --from=runtime /var/www/html/public /var/www/html/public
EXPOSE 80
