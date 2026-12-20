#!/bin/bash
# Baut aus dem aktuellen Git-Stand die Windows-Version (Spieldateien + Launcher/Setup)
# und veröffentlicht sie für den Launcher und die Homepage (als root):
#   bash /opt/kurvenfieber/spiel/server/client/client_build.sh
# update.sh ruft das Skript am Ende automatisch auf.
# Ergebnis in /var/www/kurvenfieber/storage/downloads/:
#   Kurvenfieber_Setup.exe  (Download auf der Homepage, gleichzeitig der Launcher)
#   manifest.json           (aktuelle Version, Dateiliste, Neuigkeiten)
#   files/xx/<sha256>       (einzelne Spieldateien; Launcher lädt nur geänderte)
# Neuigkeiten für den Launcher: server/client/neuigkeiten.txt
set -euo pipefail
BASE=/opt/kurvenfieber
SPIEL=$BASE/spiel
GODOT=$BASE/godot
OUT=${KF_UPDATES_DIR:-/var/www/kurvenfieber/storage/downloads}
WORK=/var/lib/kurvenfieber/build
USR=kurvenfieber
if [ "$(id -u)" != "0" ]; then echo "Bitte als root ausführen."; exit 1; fi
if [ ! -d "$(dirname "$OUT")" ]; then echo "Homepage fehlt ($OUT). Erst install_homepage.sh ausführen."; exit 1; fi

GV=$("$GODOT" --headless --version | grep -oE '^[0-9]+\.[0-9]+(\.[0-9]+)?\.[a-z]+[0-9]*' | head -1)   # z. B. 4.7.1.stable
TPL_DIR=$BASE/templates/$GV
TPL=$TPL_DIR/windows_release_x86_64.exe
install -d -o $USR -g $USR "$WORK"

echo "== 1/5 Windows-Vorlage für Godot $GV"
if [ ! -f "$TPL" ]; then
  command -v unzip >/dev/null || apt-get install -y -q unzip >/dev/null
  frei=$(df --output=avail -k "$WORK" | tail -1)
  if [ "$frei" -lt 2000000 ]; then echo "!! Zu wenig Speicher (brauche 2 GB frei für den Download der Vorlagen)."; exit 1; fi
  TAG=${GV%.*}-${GV##*.}   # 4.7.1-stable
  echo "   lade Export-Vorlagen (einmalig, ca. 1,3 GB) ..."
  curl -fsSL -o "$WORK/t.tpz" "https://github.com/godotengine/godot-builds/releases/download/$TAG/Godot_v${TAG}_export_templates.tpz"
  mkdir -p "$TPL_DIR"
  unzip -q -o -j "$WORK/t.tpz" templates/windows_release_x86_64.exe -d "$TPL_DIR"
  rm -f "$WORK/t.tpz"
  chmod 644 "$TPL"
fi
ls -lh "$TPL" | awk '{print "   " $5 " " $9}'

echo "== 2/5 Export-Einstellungen"
LV=$(grep -oP '^config/version="\K[^"]+' "$SPIEL/launcher/project.godot")
sed "s#__TEMPLATE__#$TPL#" "$SPIEL/server/client/export_presets_spiel.cfg" > "$SPIEL/export_presets.cfg"
sed -e "s#__TEMPLATE__#$TPL#" -e "s#__VERSION__#$LV#" "$SPIEL/server/client/export_presets_launcher.cfg" > "$SPIEL/launcher/export_presets.cfg"
chown $USR:$USR "$SPIEL/export_presets.cfg" "$SPIEL/launcher/export_presets.cfg"
rm -rf "$WORK/out" && install -d -o $USR -g $USR "$WORK/out" "$WORK/out/exe"

echo "== 3/5 Spieldateien exportieren (dauert ein paar Minuten)"
sudo -u $USR nice -n 10 "$GODOT" --headless --path "$SPIEL" --export-pack "Windows Spiel" "$WORK/out/spiel.zip" >"$WORK/export_spiel.log" 2>&1 || true
if [ ! -s "$WORK/out/spiel.zip" ] || grep -q "ERROR: Project export" "$WORK/export_spiel.log"; then
  echo "!! Export fehlgeschlagen, letzte Zeilen:"; tail -20 "$WORK/export_spiel.log"; exit 1
fi

echo "== 4/5 Launcher $LV exportieren"
sudo -u $USR "$GODOT" --headless --path "$SPIEL/launcher" --import >"$WORK/export_launcher.log" 2>&1 || true
sudo -u $USR "$GODOT" --headless --path "$SPIEL/launcher" --export-release "Windows Setup" "$WORK/out/Kurvenfieber_Setup.exe" >>"$WORK/export_launcher.log" 2>&1 || true
sudo -u $USR "$GODOT" --headless --path "$SPIEL/launcher" --export-release "Windows Spiel-exe" "$WORK/out/exe/KurvenfieberSpiel.exe" >>"$WORK/export_launcher.log" 2>&1 || true
if [ ! -s "$WORK/out/Kurvenfieber_Setup.exe" ] || [ ! -s "$WORK/out/exe/KurvenfieberSpiel.exe" ]; then
  echo "!! Launcher-Export fehlgeschlagen, letzte Zeilen:"; tail -20 "$WORK/export_launcher.log"; exit 1
fi

echo "== 5/5 Veröffentlichen"
N=$(sudo -u $USR git -C "$SPIEL" rev-list --count HEAD)
H=$(sudo -u $USR git -C "$SPIEL" rev-parse --short HEAD)
python3 "$SPIEL/server/client/publish.py" \
  --zip "$WORK/out/spiel.zip" --exe "$WORK/out/exe/KurvenfieberSpiel.exe" \
  --setup "$WORK/out/Kurvenfieber_Setup.exe" --out "$OUT" \
  --version "Build $N ($H)" --launcher-version "$LV" \
  --notes "$SPIEL/server/client/neuigkeiten.txt"
# www-data muss lesen dürfen (Ordner gehört root:www-data, 750)
chown root:www-data "$OUT"
chmod 750 "$OUT"
chmod -R u=rwX,go=rX "$OUT/files" "$OUT/manifest.json" "$OUT/Kurvenfieber_Setup.exe"
rm -rf "$WORK/out"
echo "Fertig. Spieler bekommen das Update beim nächsten Start des Launchers."
