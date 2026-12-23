#!/bin/bash
# Ein Messlauf: messen.sh NAME BASE JITTER VERLUST STAU [PORT] (ms, ms mittlere Schwankung, %, ms) je Richtung
# Umgebung: GODOT=<Godot-Programm>, NETMESS_S, NETMESS_FPS, OUT=<Ordner>, HAKEN=0.3 (Server hängt alle 4 s),
#   CLI/SRV = zusätzliche Argumente für Spieler/Server (z. B. CLI=--track=9)
set -e
cd "$(dirname "$0")/../.."
G=${GODOT:-godot}; N=$1; P=${6:-25000}; OUT=${OUT:-/tmp/netz}; mkdir -p "$OUT"
export NETMESS_S=${NETMESS_S:-30} NETFASTLOAD=1 NETWANT=1 NETCODE=MESSE NETLAPS=6
trap 'kill $PS $PP 2>/dev/null || true' EXIT
NETMESS=$OUT/$N.s.csv "$G" --headless --path . res://tests/net_mess.tscn -- --server --port=$P $SRV >"$OUT/$N.s.log" 2>&1 & PS=$!
python3 tools/netz/udp_lag.py $((P+1)) $P $2 $3 $4 $5 >"$OUT/$N.p.log" 2>&1 & PP=$!
sleep 4
if [ -n "$HAKEN" ]; then   # Server alle 4 s so viele Sekunden anhalten (überlasteter Server)
  (while kill -0 $PS 2>/dev/null; do sleep 4; kill -STOP $PS; sleep "$HAKEN"; kill -CONT $PS; done) 2>/dev/null &
fi
NETPORT=$((P+1)) NETMESS=$OUT/$N.c.csv timeout ${NETMESS_MAX:-170} "$G" --headless --path . res://tests/net_mess.tscn -- --netjoin=127.0.0.1 --autopilot $CLI >"$OUT/$N.c.log" 2>&1 || true
kill -CONT $PS; kill $PS; wait $PS 2>/dev/null || true
echo "$N: Verzögerung $2 ms, Schwankung $3 ms, Verlust $4 %, Stau $5 ms (je Richtung)"
python3 tools/netz/auswerten.py "$OUT/$N.s.csv" "$OUT/$N.c.csv"
