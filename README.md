# Kurvenfieber

Kart-Rennspiel für PC (Godot 4.7, GDScript). Kurze, schnelle Strecken, Sprit und Schaden, Boxenstopps, Gadgets, Controller-Steuerung.

## Auf den PC holen (einmalig)

1. [GitHub Desktop](https://desktop.github.com/) installieren und mit dem GitHub-Konto anmelden.
2. In GitHub Desktop: *File → Clone repository* → `kurvenfieber` wählen, Zielordner z. B. `C:\Spiele\kurvenfieber`.
3. [Godot 4.7](https://godotengine.org/download/windows/) starten → *Importieren* → `project.godot` im Ordner auswählen → *Bearbeiten*.
4. F5 startet das Spiel.

## Neue Version holen

In GitHub Desktop auf *Fetch origin* bzw. *Pull origin* klicken, dann in Godot erneut F5.

## Prototyp 0.6: Tour durch Velaria (10 Strecken, Story, Vorschauflug, Siegerehrung)

- **10 Strecken** in 4 Kapiteln: Bergdorf, Waldpass & Stausee, Felsenschlucht (Bergland-Cup) · Küstenstraße, Hafen, Autobahnkreuz (Küsten-Cup) · Altstadt, Innenstadt bei Nacht, Gipfelsturm (Städte-Cup) · Hauptstadt-Finale. Runden 39 s bis 1:28, Rennen ca. 3 bis 4 Minuten, 2 bis 5 Runden je Strecke.
- Nicht überall Asphalt: Pflaster, Schotter, Sand und Feldweg mit eigenem Grip und Tempo. Begrenzung durch Häuser, Container, Felsen, Leitplanken oder offene Kanten.
- **Abkürzungen:** Waldweg am Waldpass (schmal, Schotter, knapp schneller), Arkaden im Hauptstadt-Finale.
- **Bewegte Hindernisse:** Zug (Bergdorf, Hafen), Kran (Hafen), Wellen am Strand (Küste), Felsbrocken (Schlucht), Baustellen-Schranke (Autobahn), Straßenbahn (Altstadt), Bus (Innenstadt). Am Bahnübergang blinkt ein Warnlicht.
- **Boxengasse** pro Strecke eigenes Aussehen, **Startaufstellung versetzt wie in der F1** mit Markierungen am Boden.
- **Story-Modus:** Lokales Spiel → Story. Jedes Kapitel ist ein Cup, ein Platz auf dem Podest schaltet das nächste frei. Cup-Modus: jeden Cup frei wählen.
- **Rennen einstellen:** alle 10 Strecken (links/rechts blättern), Renndauer Kurz/Normal/Lang, Gegner-Stärke, Tageszeit und Wetter (abwechselnd, Tag, Abend, Nacht, Regen; Regen = weniger Grip).
- **Vorschauflug** vor jedem Rennen: Kamera zeigt die Höhepunkte der Strecke, dann geht es zum Start. Kreuz/Leertaste überspringt.
- **Siegerehrung als Show:** nach Einzelrennen und am Cup-Ende. Platz 3, 2 und dann der Sieger fahren aufs Podest, Konfetti, Kommentator auf Deutsch (vorerst als Untertitel). Es stehen immer die besten 3 oben.

## Prototyp 0.5: Drei abwechslungsreiche Strecken

- **Kurvenfieber-Ring** (594 m, Alpen): Brücke, Kuppe, Tunnel. 12 Runden.
- **Felsenschlucht** (2,0 km, Canyon): Anstieg auf 12 m, Tunnel mit Steigung und Kurven, dann **Kanone**: man wird über eine Schlucht geschossen und landet mit kleinem Boost. 4 Runden.
- **Gipfelsturm** (3,5 km, Hochgebirge): Passstraße auf 22 m, Abfahrt in einen Bergsee und **Unterwasserfahrt** (9 m tief, langsamer und rutschiger), langer Kurventunnel bergauf auf 24 m, Kanone ins Tal. 2 Runden.
- Rundenzahl richtet sich nach der Streckenlänge: die eingestellten Runden gelten für den Ring, die anderen Strecken bekommen ungefähr gleich viele Kilometer (mindestens 2 Runden). Ein Rennen dauert so etwa 4 bis 6 Minuten.
- Cup-Reihenfolge: Ring (kurz), Gipfelsturm (lang), Felsenschlucht (mittel).
- Streckendaten (Höhen, Tunnel, Wasser, Kanonen, Landschaftstyp) stehen in `scripts/track.gd` unter `LAYOUTS`.

## 0.7: Neues Menü (Menü-Vorschau)

- Titelbild mit Logo, danach eine echte 3D-Garage (Halle, Spinde, Werkzeugschränke, Podest mit LED-Ringen). Schriften: Racing Sans One und Saira Semi Condensed.
- Hauptmenü: Lokales Spiel, Online, Garage, Profil, Shop, Einstellungen, Beenden. Rechts oben das nächste Rennturnier mit Countdown.
- Lokales Spiel: Story (1 Spieler), Einzelrennen, Cup, Zeitrennen (1 bis 4 Spieler). Spielerauswahl: Controller mit Touchpad (Xbox: Start) anmelden, Tastatur mit STRG; lang halten (1,5 s) meldet ab. Jeder wählt Auto und Namen (Dreieck = zufälliger Name) und drückt Bereit. Die Renneinstellung bedient nur Spieler 1. Splitscreen im Rennen folgt, bis dahin fährt Spieler 1.
- Online (nur Oberfläche, noch ohne Server): Casual (Einzel, Gesamt, Chaos mit 16, Cup), Ranked (Duell 1 gegen 1, Standard), Rennturniere alle 2 Stunden mit Rang-Stufen. Lobby mit Suche, Timer, Kartenabstimmung (2 Strecken + Zufall) und Bots, die freie Plätze füllen. Am Ende kann man eine Offline-Probefahrt starten.
- Garage: erst Fahrzeug, dann Upgrades und großer Skins-Knopf, Skins im Raster (Lack, Reifen, Boost-Spur).
- Profil: Banner (Farbe + Muster), Bild, Titel, Name (Bildschirmtastatur). Shop: Empfohlen, Loot-Boxen (Kiste öffnet sich auf dem Podest), Skins, Fahrzeuge.
- Einstellungen: Video, Audio, Steuerung, alles mit dem Controller (links/rechts ändert den Wert).
- Bedienung: Kreuz/Enter auswählen, Kreis/Esc zurück, L1/R1 bzw. Q/E Reiter, Dreieck/F Zusatzaktion, rechter Stick dreht das Auto.

Menü einzeln testen (ohne Rennen): Projekt in Godot öffnen und `scenes/main_menu.tscn` starten (F6). Eine Seite direkt öffnen: `godot --path . res://scenes/main_menu.tscn -- --menupage=shop` (auch `profile`, `settings`, `garage`, `online`, `tournament`, `players:single:4`, `room:casual`, `box`). Alle Menü-Skripte prüfen: `godot --headless --path . res://tests/script_check.tscn`.

## Prototyp 0.4: Neues Hauptmenü

- Intro mit Logo, danach eine Garage mit drehendem Fahrzeug auf beleuchtetem Drehteller.
- Menü: Lokales Spiel (Story bald, Cup, Einzelrennen, Zeitrennen), Online (Casual Einzelrennen/Cup, Ranked, Ranked-Turnier, noch gesperrt), Garage, Shop (bald), Einstellungen.
- Garage: 7 Fahrzeuge mit Werte-Balken und Beschreibung, 10 Lackfarben. Auswahl gilt im Rennen.
- Zeitrennen: allein, keine Gadgets (seit 0.5: Ring 3 Runden, längere Strecken 1 Runde, dann ohne Pflichtstopp), Bestzeit pro Strecke wird gespeichert.

## Prototyp 0.3

- **Cup:** drei Strecken nacheinander, kurz, lang, kurz: Kurvenfieber-Ring (594 m), Panorama-Runde (916 m, Abendstimmung), Kiesgrube (515 m). Punkte pro Platz 10, 8, 6, 5, 4, 3, 2, 1. Nach jedem Rennen Zwischenwertung, nach dem dritten Siegerehrung. Bei Punktgleichheit zählt das letzte Rennen.
- (0.3) Auf der langen Strecke fuhr man ca. 60 % der Runden; seit 0.5 richtet sich das nach der Länge.
- Einzelrennen auf jeder Strecke weiter über das Menü wählbar.
- **Fahrzeugwerte als Daten** (`scripts/vehicles.gd`): 7 Fahrzeuge inkl. Motorrad mit Beschleunigung, Höchsttempo, Handling, Gewicht, Verbrauch und Upgrade-Stufen. Die Bots fahren schon zufällige Fahrzeuge, die Auswahl für dich kommt mit der Garage.

## Aus Prototyp 0.2

- **Hauptmenü** mit Modus (allein, gegen 1 Bot, gegen 7 Bots = max. 8 Karts), Runden (3/6/12), Vollbild (F11 oder Alt+Enter), Beenden. Mit Controller bedienbar: Kreuz bestätigt, Kreis geht zurück.
- **Eine Strecke** (ca. 600 m, Runde ca. 28 s) mit Anstieg auf eine 6 m hohe Brücke ohne Bande, Abfahrt und einer Kuppe. Von den offenen Abschnitten kann man runterfallen (auch durch Gadgets), dann geht es nach ca. 1,3 s an gleicher Stelle weiter.
- **Boost-Panels:** 5 orange Felder auf der Strecke, je 1 s Boost.
- **Countdown 3, 2, 1, 0** mit Startboost: bei „2“ kurz Gas tippen und loslassen, ab „1“ Gas halten.
- **Drift:** Gas + L1 halten und lenken. Funken werden hellblau, blau, dann orange. Loslassen gibt einen Mini-Turbo (ab 0,8 s klein, ab 1,8 s groß).
- **Windschatten:** 1 s dicht hinter einem Gegner gibt einen Mini-Boost.
- **Sprit:** Ein Tank reicht bei 12 Runden für etwa 5 Runden. Leerer Tank: Kart rollt aus, 5 Sekunden Strafe, dann Neustart in der Box mit vollem Tank (zählt nicht als Boxenstopp, kein Boost).
- **Schaden:** Rammen, Wandtreffer und Gadgets. Bis zu 40 % weniger Höchsttempo, ab 45 % raucht das Kart.
- **Boxenstopp:** Lange Einfahrt (ca. 40 m) mit Schild „BOX“ und Pfeilen. Im gelben Feld anhalten, Tanken und Reparieren laufen gleichzeitig (max. ca. 2,3 s). Beim Rausfahren gibt es 1,5 s Boost. In der letzten Runde ist die Einfahrt zu.
- **Pflichtstopp:** Mindestens ein Boxenstopp pro Rennen, sonst +15 s auf die Endzeit.
- **Gadgets** aus den Überraschungsboxen (Stand 20.12., Dennis' Auswahl, 29 Stück). Wer hinten liegt, bekommt eher Angriff und Aufholhilfen, vorne eher Schutz und Fallen:
  - bisher: Funkenrakete (auch ×3), Jagdrakete, Ölfleck, Nagelband, Nebelwand, Turbo, Dreifach-Turbo, Reparatur, Kanister, Magnet
  - Aufholen: Kometenfahrt (nur ab Platz 6, holt 4 Plätze auf), Heli-Lift (hinter Platz 4), Taxi (6 s Autopilot), Fieberanfall (jede Kurve Mini-Turbo)
  - Box/Sprit: Box-Pass (nächster Stopp ohne Anhalten), Spritschlauch (25 % Sprit vom Vordermann), Panzerplatten (eine Runde halber Schaden)
  - Angriff: EMP-Puls, Satellitenschlag (ausweichbar), Blitzer (1,5 s Stillstand für den Führenden), Zeitbombe (durch Rammen weitergeben, 15 s)
  - Schutz/Fallen: Heckschild, Spiegel, Köder-Hologramm, Fake-Box, Riesenreifen, Schutzblase (Superkraft: unverwundbar, ignoriert langsame Flächen, rammt weg), Doppelbox
  - Wirkung der neuen in `scripts/gadgets.gd`, Werte als Konstanten oben in der Datei. Gadgets mit Runden-/Rennwirkung zeigen ein Badge unter der Gadget-Anzeige.
  - Test: `ITEM=komet,spiegel GADLOG=1 godot --headless --path . res://scenes/race.tscn -- --autopilot --autotest=120 --bots=7 --track=0` (nur diese Gadgets, Log jeder Benutzung; `GADLOG=2` zeigt alle Meldungen). Symbole: `python3 tools/item_icons.py <name> …`.
- **KI-Gegner** fahren Ideallinie mit Abweichung, nutzen Gadgets, fahren selbst an die Box.

## 0.8: Online mit Freunden + Qualifying

- **Online mit Freunden** (Hauptmenü → Online → Mit Freunden): jeder an seinem PC, Direktverbindung
  (am einfachsten über Radmin VPN). Anleitung für Spieler: [ONLINE_ANLEITUNG.md](ONLINE_ANLEITUNG.md).
- **Dedizierter Server** (14.12.): `godot --headless --path . res://scenes/server.tscn` – Lobby ohne eigenen Spieler,
  erster Spieler ist Lobby-Leiter, nach dem Rennen zurück in die Lobby, leere Lobby setzt zurück.
  Im Menü: Eintrag SERVER (Adresse gespeichert, Dreieck ändert sie). Einrichtung auf Debian/Hetzner:
  [server/ANLEITUNG_SERVER.md](server/ANLEITUNG_SERVER.md) (systemd-Dienst, install.sh, update.sh). Netzwerk-Version jetzt 2.
  Der Gastgeber rechnet das Rennen, die anderen schicken Eingaben und bekommen 30 Zustände pro Sekunde.
  Code: `scripts/net.gd` (Autoload `Net`, Lobby/RPCs, später durch Steam ersetzbar), `scripts/race_net.gd`
  (Snapshots, Interpolation), `scripts/menu/page_netlobby.gd` (Lobby).
- **Qualifying** (Einzelrennen/Cup, Einstellung „Qualifying“; online in der Lobby): allein, 1 Runde,
  keine Gadgets, kein Sprit; Bots fahren unsichtbar mit. Rundenzeit = Startplatz.
- Tests:
  - `godot --headless --path . res://scenes/race.tscn -- --autopilot --autotest=330 --bots=3 --quali` (mit LAPLOG=1)
  - Zwei Instanzen: `NETLOG=1 NETQUIT=1 godot --headless --path . res://tests/net_test.tscn -- --nethost --autopilot`
    und `NETLOG=1 NETQUIT=1 godot --headless --path . res://tests/net_test.tscn -- --netjoin=127.0.0.1 --autopilot`
    (NETFAKEINPUT=1 beim Client prüft echte Eingaben, NETLAPS/NETQUALI steuern Runden/Quali).

## Grafik und Sound (Test-Assets)

- Neues Licht mit Spiegelungen, Kontaktschatten, Leuchten und Dunst. Himmel und Sonne passen sich jeder Strecke an.
- Asphalt, Gras, Kies und Wände haben eine feine Struktur (im Spiel erzeugt, keine Dateien).
- Alle fahren das eigene Rennauto „Arena Racer“ (mit idea.ai erzeugt). Der Lack wird per Shader in der Fahrerfarbe eingefärbt.
- Sounds: Motor (Tonhöhe nach Tempo), Reifenquietschen beim Driften, Aufprall.
- Quellen und Lizenzen stehen in `ASSETS_LIZENZEN.md`.

## Steuerung

| Aktion | PS5-Controller | Xbox-Controller | Tastatur |
|---|---|---|---|
| Gas | R2 (oder Kreuz) | RT (oder A) | W / Pfeil hoch |
| Bremse / Rückwärts | L2 (oder Kreis) | LT (oder B) | S / Pfeil runter |
| Lenken | linker Stick, Steuerkreuz | linker Stick, Steuerkreuz | A, D / Pfeile |
| Drift | L1 halten | LB halten | Shift / Q |
| Gadget | L3 (oder Quadrat, R1) | L3 (oder X, RB) | Leertaste / E |
| Pause | Options | Start | Esc / P |
| Menü bestätigen / zurück | Kreuz / Kreis | A / B | Enter / Esc |

## Aufbau des Codes

- `scripts/track.gd`: Streckendaten (Mittellinie, Breite, Boxengasse).
- `scripts/race.gd`: Simulation mit festem 120-Hz-Takt, getrennt von der Darstellung. Jedes Kart bekommt pro Takt eine Eingabe `{st, th, br, use}` von Spieler, KI oder später vom Netzwerk. Das ist die Grundlage für Online-Multiplayer.
- `scripts/hud.gd`: Anzeige, Pause, Ergebnis.
- `scripts/game.gd`: Einstellungen, Tastenbelegung, gemeinsames Aussehen.

Grafik ist bewusst Platzhalter (einfache Formen). Gute Assets kommen später.

## Story-Modus „Das Fieber von Velaria“

Lokales Spiel → Story: 10 Kapitel, jedes ist ein Rennen gegen 7 Bots auf einer Strecke. Vor und nach jedem Rennen läuft eine Story-Szene (Bilder, Funk, Handy-Posts, Briefe, Sprecher). Mindestens Platz 6 schaltet das nächste Kapitel frei, jedes Kapitel hat ein Bonusziel für Credits. Der Sieg beim Großen Preis (Kapitel 10) schaltet den „Komet“ frei (Sprinter im Silberlack), dazu eine Loot-Box und den Titel „Der neue Komet“.

- Texte: `data/story.json` (ändern ohne Code), Logik: `scripts/story.gd`, Szene: `scenes/story.tscn` / `scripts/story_scene.gd`.
- Sprecher-Aufnahmen (optional): `assets/voice/story/story_<kapitel>_<teil>_<nr>.mp3`, Extra-Bilder (optional): `assets/story/<name>.jpg`. Fehlt etwas, zeigt die Szene nur Text bzw. das Streckenbild.
- Test: `godot --headless --path . res://tests/storycheck.tscn` (Daten + Belohnungen), Rennen eines Kapitels: `... res://scenes/race.tscn -- --autopilot --autotest=700 --chapter=0..9`, Szene fotografieren: `... res://scenes/story.tscn -- --chapter=1 --storyline=3 --shotpath=/tmp/x.png`.

## Automatischer Test (für Entwickler)

```
godot --headless --path . res://scenes/race.tscn -- --autopilot --autotest=400 --bots=7 --laps=12
```
Lässt ein komplettes Rennen ohne Bild durchlaufen und gibt das Ergebnis aus.
