#!/bin/bash
# Kurvenfieber-Server einrichten (einmalig, als root ausführen):
#   bash /opt/kurvenfieber/spiel/server/install.sh
# Voraussetzung: Spiel ist nach /opt/kurvenfieber/spiel geklont (siehe server/ANLEITUNG_SERVER.md).
set -e
GODOT_VERSION="4.7.1-stable"
BASE=/opt/kurvenfieber
SPIEL=$BASE/spiel
CASUAL_PORTS="24681 24682 24683"
FRIENDS_PORTS="24684 24685 24686"   # weitere Freundesräume (Mit Freunden, Raumcode); 24680 ist Raum 1

if [ "$(id -u)" != "0" ]; then echo "Bitte als root ausführen."; exit 1; fi
if [ ! -f "$SPIEL/project.godot" ]; then echo "Spiel fehlt in $SPIEL (erst klonen)."; exit 1; fi

echo "== Pakete (unzip, git) =="
apt-get update -qq
apt-get install -y -qq unzip git ca-certificates curl >/dev/null

echo "== Godot $GODOT_VERSION (Linux, ohne Fenster nutzbar) =="
if [ ! -x "$BASE/godot" ] || ! "$BASE/godot" --headless --version 2>/dev/null | grep -q "${GODOT_VERSION%-stable}"; then
  tmp=$(mktemp -d)
  curl -fsSL -o "$tmp/godot.zip" "https://github.com/godotengine/godot-builds/releases/download/$GODOT_VERSION/Godot_v${GODOT_VERSION}_linux.x86_64.zip"
  unzip -q "$tmp/godot.zip" -d "$tmp"
  mv "$tmp/Godot_v${GODOT_VERSION}_linux.x86_64" "$BASE/godot"
  chmod 755 "$BASE/godot"
  rm -rf "$tmp"
fi
"$BASE/godot" --headless --version

chown -R kurvenfieber:kurvenfieber "$BASE"

echo "== Spieldateien vorbereiten (dauert beim ersten Mal 1-3 Minuten) =="
sudo -u kurvenfieber "$BASE/godot" --headless --path "$SPIEL" --import >/tmp/kurvenfieber-import.log 2>&1 || true
echo "fertig (Protokoll: /tmp/kurvenfieber-import.log)"

echo "== Dienst einrichten =="
cp "$SPIEL/server/kurvenfieber.service" /etc/systemd/system/kurvenfieber.service
systemctl daemon-reload
systemctl enable kurvenfieber >/dev/null
systemctl restart kurvenfieber

echo "== Casual-Räume (UDP 24681-24683), weitere Freundesräume (UDP 24684-24686) und Turnier-Raum (UDP 24690) =="
install -d -o kurvenfieber -g kurvenfieber -m 0755 /var/lib/kurvenfieber /var/lib/kurvenfieber/rooms
cp "$SPIEL/server/kurvenfieber-casual@.service" /etc/systemd/system/
cp "$SPIEL/server/kurvenfieber-freunde@.service" /etc/systemd/system/
cp "$SPIEL/server/kurvenfieber-turnier.service" /etc/systemd/system/
systemctl daemon-reload
for p in $CASUAL_PORTS; do systemctl enable kurvenfieber-casual@$p >/dev/null; systemctl restart kurvenfieber-casual@$p; done
for p in $FRIENDS_PORTS; do systemctl enable kurvenfieber-freunde@$p >/dev/null; systemctl restart kurvenfieber-freunde@$p; done
systemctl enable kurvenfieber-turnier >/dev/null
systemctl restart kurvenfieber-turnier

echo "== Firewall auf dem Server (falls ufw aktiv ist) =="
if command -v ufw >/dev/null && ufw status | grep -q "Status: active"; then
  ufw allow 24680/udp
  ufw allow 24681:24690/udp
else
  echo "ufw ist nicht aktiv, nichts zu tun."
fi

sleep 3
systemctl --no-pager --lines=8 status kurvenfieber || true
echo
echo "Fertig. Freundesräume: UDP 24680 und 24684-24686, Casual-Räume: UDP 24681-24683, Turnier: UDP 24690."
echo "Nicht vergessen: in der Hetzner-Cloud-Firewall UDP 24680-24690 eingehend erlauben."
