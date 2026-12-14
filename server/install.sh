#!/bin/bash
# Kurvenfieber-Server einrichten (einmalig, als root ausführen):
#   bash /opt/kurvenfieber/spiel/server/install.sh
# Voraussetzung: Spiel ist nach /opt/kurvenfieber/spiel geklont (siehe server/ANLEITUNG_SERVER.md).
set -e
GODOT_VERSION="4.7.1-stable"
BASE=/opt/kurvenfieber
SPIEL=$BASE/spiel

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

echo "== Firewall auf dem Server (falls ufw aktiv ist) =="
if command -v ufw >/dev/null && ufw status | grep -q "Status: active"; then
  ufw allow 24680/udp
else
  echo "ufw ist nicht aktiv, nichts zu tun."
fi

sleep 3
systemctl --no-pager --lines=8 status kurvenfieber || true
echo
echo "Fertig. Der Server läuft auf UDP-Port 24680."
echo "Nicht vergessen: in der Hetzner-Cloud-Firewall UDP 24680 eingehend erlauben (falls dort eine Firewall aktiv ist)."
