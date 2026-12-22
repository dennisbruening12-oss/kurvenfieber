# Assets und Lizenzen

Jedes fremde oder erzeugte Asset wird hier eingetragen, bevor es ins Repo kommt.
Ziel ist ein Verkauf auf Steam: Nur Lizenzen, die kommerzielle Nutzung erlauben.

| Datei | Was | Quelle | Lizenz | Hinweise |
|---|---|---|---|---|
| `assets/cars/concept_car.glb` | Konzept-Sportwagen (Test-Auto für alle Fahrer) | [Khronos glTF-Sample-Assets: CarConcept](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/CarConcept), Modell von Eric Chadwick, basiert auf einem CC0-Modell von „Unity Fan“ | CC-BY 4.0 | **Namensnennung im Abspann nötig:** „CarConcept by Eric Chadwick / Darmstadt Graphics Group, CC-BY 4.0“. Nur zum Testen gedacht. Vor dem Release prüfen, dass kein Khronos-Logo sichtbar ist (Lenkrad-Emblem ist ausgeblendet). |
| `assets/audio/engine.ogg` | Motor-Loop | [Kenney Starter Kit Racing](https://github.com/KenneyNL/Starter-Kit-Racing) | CC0 | keine Namensnennung nötig |
| `assets/audio/skid.ogg` | Drift-/Reifenquietschen | Kenney Starter Kit Racing, Sound von Landeplage | CC0 | |
| `assets/audio/impact.ogg` | Aufprall | Kenney Starter Kit Racing | CC0 | |

Texturen für Asphalt, Gras, Kies und Wände werden im Spiel per Rauschen erzeugt (`scripts/visuals.gd`), dafür gibt es keine fremden Dateien.

## Mit KI erzeugte Assets (idea.ai)

Steam verlangt beim Einreichen eine Angabe, welche Inhalte mit KI erzeugt wurden. Alles hier muss dort genannt werden.

| Datei | Was | Werkzeug | Datum |
|---|---|---|---|
| `assets/cars/arena_racer.glb` | Eigenes Rennauto „Arena Racer“ (Standard-Fahrzeug), weißer Lack wird per Shader eingefärbt | idea.ai: Entwurfsbild mit Seedream 5.0 Flash, 3D mit Meshy 7.1 | 2026-12-06 |

Nutzungsrechte der idea.ai-Ergebnisse vor dem Release in den idea.ai-Nutzungsbedingungen prüfen (kommerzielle Nutzung).
| `assets/textures/rock.png`, `grass.png`, `asphalt.png`, `gravel.png` | Kachelbare Texturen für Fels, Almwiese, Asphalt, Kiesbett | idea.ai: Seedream 5.0 Flash | 2026-12-06 |
| `assets/scenery/rock_1.glb` | Großer Felsbrocken | idea.ai: Entwurfsbild Seedream 5.0 Flash, 3D mit Idol Max Turbo | 2026-12-06 |


## Gekaufte Modelle (CGTrader Premium-Abo, Royalty Free License, Dezember 2026)
Nur im privaten Repo verwenden, nicht weitergeben (Lizenz: https://www.cgtrader.com/pages/terms-and-conditions#royalty-free-license).

| Datei | Quelle | Autor |
|---|---|---|
| assets/cars/shc/car_a01..a10.glb | Generic 10 car pack (https://www.cgtrader.com/3d-models/car/sport-car/generic-10-car-pack-cd15dcd5-64c2-438f-8cb5-333e35065cce), umgewandelt: Rumpf + 4 Räder, auf 70.000 Dreiecke reduziert | denniswoo1993 |
| assets/cars/shc/car_b01..b05.glb | Generic 5 car pack (https://www.cgtrader.com/3d-models/car/sport-car/generic-5-car-pack), umgewandelt wie oben | denniswoo1993 |
| assets/props/road.glb | Highway Signs and Road Furniture Kit (Leitplanken, Schilder, Laternen, Schilderbrücke), umgewandelt, Texturen WebP | CGTrader-Abo (Einkaufsliste im Plan-Doc) |
| assets/props/port.glb | Shipping Containers and Port Kit (Container, Kran, Kaimauer, Poller) | CGTrader-Abo |
| assets/props/rail.glb | RailGuard 01 (Leitplanken-Bausatz) | CGTrader-Abo |
| assets/props/raceprops.glb | RaceTrack Prop Collection Vol1 – ohne Werbetafeln/Fahnen/Tribünen mit echten Markenlogos (Brands_Color.png aussortiert) | CGTrader-Abo |
| assets/props/street.glb | Urban Street Props Pack | CGTrader-Abo |
| assets/props/city.glb | Lowpoly Photorealistic City Buildings 2020 (×10 skaliert) | CGTrader-Abo |
| assets/props/eu_buildings.glb | European Buildings Asset Pack (10 Altbauten, gebackene Texturen 1024 px) | CGTrader-Abo |
| assets/props/towers.glb | MUNKMADE Skyscraper Asset Pack | CGTrader-Abo |
| assets/props/pine.glb | Pine Sylvestris (SpeedTree, LOD1, Nadel-Atlas) | CGTrader-Abo |
| assets/props/maple.glb | Maple Tree Pack (auf 30.000 Dreiecke reduziert) | CGTrader-Abo |
| assets/cars/sport_bike.glb (+ sport_bike_*.webp) | Sport Bike, LOD1, Texturen auf 1024 px | CGTrader-Abo |
| assets/menu/kit/SM_*/ | Garage Asset Pack (Spinde, Werkzeugschränke, Regale, Schreibtisch, Fässer, Lüftung, Lampen, Schilder) für die 3D-Garage im Menü, Texturen auf 1K verkleinert | CGTrader-Abo, gekauft 13.12.2026 |
| assets/menu/loot/crate_scifi.glb | Crate SciFi Game Ready (Kiste mit Deckel-Animation) für das Öffnen der Loot-Boxen | CGTrader-Abo, 13.12.2026 |
| assets/menu/loot/crate_mk4.glb, lootbox_01-03.glb | Loot-Kisten im Shop (Fieber-Box, 3er-Paket, Öffnen-Show) | CGTrader-Abo, 13.12.2026 |
| assets/menu/loot/pokal_gold.glb | Pokal (für Siegerehrung/Turnier vorbereitet) | CGTrader-Abo, 13.12.2026 |

Vor dem Release: zu jeder Zeile oben die genaue CGTrader-URL und den Autor aus der Einkaufsliste eintragen.

## Poly Haven (CC0, https://polyhaven.com/license)

| Datei | Quelle |
|---|---|
| assets/textures/forest_floor.jpg | brown_mud_leaves_01 (1024 px) |
| assets/textures/sand.jpg | coast_sand_rocks_02 (1024 px) |
| assets/textures/cobble.jpg | cobblestone_floor_08 (1024 px) |
| assets/textures/concrete.jpg | concrete_floor_worn_001 (1024 px) |
| assets/sky/tag.hdr | kloofendal_48d_partly_cloudy_puresky (2048×1024) |
| assets/sky/regen.hdr | overcast_soil_puresky (2048×1024) |
| assets/sky/abend.hdr, nacht.hdr | venice_sunset, dikhololo_night – zurzeit nicht benutzt (Foto zeigt Häuser/Bäume am Horizont) |

## Selbst gebaut im Code (keine Fremdlizenz)

| Datei | Inhalt | Hinweis |
|---|---|---|
| scripts/stil/, shaders/stil/, assets/ui/stil/ | Stilisierter Look der Strecken (Küste, Innenstadt, Hauptstadt, Hafen, Bergdorf, Altstadt, Gipfelsturm, Felsenschlucht, Autobahn): Häuser, Pflanzen, Tiere, Boote, Riff, Figuren, Himmel, Wasser, Ladebilder (eigene Spielaufnahmen) | prozedural, Schrift Saira (OFL), nur erfundene Marken |
| assets/obstacles/*.tscn, obstacle_model.gd | Zug, Tram, Bus, Kranlast, Welle, Felsbrocken, Schranke | prozedural; Kranlast nutzt Container aus port.glb (CGTrader-Abo), Felsbrocken nutzt rock_1.glb (idea.ai) |
| scenes/podium.tscn, scripts/podium.gd | Gameshow-Bühne für die Siegerehrung | prozedural, fiktive Beschriftung "KURVENFIEBER" |
| Regen-Effekt in scripts/visuals.gd | Partikel | prozedural |
| assets/obstacles/trap_*.tscn, trap_model.gd | Fallen: Baugerüst, Baum, Container-Stapel, Werbetafel | prozedural; Baum nutzt maple.glb (CGTrader-Abo), Werbetafel mit fiktiver Werbung |
| assets/props/boostpad.tscn, giftbox.tscn, nagelband.tscn, nebel.tscn, pickup_model.gd, shaders/boostpad.gdshader | Boost-Panel, Geschenkbox, Nagelband, Nebelwand | prozedural |
| assets/ui/items/*.png (tools/item_icons.py) | 15 Geschenk-Symbole | selbst gezeichnet per Skript |
| scripts/chalet.gd | Almhütten, Chalets, Scheunen | prozedural |
| scripts/ship.gd | Containerschiff (Container aus port.glb, CGTrader-Abo) | prozedural |
| assets/ui/tracks/*.jpg, assets/ui/loading_*.jpg (tools/track_images.py) | Streckenbilder für Menü, Ladebildschirm, Siegerehrung | Screenshots aus dem Spiel |
| shaders/car_skin.gdshader | Lackmuster und Finish der Skins | prozedural |
| assets/sfx/beep_kurz.wav, beep_lang.wav, mond_whoosh.wav | Countdown-Töne, Mond-Abstieg | synthetisiert per Skript |

## KI-Audio über idea.ai (ElevenLabs, erzeugt 07.12.2026)

Für die Steam-Angabe zu KI-Inhalten: Sprecher, Musik und zwei Effekte sind KI-generiert.

| Datei | Inhalt | Modell |
|---|---|---|
| assets/voice/*.mp3 | Kommentator der Siegerehrung (Deutsch, Stimme "Stadium Stefan"), 11 Sätze + 8 Namen | ElevenLabs v3 |
| assets/music/<biome>.mp3 | Streckenmusik, je 60 s Schleife (alpin, wald, canyon, kueste, hafen, autobahn, altstadt, stadt_nacht, hochgebirge, hauptstadt) | ElevenLabs Music |
| assets/music/podium.mp3, menu.mp3 | Siegerehrung (45 s), Menü/Intro (60 s) | ElevenLabs Music |
| assets/sfx/drumroll.mp3, fanfare.mp3 | Trommelwirbel, Fanfare mit Jubel | ElevenLabs Sound Effects |
| assets/voice/story/story_*.mp3 | Story-Modus „Das Fieber von Velaria“: 27 Sätze von Stadium Stefan (Prolog, Kapitel-Intros, Ergebnisse) | ElevenLabs v3 |
| assets/story/*.jpg | Story-Hintergründe (werkstatt, tankstelle, museum, gipfel_nacht, tankstelle_morgen), 2848×1600 | idea.ai: Seedream 4.5 |

Links zu allen Dateien: tools/audio_links.tsv (Laden mit tools/audio_holen.bat).

## Schrift

| Datei | Inhalt | Lizenz |
|---|---|---|
| assets/fonts/RacingSansOne-Regular.ttf | Überschriften, Titel, große Zahlen (Racing Sans One, Google Fonts) | SIL Open Font License 1.1, siehe assets/fonts/OFL_RacingSansOne.txt |
| assets/fonts/SairaSemiCondensed-Medium.ttf, -SemiBold.ttf, -Bold.ttf | Fließtext und Buttons (Saira Semi Condensed, Google Fonts) | SIL Open Font License 1.1, siehe assets/fonts/OFL_Saira.txt |

## Logo (KI-Bild)

| Datei | Inhalt | Herkunft |
|---|---|---|
| assets/ui/logo.png, logo_hoch.png, icon_k.png, keyart.jpg, icon.png | Logo "KURVENFIEBER", Hochformat, App-Icon "K", Keyart ohne Text | von Dennis mit Google Gemini erzeugt und freigegeben (13.12.2026), Originale in grafik/logo/final/. Für die Steam-Angabe: KI-generiertes Bild. |

## 19.12.2026: Grafik-Upgrade Maps

| Datei | Quelle | Lizenz |
|---|---|---|
| assets/props/mob_highrise.glb, mob_apartment.glb, mob_shops.glb, mob_hotels.glb (+ Texturen) | Modern City Buildings Mega Bundle (CGTrader, von Dennis gekauft) | CGTrader Royalty Free |
| shaders/road.gdshader, shaders/sky_clouds.gdshader | selbst geschrieben | Projekt |
| assets/crowd/*.res, crowd_*.png | Mixamo-Figuren (Adobe, von Dennis geladen), in Posen gebacken und vereinfacht (tools: Bake-Skript im Container) | Mixamo: lizenzfrei, kommerzielle Nutzung in Spielen erlaubt |
