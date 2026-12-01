FROM debian:12.15-slim

# Install PHP-FPM and required PHP extensions
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        tar \
        php8.2-cli \
        php8.2-fpm \
        php8.2-mysql \
        php8.2-curl \
        php8.2-gd \
        php8.2-mbstring \
        php8.2-xml \
        php8.2-zip \
    && rm -rf /var/lib/apt/lists/*

# Download WordPress source files
RUN mkdir -p /usr/src/wordpress /var/www/html \
    && curl -fsSL https://wordpress.org/latest.tar.gz \
        -o /tmp/wordpress.tar.gz \
    && tar -xzf /tmp/wordpress.tar.gz \
        --strip-components=1 \
        -C /usr/src/wordpress \
    && rm /tmp/wordpress.tar.gz

# Install WP-CLI
RUN curl -fsSL \
    https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar \
    -o /usr/local/bin/wp \
    && chmod 755 /usr/local/bin/wp

# PHP-FPM configuration
COPY conf/www.conf /etc/php/8.2/fpm/pool.d/www.conf

# Startup script
COPY tools/entrypoint.sh /usr/local/bin/wordpress-entrypoint.sh
COPY tools/manage-users.php /usr/local/bin/manage-users.php

RUN chmod 755 /usr/local/bin/wordpress-entrypoint.sh

WORKDIR /var/www/html

EXPOSE 9000

ENTRYPOINT ["/usr/local/bin/wordpress-entrypoint.sh"]
