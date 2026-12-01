FROM debian:12.15-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        nginx \
        openssl \
        gettext-base \
        ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN rm -f /etc/nginx/sites-enabled/default \
    /etc/nginx/conf.d/default.conf \
    && mkdir -p /etc/nginx/ssl /var/www/html

COPY conf/default.conf.template /etc/nginx/templates/default.conf.template

COPY tools/entrypoint.sh /usr/local/bin/nginx-entrypoint.sh

RUN chmod 755 /usr/local/bin/nginx-entrypoint.sh

EXPOSE 443

ENTRYPOINT ["/usr/local/bin/nginx-entrypoint.sh"]