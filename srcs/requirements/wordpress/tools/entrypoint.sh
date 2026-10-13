#!/bin/sh
set -e

DB_PASSWORD="$(cat /run/secrets/db_password)"
WP_ADMIN_PASSWORD="$(cat /run/secrets/wp_admin_password)"
WP_USER_PASSWORD="$(cat /run/secrets/wp_user_password)"

cd /var/www/html

echo "[wordpress] waiting for mariadb"
for i in $(seq 1 30); do
    mariadb-admin ping -h mariadb --silent 2>/dev/null && break
    sleep 2
done

if [ ! -f wp-load.php ]; then
    echo "[wordpress] downloading WordPress"
    wp core download --allow-root
fi

if [ ! -f wp-config.php ]; then
    wp config create --allow-root \
        --dbname="$MYSQL_DATABASE" --dbuser="$MYSQL_USER" \
        --dbpass="$DB_PASSWORD" --dbhost=mariadb:3306
fi
 
if ! wp core is-installed --allow-root 2>/dev/null; then
    wp core install --allow-root --skip-email \
        --url="https://$DOMAIN_NAME" --title="$WP_TITLE" \
        --admin_user="$WP_ADMIN_USER" --admin_password="$WP_ADMIN_PASSWORD" \
        --admin_email="$WP_ADMIN_EMAIL"
fi
 
if ! wp user get "$WP_USER" --allow-root > /dev/null 2>&1; then
    wp user create "$WP_USER" "$WP_USER_EMAIL" --role=author \
        --user_pass="$WP_USER_PASSWORD" --allow-root
fi
 
chown -R www-data:www-data /var/www/html
echo "[wordpress] ready for https://$DOMAIN_NAME"
 
exec "$@"