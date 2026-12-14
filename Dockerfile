# syntax=docker/dockerfile:1
# Student Management System (CakePHP 5 + SQLite) - Apache + PHP 8.3
#
# The repository holds only the app layer (src/, templates/, config/routes.php).
# At build time we create a fresh CakePHP skeleton and overlay our files on top,
# exactly like the manual steps in the README.
FROM php:8.3-apache

ARG CAKEPHP_VERSION="~5.0"
# "--no-dev" keeps the image small. If you ever run with DEBUG=true you must
# build with:  --build-arg COMPOSER_FLAGS=""   (DebugKit is a dev dependency)
ARG COMPOSER_FLAGS="--no-dev"

ENV COMPOSER_ALLOW_SUPERUSER=1 \
    COMPOSER_NO_INTERACTION=1 \
    DB_PATH=/var/www/data/student_management.sqlite

# System packages + PHP extensions (pdo_sqlite and mbstring are built into the base image)
RUN apt-get update \
 && apt-get install -y --no-install-recommends git unzip curl sqlite3 libicu-dev libzip-dev \
 && docker-php-ext-install -j"$(nproc)" intl zip \
 && a2enmod rewrite headers \
 && printf 'ServerTokens Prod\nServerSignature Off\n' > /etc/apache2/conf-available/hardening.conf \
 && a2enconf hardening \
 && rm -rf /var/lib/apt/lists/*

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

# 1) Fresh CakePHP skeleton
RUN composer create-project --prefer-dist --no-progress ${COMPOSER_FLAGS} \
      "cakephp/app:${CAKEPHP_VERSION}" /var/www/html

WORKDIR /var/www/html

# 2) Overlay our application files (COPY merges into the skeleton's folders)
COPY src/ ./src/
COPY templates/ ./templates/
COPY config/routes.php ./config/routes.php

# 3) Runtime configuration (SQLite + env-driven salt/debug) and Apache vhost
COPY docker/app_local.php ./config/app_local.php
COPY docker/apache-vhost.conf /etc/apache2/sites-available/000-default.conf
COPY database/schema.sql /usr/local/share/student-management/schema.sql
COPY docker/entrypoint.sh /usr/local/bin/entrypoint.sh

RUN chmod +x /usr/local/bin/entrypoint.sh \
 && mkdir -p /var/www/data \
 && chown -R www-data:www-data tmp logs /var/www/data

VOLUME ["/var/www/data"]
EXPOSE 80

HEALTHCHECK --interval=15s --timeout=5s --start-period=20s --retries=5 \
  CMD curl -fsS -o /dev/null http://localhost/students || exit 1

ENTRYPOINT ["entrypoint.sh"]
CMD ["apache2-foreground"]
