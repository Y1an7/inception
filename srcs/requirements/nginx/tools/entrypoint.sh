#!/bin/sh
set -e

mkdir -p /etc/nginx/ssl
if [ ! -f /etc/nginx/ssl/inception.crt ]; then
	echo "[nginx] creating a self-signed certificate for $DOMAIN_NAME"
	openssl req -x509 -nodes -newkey rsa:2048 -days 365 \
		-keyout /etc/nginx/ssl/inception.key \
		-out /etc/nginx/ssl/inception.crt \
		-subj "/CN=$DOMAIN_NAME" 2> /dev/null
	chmod 600 /etc/nginx/ssl/inception.key
fi

sed "s/__DOMAIN_NAME__/$DOMAIN_NAME/g" /etc/nginx/templates/inception.conf \
	> /etc/nginx/conf.d/inception.conf

nginx -t
exec "$@"