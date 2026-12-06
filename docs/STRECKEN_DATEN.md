# Streckendaten (Datenvertrag Strecken-Thread / Grafik-Thread)

Strecken stehen in `data/tracks.json`, erzeugt mit `python3 tools/trackgen.py --plot /tmp/tracks`
aus `tools/track_defs.py` (Schildkröten-Pfad: Gerade `S(länge)`, Bögen `R(radius, winkel)` / `L(...)`, `AUTO(radius)` schließt den Kurs).
`Track.LAYOUTS` (static var) enthält diese Daten, Reihenfolge = Story.

| Index | id | Name | biome | Länge | Runden |
|---|---|---|---|---|---|
| 0 | bergdorf | Bergdorf | alpin | 1,3 km | 5 |
| 1 | waldpass | Waldpass & Stausee | wald | 2,0 km | 3 |
| 2 | felsenschlucht | Felsenschlucht | canyon | 2,3 km | 3 |
| 3 | kueste | Küstenstraße | kueste | 1,9 km | 3 |
| 4 | hafen | Hafen | hafen | 1,5 km | 4 |
| 5 | autobahn | Autobahnkreuz | autobahn | 2,7 km | 3 |
| 6 | altstadt | Altstadt | altstadt | 1,3 km | 5 |
| 7 | innenstadt | Innenstadt bei Nacht | stadt_nacht (`"night": true`) | 1,9 km | 3 |
| 8 | gipfelsturm | Gipfelsturm | hochgebirge | 2,8 km | 2 |
| 9 | hauptstadt | Hauptstadt-Finale | hauptstadt | 2,3 km | 3 |

## Keys pro Layout
- `id`, `name`, `kind`, `biome`, `laps`, `chapter`, `story`, `length`, `sky`, `horizon`, `grass`, `sun`, `sun_energy`, optional `night`
- `pts`: Mittellinie in Metern ([x, z], Abstand 2,5 m, geschlossen), Start/Ziel = `pts[0]`
- `profile`: [[Anteil, Höhe m], ...] (glatte Übergänge), auch negativ
- `surface`: [[von, bis, art]] – asphalt, beton, pflaster, holz, erde, kies, sand, schnee, gras (Fahrwerte `Track.SURF`)
- `bounds`: [[von, bis, links, rechts]] – bande, zaun, fels, gebaeude, container, leitplanke, mauer, hecke, feld, strand, offen, wasser, boxenmauer (Wandabstände `Track.BOUNDS`; offen/wasser = Absturzkante)
- `open`: [[von, bis]] (Abschnitte mit Absturzkante, aus bounds abgeleitet)
- `tunnels`: [[von, bis]], `water`: [[von, bis, spiegel]], `cannons`: [[abschuss, landung, flughöhe]]
- `pit`: {from, to, side (1 rechts / -1 links), style: dorf|berg|canyon|strand|hafen|autobahn|stadt|rennstrecke}
- `branches`: [{from, to, kind (abkuerzung|alternativ), name, pts, profile, surface, bounds, tunnels, water, length}]
- `obstacles`: [{kind, at, period, phase}] – zug, tram, bus, kran, welle, felsbrocken, schranke
- `pads`: [[Anteil, Versatz]], `boxes`: [Anteile]
- optional vom Grafik-Thread: `showcase` [[t, höhe]]

## Laufzeit (Track-Objekt)
- `T.paths()` = [Hauptlinie, Abzweigungen..., Boxengasse]; jeder Pfad ist ein `Track` mit `P, H, N, L, TA, SS, normal_at(i), EDGE_L/EDGE_R, WL/WR, FL/FR, BL/BR, SURFI, TUNNEL, WATER, WATER_Y, GAP, BRIDGE`; Abzweigungen haben `closed = false`, `s0/s1` (Position auf der Hauptlinie), Boxengasse `is_pit = true`.
- `T.branches`, `T.pit`, `T.pit_box_s`, `T.box_spot`, `T.pit_side`
- `T.flat_zone(Vector2)`: Boxengasse + Startaufstellung, Gelände flach halten
- `BRIDGE[i]`: unter diesem Punkt verläuft ein anderer Streckenteil (Gelände nicht hochziehen)

## Optik-Gruppen (scripts/world.gd, Platzhalter)
road (Asphalt/Beton), road_soft (andere Beläge, Vertex-Farben), road_edge, kerbs, road_lines, bounds_<art>, buildings, skirts, bridge_pillars, pit_<stil> (Node "Pit"), start_line, start_gantry, grid_marks.
Hindernis-Modelle: `res://assets/obstacles/<kind>.tscn` (falls vorhanden; Ursprung Mitte, Länge entlang +X), sonst Platzhalter.
