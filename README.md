# Kurvenfieber

Kart-Rennspiel für PC (Godot 4.7, GDScript). Kurze, schnelle Strecken, Sprit und Schaden, Boxenstopps, Gadgets, Controller-Steuerung.

## Auf den PC holen (einmalig)

1. [GitHub Desktop](https://desktop.github.com/) installieren und mit dem GitHub-Konto anmelden.
2. In GitHub Desktop: *File → Clone repository* → `kurvenfieber` wählen, Zielordner z. B. `C:\Spiele\kurvenfieber`.
3. [Godot 4.7](https://godotengine.org/download/windows/) starten → *Importieren* → `project.godot` im Ordner auswählen → *Bearbeiten*.
4. F5 startet das Spiel.

## Neue Version holen

In GitHub Desktop auf *Fetch origin* bzw. *Pull origin* klicken, dann in Godot erneut F5.

## Prototyp 0.5: Drei abwechslungsreiche Strecken

- **Kurvenfieber-Ring** (594 m, Alpen): Brücke, Kuppe, Tunnel. 12 Runden.
- **Felsenschlucht** (2,0 km, Canyon): Anstieg auf 12 m, Tunnel mit Steigung und Kurven, dann **Kanone**: man wird über eine Schlucht geschossen und landet mit kleinem Boost. 4 Runden.
- **Gipfelsturm** (3,5 km, Hochgebirge): Passstraße auf 22 m, Abfahrt in einen Bergsee und **Unterwasserfahrt** (9 m tief, langsamer und rutschiger), langer Kurventunnel bergauf auf 24 m, Kanone ins Tal. 2 Runden.
- Rundenzahl richtet sich nach der Streckenlänge: die eingestellten Runden gelten für den Ring, die anderen Strecken bekommen ungefähr gleich viele Kilometer (mindestens 2 Runden). Ein Rennen dauert so etwa 4 bis 6 Minuten.
- Cup-Reihenfolge: Ring (kurz), Gipfelsturm (lang), Felsenschlucht (mittel).
- Streckendaten (Höhen, Tunnel, Wasser, Kanonen, Landschaftstyp) stehen in `scripts/track.gd` unter `LAYOUTS`.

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
- **Gadgets** aus den Überraschungsboxen: Funkenrakete (leicht zielsuchend, stößt weg), Ölfleck, Haftmine, Schockwelle (stößt alle in der Nähe weg, auch von der Brücke), Turbo, Dreifach-Turbo, Schild. Wer hinten liegt, bekommt eher Angriff und Turbo.
- **KI-Gegner** fahren Ideallinie mit Abweichung, nutzen Gadgets, fahren selbst an die Box.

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

## Automatischer Test (für Entwickler)

```
godot --headless --path . res://scenes/race.tscn -- --autopilot --autotest=400 --bots=7 --laps=12
```
Lässt ein komplettes Rennen ohne Bild durchlaufen und gibt das Ergebnis aus.
