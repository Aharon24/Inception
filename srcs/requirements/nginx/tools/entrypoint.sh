#!/bin/sh

set -eu

: "${DOMAIN_NAME:?DOMAIN_NAME is not set}"

SSL_DIR="/etc/nginx/ssl"
SSL_CERT="${SSL_DIR}/nginx.crt"
SSL_KEY="${SSL_DIR}/nginx.key"

mkdir -p "$SSL_DIR"

if [ ! -s "$SSL_CERT" ] || [ ! -s "$SSL_KEY" ]; then
    echo "Generating TLS certificate for ${DOMAIN_NAME}..."

    umask 077

    openssl req \
        -x509 \
        -nodes \
        -days 365 \
        -newkey rsa:2048 \
        -keyout "$SSL_KEY" \
        -out "$SSL_CERT" \
        -subj "/CN=${DOMAIN_NAME}" \
        -addext "subjectAltName=DNS:${DOMAIN_NAME}"

    chmod 600 "$SSL_KEY"
    chmod 644 "$SSL_CERT"
fi

echo "Generating NGINX configuration..."

envsubst '${DOMAIN_NAME}' \
    < /etc/nginx/templates/default.conf.template \
    > /etc/nginx/conf.d/default.conf

echo "Checking NGINX configuration..."

nginx -t

echo "Starting NGINX..."

exec nginx -g "daemon off;"