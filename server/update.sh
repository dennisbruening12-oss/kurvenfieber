#!/bin/bash
# Kurvenfieber-Server auf den neuesten Stand bringen (als root):
#   bash /opt/kurvenfieber/spiel/server/update.sh
# Holt main von GitHub, bereitet die Dateien vor und startet den Dienst neu.
# Achtung: Spieler auf dem Server fliegen dabei raus (Rennen bricht ab).
set -e
BASE=/opt/kurvenfieber
SPIEL=$BASE/spiel
if [ "$(id -u)" != "0" ]; then echo "Bitte als root ausführen."; exit 1; fi

alt=$(sudo -u kurvenfieber git -C "$SPIEL" rev-parse --short HEAD)
sudo -u kurvenfieber git -C "$SPIEL" fetch -q origin main
sudo -u kurvenfieber git -C "$SPIEL" reset -q --hard origin/main
neu=$(sudo -u kurvenfieber git -C "$SPIEL" rev-parse --short HEAD)
echo "Stand: $alt -> $neu"
sudo -u kurvenfieber git -C "$SPIEL" log --oneline -5

# Dienstdatei könnte sich geändert haben
cp "$SPIEL/server/kurvenfieber.service" /etc/systemd/system/kurvenfieber.service
systemctl daemon-reload

echo "Dateien vorbereiten ..."
systemctl stop kurvenfieber
sudo -u kurvenfieber "$BASE/godot" --headless --path "$SPIEL" --import >/tmp/kurvenfieber-import.log 2>&1 || true
systemctl start kurvenfieber
sleep 3
journalctl -u kurvenfieber --no-pager -n 5
echo "Update fertig."
