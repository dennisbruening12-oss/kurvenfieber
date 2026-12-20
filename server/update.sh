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

# Dienstdateien könnten sich geändert haben
CASUAL_PORTS="24681 24682 24683"
FRIENDS_PORTS="24684 24685 24686"   # weitere Freundesräume (Mit Freunden, Raumcode); 24680 ist Raum 1
cp "$SPIEL/server/kurvenfieber.service" /etc/systemd/system/kurvenfieber.service
cp "$SPIEL/server/kurvenfieber-casual@.service" /etc/systemd/system/
cp "$SPIEL/server/kurvenfieber-freunde@.service" /etc/systemd/system/
cp "$SPIEL/server/kurvenfieber-turnier.service" /etc/systemd/system/
install -d -o kurvenfieber -g kurvenfieber -m 0755 /var/lib/kurvenfieber /var/lib/kurvenfieber/rooms
systemctl daemon-reload
DIENSTE="kurvenfieber kurvenfieber-turnier"
for p in $CASUAL_PORTS; do DIENSTE="$DIENSTE kurvenfieber-casual@$p"; done
for p in $FRIENDS_PORTS; do DIENSTE="$DIENSTE kurvenfieber-freunde@$p"; done

echo "Dateien vorbereiten ..."
systemctl stop $DIENSTE 2>/dev/null || true
sudo -u kurvenfieber "$BASE/godot" --headless --path "$SPIEL" --import >/tmp/kurvenfieber-import.log 2>&1 || true
for d in $DIENSTE; do systemctl enable "$d" >/dev/null 2>&1; systemctl start "$d"; done
sleep 3
systemctl --no-pager --lines=0 status $DIENSTE | grep -E "●|Active:" || true
ls -l /var/lib/kurvenfieber/rooms/
# Windows-Version (Spieldateien + Launcher/Setup) bauen und für den Launcher veröffentlichen.
# Überspringen mit: KF_NO_CLIENT=1 bash update.sh
if [ "${KF_NO_CLIENT:-0}" != "1" ] && [ -d /var/www/kurvenfieber/storage ]; then
  echo
  echo "Windows-Version für den Launcher bauen ..."
  bash "$SPIEL/server/client/client_build.sh" || echo "!! Windows-Version konnte nicht gebaut werden (Spieleserver läuft trotzdem). Ausgabe bitte an Claude schicken."
fi
echo "Update fertig."
