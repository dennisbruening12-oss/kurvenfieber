# Trailer-Aufnahmen (Hochformat 9:16)

Nur für Marketing-Clips, nicht Teil des Spiels.

1. `tools/trailer/override_hochformat.cfg` als `override.cfg` ins Projekt-Root kopieren (720x1280 Fenster). Danach wieder löschen!
2. Szene aufnehmen (Godot Movie Maker, feste 30 fps):
   `godot --path . --windowed --write-movie /tmp/shot/f.png --fixed-fps 30 --quit-after 120 res://scenes/race.tscn -- --autopilot --bots=7 --trailer --track=9 --tr_cam=chase`
3. Optionen von `--trailer` (scripts/trailer.gd):
   - `--tr_cam=chase|front|side|low|orbit|drone|wheel|fixed|box`
   - `--tr_at=` Startbedingung: `s:<Meter>`, `fly`, `wet`, `jump`, `near`, `behind:<m>`, `prepit:<m>`, `pitin:<m>`, `pitout`, `spin`, `boost`; `--tr_t=<s>` frühestens ab Rennzeit
   - `--tr_follow=<Kart>` (Standard: Spieler), `--tr_slow=0.4` Zeitlupe, `--tr_fov=`, `--tr_dist=`, `--tr_side=-1`
   - `--tr_dmg=`, `--tr_fuel=`, `--tr_predmg=` (vor dem Vorspulen, KI fährt dann in die Box), `--tr_item=rakete --tr_use=<s>`, `--tr_skip=<s>`
   - Ohne Qualifying, ohne HUD, Musikbus stumm.
4. Schnitt: `cut.py` (Texte, Sprit/Schaden-Balken), `endcard.py` (Kinoende), `build.sh plan.json out.mp4` (Musik, Spielsound, Effekte, -14 LUFS).
