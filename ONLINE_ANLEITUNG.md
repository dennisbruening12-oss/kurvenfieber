# Kurvenfieber online mit Freunden spielen

Jeder spielt an seinem eigenen PC. Einer ist **Gastgeber** (sein PC rechnet das Rennen),
die anderen treten ihm bei. Bis zu 8 Fahrer; freie Plätze füllen Bots auf.

## Am einfachsten: der Kurvenfieber-Server (ohne VPN)

**Online → Mit Freunden → SERVER.** Der Server läuft rund um die Uhr, niemand muss Gastgeber sein.
Wer zuerst in der Lobby ist, ist **Lobby-Leiter** (wählt Strecke und startet), die anderen drücken **BEREIT**.
Alle brauchen denselben Spielstand wie der Server. Einrichtung des Servers: [server/ANLEITUNG_SERVER.md](server/ANLEITUNG_SERVER.md).

Alles ab hier gilt für ein Spiel auf einem eigenen PC als Gastgeber (über Radmin VPN).

## 1. Einmalig: Radmin VPN einrichten (alle)

Radmin VPN verbindet eure PCs wie in einem Heimnetz. So muss niemand etwas am Router einstellen.

1. Radmin VPN herunterladen und installieren: https://www.radmin-vpn.com (kostenlos).
2. Der Gastgeber: **Netzwerk → Neues Netzwerk erstellen** (Name und Passwort ausdenken).
3. Alle anderen: **Netzwerk → Existierendem Netzwerk beitreten**, Name und Passwort eingeben.
4. Alle sehen sich nun in der Radmin-Liste. Jeder hat dort eine Adresse, die mit **26.** beginnt.

Beim ersten Start fragt Windows evtl., ob Kurvenfieber ins Netzwerk darf: **Zulassen**
(privates und öffentliches Netzwerk anhaken).

## 2. Alle brauchen denselben Spielstand

Alle müssen dieselbe Version haben (in GitHub Desktop **Fetch / Pull**, dann starten).
Bei unterschiedlichen Versionen lehnt der Gastgeber den Beitritt ab („Andere Spielversion“).

## 3. Spiel eröffnen (Gastgeber)

1. Hauptmenü → **Online** → **Mit Freunden** → **Spiel eröffnen**.
2. Rechts steht deine Adresse (die mit 26. ist die Radmin-Adresse). Schick sie deinen Freunden.
3. Stelle Strecke, Renndauer, Qualifying, Bots und Wetter ein.
4. Wenn alle **BEREIT** sind: **Rennen starten**.

## 4. Beitreten (Mitspieler)

1. Hauptmenü → **Online** → **Mit Freunden** → **Beitreten**.
2. Die Adresse des Gastgebers eingeben (z. B. `26.12.34.56`), **OK**.
3. In der Lobby **BEREIT** drücken. Fahrzeug wechseln: Dreieck / F öffnet die Garage.
4. Beim nächsten Mal reicht **Letzte Adresse**.

## Ablauf eines Rennens

- **Qualifying** (wenn an): jeder fährt allein eine Runde, ohne Gadgets. Die Zeit bestimmt den Startplatz.
  Die Bots fahren unsichtbar mit und bekommen echte Zeiten. Nach 10 Sekunden Ergebnis startet das Rennen.
- **Rennen**: wie offline. Wer zuerst fertig ist, schaut zu; spätestens 45 Sekunden nach dem ersten
  Spieler im Ziel wird gewertet (wer dann noch fährt, wird nach Position gewertet).
- **Ergebnis**: jeder bekommt Credits und Loot-Boxen für seinen eigenen Platz. „Zurück zur Lobby“ für das nächste Rennen.
- Verlässt jemand das Spiel, fährt sein Auto als Bot weiter. Beendet der Gastgeber, landen alle im Menü.

## Ohne Radmin (nur falls nötig)

Der Gastgeber gibt im Router den Port **24680 (UDP)** an seinen PC frei und schickt seine öffentliche
IP-Adresse. Die anderen geben diese beim Beitreten ein.

## Wenn es nicht klappt

| Meldung | Lösung |
|---|---|
| „Keine Antwort vom Gastgeber“ | Adresse prüfen; sind alle im selben Radmin-Netzwerk (grüner Punkt)? Windows-Firewall: Kurvenfieber zulassen. |
| „Andere Spielversion als der Host“ | Alle auf denselben Stand bringen (Pull in GitHub Desktop). |
| „Port 24680 ist belegt“ | Läuft Kurvenfieber schon ein zweites Mal? Schließen und neu eröffnen. |
| Ruckeln bei Mitspielern | Gastgeber sollte der PC mit der besten Leitung sein (am besten per Kabel). |

Später kommt die Steam-Anbindung dazu: dann lädt man Freunde direkt über Steam ein, ohne VPN und Adresse.
