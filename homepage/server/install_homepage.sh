#!/usr/bin/env bash
# Kurvenfieber-Homepage auf dem Hetzner-Server einrichten oder aktualisieren (Debian 12, als root).
# Aufruf:  bash /opt/kurvenfieber/spiel/homepage/server/install_homepage.sh kurvenfieber.io
# Mehrfach ausführbar: beim zweiten Mal werden nur die Dateien aktualisiert,
# config.php, Datenbank und Spieldatei bleiben unangetastet.
set -euo pipefail

DOMAIN="${1:-}"
SRC="$(cd "$(dirname "$0")/.." && pwd)"
DEST=/var/www/kurvenfieber
DB=kurvenfieber_web

if [[ $EUID -ne 0 ]]; then echo "Bitte als root ausführen."; exit 1; fi
if [[ -z "$DOMAIN" ]]; then echo "Aufruf: bash $0 DEINE-DOMAIN (z. B. kurvenfieber.io)"; exit 1; fi

echo "== 1/6 Pakete prüfen"
apt-get install -y -q nginx mariadb-server php-fpm php-mysql php-mbstring php-gd rsync certbot python3-certbot-nginx >/dev/null
PHPV="$(php -r 'echo PHP_MAJOR_VERSION.".".PHP_MINOR_VERSION;')"
SOCK="/run/php/php${PHPV}-fpm.sock"

echo "== 2/6 Dateien nach $DEST kopieren"
mkdir -p "$DEST/storage/downloads"
rsync -a --delete --exclude config.php --exclude storage/ --exclude server/ "$SRC/" "$DEST/"
chown -R root:root "$DEST"
chmod -R u=rwX,go=rX "$DEST"
# Spieldatei-Ordner: www-data darf nur lesen.
chown root:www-data "$DEST/storage" "$DEST/storage/downloads"
chmod 750 "$DEST/storage" "$DEST/storage/downloads"
mkdir -p "$DEST/storage/avatars"
chown www-data:www-data "$DEST/storage/avatars"
chmod 770 "$DEST/storage/avatars"

echo "== 3/6 Datenbank"
if [[ ! -f "$DEST/config.php" ]]; then
  PASS="$(head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 28)"
  mysql -e "CREATE DATABASE IF NOT EXISTS $DB CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
            CREATE USER IF NOT EXISTS '$DB'@'localhost' IDENTIFIED BY '$PASS';
            ALTER USER '$DB'@'localhost' IDENTIFIED BY '$PASS';
            GRANT SELECT, INSERT, UPDATE, DELETE, CREATE, INDEX, ALTER ON $DB.* TO '$DB'@'localhost';
            FLUSH PRIVILEGES;"
  sed -e "s#'HIER_STARKES_PASSWORT'#'$PASS'#" \
      -e "s#'https://kurvenfieber.io'#'https://$DOMAIN'#" \
      -e "s#__DIR__ . '/storage/downloads/#'$DEST/storage/downloads/#" \
      "$SRC/config.example.php" > "$DEST/config.php"
  echo "   config.php neu angelegt (Datenbank-Passwort zufällig erzeugt)."
else
  echo "   config.php gibt es schon, bleibt wie sie ist."
fi
# ALTER-Recht auch für ältere Installationen nachreichen (neue Spalten bei Updates)
mysql -e "GRANT ALTER ON $DB.* TO '$DB'@'localhost'; FLUSH PRIVILEGES;"
chown root:www-data "$DEST/config.php"
chmod 640 "$DEST/config.php"
KF_CONFIG="$DEST/config.php" php "$DEST/tools/setup.php" tabellen

echo "== 4/6 Nginx"
cat > /etc/nginx/conf.d/kurvenfieber_limits.conf <<'EOF'
# Bremst massenhafte Anfragen an Login/Registrierung (pro IP).
limit_req_zone $binary_remote_addr zone=kf_forms:10m rate=10r/m;
EOF
if [[ ! -f /etc/nginx/sites-available/kurvenfieber ]] || ! grep -q "ssl_certificate" /etc/nginx/sites-available/kurvenfieber; then
  sed -e "s#__DOMAIN__#$DOMAIN#g" -e "s#__SOCK__#$SOCK#g" "$SRC/server/nginx_kurvenfieber.conf" > /etc/nginx/sites-available/kurvenfieber
fi
ln -sf /etc/nginx/sites-available/kurvenfieber /etc/nginx/sites-enabled/kurvenfieber
if ! nginx -t; then
  # Fehlerhafte Seite sofort wieder abschalten, damit die anderen Seiten weiterlaufen.
  rm -f /etc/nginx/sites-enabled/kurvenfieber
  echo "!! Nginx-Test fehlgeschlagen, Kurvenfieber-Seite wieder deaktiviert. Ausgabe bitte an Claude schicken."
  exit 1
fi
systemctl reload nginx
systemctl restart "php${PHPV}-fpm"   # lädt neue PHP-Module (z. B. php-gd fürs Profilbild)

echo "== 5/6 HTTPS-Zertifikat"
if ! grep -q "ssl_certificate" /etc/nginx/sites-available/kurvenfieber; then
  if certbot --nginx --non-interactive --agree-tos --register-unsafely-without-email --redirect -d "$DOMAIN" -d "www.$DOMAIN"; then
    echo "   Zertifikat eingerichtet."
  else
    echo "   !! Zertifikat ging noch nicht (zeigt die Domain schon auf diesen Server?). Später nochmal dieses Skript starten."
  fi
else
  echo "   Zertifikat ist schon da."
fi

echo "== 6/6 Fertig"
if ! KF_CONFIG="$DEST/config.php" php "$DEST/tools/setup.php" hat-admin >/dev/null; then
  echo
  echo "Noch kein Admin-Konto. Jetzt anlegen mit:"
  echo "  KF_CONFIG=$DEST/config.php php $DEST/tools/setup.php admin Dennis DEINE@EMAIL"
fi
echo
echo "Seite: https://$DOMAIN"
echo "Setup + Launcher-Updates baut update.sh (server/client/client_build.sh) nach: $DEST/storage/downloads/"
