# Kurvenfieber

Kart-Rennspiel für PC (Godot 4.5, GDScript). Kurze, schnelle Strecken, Sprit und Schaden, Boxenstopps, Gadgets, Controller-Steuerung.

## Auf den PC holen (einmalig)

1. [GitHub Desktop](https://desktop.github.com/) installieren und mit dem GitHub-Konto anmelden.
2. In GitHub Desktop: *File → Clone repository* → `kurvenfieber` wählen, Zielordner z. B. `C:\Spiele\kurvenfieber`.
3. [Godot 4.5](https://godotengine.org/download/windows/) starten → *Importieren* → `project.godot` im Ordner auswählen → *Bearbeiten*.
4. F5 startet das Spiel.

## Neue Version holen

In GitHub Desktop auf *Fetch origin* bzw. *Pull origin* klicken, dann in Godot erneut F5.

## Prototyp 0.1: Was drin ist

- **Hauptmenü** mit Modus (allein, gegen 1 Bot, gegen 7 Bots = max. 8 Karts), Runden (3/6/12), Vollbild (F11 oder Alt+Enter), Beenden. Komplett mit Controller bedienbar.
- **Eine Strecke** (ca. 600 m, Runde ca. 27 s) mit Kiesbett, Reifenstapeln, Tribüne und Boxengasse neben der Start-Ziel-Geraden.
- **Sprit:** Ein Tank reicht bei 12 Runden für etwa 5 Runden. Leerer Tank: Kart rollt aus, 5 Sekunden Strafe, dann Neustart in der Box mit vollem Tank (zählt nicht als Boxenstopp, kein Boost).
- **Schaden:** Rammen, Wandtreffer und Gadgets. Bis zu 40 % weniger Höchsttempo, ab 45 % raucht das Kart.
- **Boxenstopp:** In die Boxengasse (Tempolimit), im gelben Feld anhalten. Tanken und Reparieren laufen gleichzeitig (max. ca. 2,3 s). Beim Rausfahren gibt es 1,5 s Boost. In der letzten Runde ist die Einfahrt zu.
- **Pflichtstopp:** Mindestens ein Boxenstopp pro Rennen, sonst +15 s auf die Endzeit.
- **Überraschungsboxen** (3 Reihen à 4) mit Funkenrakete (leicht zielsuchend), Ölfleck, Turbo, Schild. Wer hinten liegt, bekommt eher Angriff und Turbo.
- **KI-Gegner** fahren Ideallinie mit Abweichung, nutzen Gadgets, fahren selbst an die Box.

## Steuerung

| Aktion | PS5-Controller | Xbox-Controller | Tastatur |
|---|---|---|---|
| Gas | R2 oder Kreuz | RT oder A | W / Pfeil hoch |
| Bremse / Rückwärts | L2 oder Kreis | LT oder B | S / Pfeil runter |
| Lenken | linker Stick, Steuerkreuz | linker Stick, Steuerkreuz | A, D / Pfeile |
| Gadget | Quadrat oder R1 | X oder RB | Leertaste / E |
| Pause | Options | Start | Esc / P |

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
