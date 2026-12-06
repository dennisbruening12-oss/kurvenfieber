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
