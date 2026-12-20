# Kurvenfieber-Server auf Hetzner (Debian 12)

Der Server läuft rund um die Uhr ohne eigenen Spieler. Wer zuerst in der Lobby ist, ist **Lobby-Leiter**:
er wählt Strecke, Runden, Bots usw. und startet das Rennen. Geht er, übernimmt der Nächste.
Nach dem Rennen geht es zurück in die Lobby. Ist niemand mehr da, setzt sich der Server zurück.

Im Spiel: **Online → Mit Freunden → SERVER**. Die Adresse `46.224.24.254` ist schon eingetragen
(ändern mit Dreieck/Y auf dieser Seite). Kein Radmin VPN nötig.

Verbrauch beim Test: ca. 110 MB RAM nach dem Start, ca. 550 MB und ein Drittel eines CPU-Kerns während eines Rennens
(der Speicher bleibt danach belegt, die CPU geht in der leeren Lobby auf ca. 1 %).
Der Dienst ist auf höchstens 1,5 GB RAM und 1,5 Kerne begrenzt. Auf der Platte: ca. 1 GB.

Alle Befehle unten in Putty als **root** eingeben (einfügen in Putty = Rechtsklick).
Zeilen, die mit `#` anfangen, sind Erklärungen und müssen nicht eingegeben werden.

---

## 1. Einmalig: Benutzer und Schlüssel für GitHub anlegen

Das Spiel-Repository ist privat. Der Server bekommt einen eigenen Schlüssel, der nur lesen darf („Deploy key“).

```bash
apt-get update && apt-get install -y git unzip curl
useradd --system --create-home --home-dir /opt/kurvenfieber --shell /usr/sbin/nologin kurvenfieber
sudo -u kurvenfieber mkdir -p /opt/kurvenfieber/.ssh
sudo -u kurvenfieber ssh-keygen -t ed25519 -N "" -C "kurvenfieber-server" -f /opt/kurvenfieber/.ssh/id_ed25519
cat /opt/kurvenfieber/.ssh/id_ed25519.pub
```

> Falls `sudo` fehlt: `apt-get install -y sudo` und die Zeilen nochmal.

Die letzte Zeile zeigt eine Zeile, die mit `ssh-ed25519` anfängt. Diese ganze Zeile markieren (in Putty kopiert Markieren automatisch).

Dann im Browser:
1. https://github.com/dennisbruening12-oss/kurvenfieber/settings/keys öffnen
2. **Add deploy key** → Titel `Hetzner-Server` → Zeile in **Key** einfügen → **Allow write access NICHT anhaken** → **Add key**.

## 2. Einmalig: Spiel holen und Server einrichten

```bash
sudo -u kurvenfieber env GIT_SSH_COMMAND="ssh -o StrictHostKeyChecking=accept-new" git clone git@github.com:dennisbruening12-oss/kurvenfieber.git /opt/kurvenfieber/spiel
bash /opt/kurvenfieber/spiel/server/install.sh
```

Das Skript lädt Godot 4.7.1 für Linux, bereitet die Spieldateien vor (1–3 Minuten), richtet den Dienst
`kurvenfieber` ein (startet automatisch, auch nach einem Neustart des Servers) und gibt am Ende den Status aus.
Dort sollte `active (running)` stehen.

## 3. Einmalig: Hetzner-Firewall

Nur nötig, wenn in der Hetzner Cloud Console eine Firewall am Server hängt:
Cloud Console → Projekt → **Firewalls** → die Firewall des Servers → **Eingehende Regel hinzufügen**:
- Protokoll **UDP**, Port **24680-24690**, Quelle **Any IPv4** und **Any IPv6** → Speichern.
  (24680 und 24684-24686 = Freundesräume, 24681-24683 = Casual-Räume, 24690 = Testturniere)

(Wenn dort keine Firewall eingerichtet ist, ist nichts zu tun. Die Firewall *auf* dem Server, `ufw`, stellt `install.sh` selbst ein, falls sie an ist.)

## Testen

Spiel auf dem PC starten → Online → Mit Freunden → **SERVER**.
Du landest in der Lobby mit dem Abzeichen **LEITER** und kannst sofort starten (freie Plätze = Bots).

---

## Alltag

| Was | Befehl |
|---|---|
| Läuft er? | `systemctl status kurvenfieber` |
| Live-Protokoll (Beitritte, Rennen) – Beenden mit Strg+C | `journalctl -u kurvenfieber -f` |
| Letzte 50 Zeilen Protokoll | `journalctl -u kurvenfieber -n 50` |
| Neu starten | `systemctl restart kurvenfieber` |
| Anhalten | `systemctl stop kurvenfieber` |
| Wieder starten | `systemctl start kurvenfieber` |
| Nicht mehr automatisch starten | `systemctl disable --now kurvenfieber` |
| RAM-/CPU-Verbrauch | `systemctl status kurvenfieber` (Zeile *Memory*) |

**Räume (seit Closed Alpha 0.8):** Neben `kurvenfieber` (Freundesraum 1, UDP 24680) laufen
`kurvenfieber-freunde@24684`, `@24685`, `@24686` (weitere Freundesräume mit Raumcode, seit 20.12.),
`kurvenfieber-casual@24681`, `@24682`, `@24683` (Casual, Matchmaking über kurvenfieber.eu) und
`kurvenfieber-turnier` (UDP 24690, Testturniere am 27.12.). Jeder Raum schreibt seinen Zustand nach
`/var/lib/kurvenfieber/rooms/<port>.json`; die Homepage liest das fürs Matchmaking.

| Was | Befehl |
|---|---|
| Alle Räume auf einen Blick | `systemctl status 'kurvenfieber*' --no-pager \| grep -E "●\|Active"` |
| Protokoll Casual-Raum 1 | `journalctl -u kurvenfieber-casual@24681 -f` |
| Protokoll Turnier | `journalctl -u kurvenfieber-turnier -f` |
| Raum-Zustände | `cat /var/lib/kurvenfieber/rooms/*.json` |

Im Protokoll stehen Zeilen wie `SERVER Spieler … beigetreten`, `SERVER Lobby-Leiter: …`,
`SERVER Rennen startet …`, `SERVER Rennen beendet, zurück zur Lobby`, `SERVER Lobby leer: zurücksetzen`.

## Update (nach jeder neuen Spielversion)

Server und Spieler müssen denselben Stand haben, sonst meldet das Spiel „Andere Spielversion als der Host“.
Wenn du auf dem PC per GitHub Desktop den neuen Stand holst, danach auch den Server aktualisieren:

```bash
bash /opt/kurvenfieber/spiel/server/update.sh
```

Holt den neuesten Stand von `main`, bereitet die Dateien vor und startet den Dienst neu
(wer gerade auf dem Server spielt, fliegt dabei raus).

## Probleme

- **„Keine Antwort von 46.224.24.254“ im Spiel:** `systemctl status kurvenfieber` prüfen; Hetzner-Firewall (UDP 24680) prüfen.
- **Dienst startet immer wieder neu:** `journalctl -u kurvenfieber -n 80` – die Zeilen an Claude schicken.
- **`git clone` sagt „Permission denied (publickey)“:** Deploy key aus Schritt 1 fehlt oder wurde nicht ganz kopiert.
- **Anderer Port:** in `/etc/systemd/system/kurvenfieber.service` hinter `server.tscn` ` -- --port=12345` anhängen,
  `systemctl daemon-reload && systemctl restart kurvenfieber`, Firewall anpassen. (Das Spiel nutzt bisher fest 24680.)

## Technik (für später)

- Start: `godot --headless --path /opt/kurvenfieber/spiel res://scenes/server.tscn` (Skript `scripts/server.gd`, Lobby-Logik `scripts/net.gd`).
- Kein Export nötig: Der Server führt das Projekt direkt aus dem Git-Stand aus.
- Dateien: `/opt/kurvenfieber/godot` (Programm), `/opt/kurvenfieber/spiel` (Spiel), Dienst `/etc/systemd/system/kurvenfieber.service`.
- Lokal testen: `NETLAPS=1 godot --headless --path . res://scenes/server.tscn` und zwei Clients
  `NETLOG=1 NETQUIT=1 NETFASTLOAD=1 NETAGAIN=2 godot --headless --path . res://tests/net_test.tscn -- --netjoin=127.0.0.1 --autopilot`.
