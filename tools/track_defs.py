# Streckendefinitionen (Schildkröten-Pfad). Rechtsbogen R(radius, winkel), Linksbogen L(...), Gerade S(länge).
# Optionen pro Segment (gelten für das ganze Segment, h = Höhe am Segmentende):
#   surf: asphalt|pflaster|erde|sand|schnee|beton|holz|kies|treibsand   b / bl / br: bande|zaun|fels|gebaeude|container|leitplanke|feld|offen
#   tunnel=True, water=spiegel_m (flood=[stand je runde]), cannon=scheitel_m, mark="name" (Ende), mark0="name" (Anfang)
# Weitere Keys pro Strecke:
#   jumps_def  [{at, len, h, gap}]  Sprungschanze: Rampe ab "at" (len m lang, Kante h m hoch), danach optional eine Lücke (gap m)
#   traps_def  [{kind, at, side}]   Falle (geruest|baum|container_stapel|werbetafel) am Rand, side -1 links / +1 rechts
#   obst_def   [{kind, at, period, phase}]  bewegte Hindernisse (zug|tram|bus|kran|welle|felsbrocken|schranke)
#   Treibsand (surf="treibsand") bekommt automatisch eine Boost-Panel-Kette (alle sand_pad_step m, Standard 30).
# Leitlinie (Dennis 07.12.): viele Schwenker und Schikanen, kurze Geraden (meist < 100 m), Tunnel, Sprünge,
# Fallen, schwerer zu fahren, kein "Viereck".
from trackgen import S, L, R, AUTO, P, poly, start_of

TRACKS = []


def WP(t, pts):
    """Strecke aus Wegpunkten (siehe trackgen.poly)."""
    t["segs"] = poly(pts)
    t["start"] = start_of(pts)
    t["wp"] = pts
    return t


def CHI(r, a, first="L", **o):
    """Schikane: links-rechts-links (oder umgekehrt), Richtung danach wie vorher."""
    A, B = (L, R) if first == "L" else (R, L)
    return [A(r, a, **o), B(r, 2 * a, **o), A(r, a, **o)]


def ESS(r, a, first="L", gap=0.0, **o):
    """S-Kurve: zwei gleich große Bögen in entgegengesetzte Richtung (Versatz zur Seite)."""
    A, B = (L, R) if first == "L" else (R, L)
    seq = [A(r, a, **o)]
    if gap > 0:
        seq.append(S(gap, **o))
    seq.append(B(r, a, **o))
    return seq


# 1 ---------------------------------------------------------------- Bergdorf
PF = dict(surf="pflaster", b="gebaeude")
TRACKS.append(WP({
    "id": "bergdorf", "name": "Bergdorf", "kind": "kurz", "biome": "alpin", "laps": 4,
    "chapter": 1, "story": "Hier fängt alles an: das Dorfrennen durch die Gassen, über die Almwiese und zurück zum Brunnen.",
    "sky": "3d7fd6", "horizon": "bfe0f5", "grass": "3f8f3c", "sun": -48.0, "sun_energy": 1.2,
    "pit_def": {"from": "m:-40", "to": "m:110", "side": -1, "style": "dorf"},
    "pads_def": [["alm", 0.0]],
    "boxes_def": ["kirche", "gasse", "kehre", "markt", "gasse2+113", "rathaus"],   # 10.12.: Boxen auf dem längeren Weg neben der Scheune
    "jumps_def": [{"at": "wiese", "len": 12, "h": 2.2},
                  {"at": "bach", "len": 13, "h": 3.0, "gap": 9},
                  {"at": "bahn+12", "len": 12, "h": 3.4}],
    "traps_def": [{"kind": "geruest", "at": "baustelle", "side": 1},
                  {"kind": "baum", "at": "rathaus", "side": -1}],
    "obst_def": [{"kind": "zug", "at": "bahn+32", "period": 14.0, "phase": 4.0}],
    "branch_defs": [{"from": "gasse2+50", "to": "rathaus0-15", "kind": "abkuerzung", "name": "Scheune", "lat0": -3.4, "lat1": -3.4, "hw": 3.6,
                     "segs": [L(9, 100, surf="pflaster", b="gebaeude"), S(30, surf="holz", b="gebaeude", tunnel=True), R(12, 20, surf="pflaster", b="gebaeude"), AUTO(10, surf="pflaster", b="gebaeude")]}],
}, [
    P(0, 0, 0, mark0="start", **PF),
    P(140, 0, 16, mark="baustelle", **PF),
    P(185, 50, 12, mark="kirche", **PF),
    P(150, 95, 11, mark="gasse", **PF),
    P(250, 125, 14, surf="erde", b="feld", h=3, mark0="wiese"),
    P(325, 95, 12, surf="erde", b="zaun", h=6),
    P(300, 170, 10, surf="erde", b="zaun", h=8, mark="haarnadel"),
    P(400, 215, 12, surf="erde", b="zaun", h=10, mark="alm0"),
    P(470, 150, 13, surf="erde", bl="zaun", br="fels", h=14),
    P(420, 92, 12, surf="erde", bl="fels", br="zaun", h=17, mark="gipfel"),
    P(330, 270, 14, surf="erde", b="zaun", h=14, mark="viadukt"),
    P(380, 320, 11, surf="erde", bl="offen", br="fels", h=15, mark="kehre"),
    P(300, 300, 16, surf="erde", b="zaun", h=15, mark0="bach"),
    P(235, 345, 16, surf="erde", b="zaun", h=11, mark="alm"),
    P(140, 340, 20, surf="asphalt", b="zaun", h=4, mark0="bahn"),
    P(80, 300, 14, surf="asphalt", b="zaun", h=2),
    P(30, 330, 14, surf="holz", b="zaun", h=1, mark="bruecke"),
    P(-45, 300, 14, h=0, mark="markt", **PF),
    P(-90, 240, 12, mark0="gasse2", **PF),
    P(15, 185, 11, mark="scheune", **PF),
    P(-75, 120, 14, mark0="rathaus0", mark="rathaus", **PF),
    P(-135, 60, 16, **PF),
    P(-95, 0, 20, **PF),
]))

# 2 ---------------------------------------------------------------- Waldpass & Stausee
EH = dict(surf="erde", b="hecke")
TRACKS.append(WP({
    "id": "waldpass", "name": "Waldpass & Stausee", "kind": "mittel", "biome": "wald", "laps": 3,
    "chapter": 1, "story": "Über den Pass zum Stausee: Wer die Staumauer zuerst erreicht, hat die halbe Miete.",
    "sky": "5a93c8", "horizon": "d7e6d0", "grass": "3d7a35", "sun": -40.0, "sun_energy": 1.1,
    "pit_def": {"from": "m:-60", "to": "m:110", "side": -1, "style": "berg"},
    "boxes_def": ["wald", "damm", "see", "forst", "schikane"],
    "pads_def": [["damm0", 3.0], ["tunnel0", 0.0]],
    "jumps_def": [{"at": "sprung1", "len": 13, "h": 2.8},
                  {"at": "sprung2", "len": 14, "h": 3.2, "gap": 10}],
    "traps_def": [{"kind": "baum", "at": "holzlager", "side": 1}, {"kind": "geruest", "at": "tunnel0+58", "side": 1},
                  {"kind": "baum", "at": "forstweg", "side": -1}],
    "obst_def": [{"kind": "felsbrocken", "at": "tunnel0", "period": 8.0, "phase": 2.0}],
    "branch_defs": [{"from": "waldweg-20", "to": "waldweg1+25", "kind": "abkuerzung", "name": "Holzfällerweg", "lat0": 3.4, "lat1": -3.4, "hw": 3.6,
                     "segs": [R(9, 60, surf="erde", b="hecke"), L(12, 45, surf="erde", b="hecke"), AUTO(12, surf="erde", b="hecke")]}],
}, [
    P(0, 0, 0, mark0="start"),
    P(150, 0, 22, b="hecke", h=3),
    P(210, 55, 14, h=5, mark0="waldweg", **EH),
    P(165, 105, 12, h=6, **EH),
    P(215, 150, 12, h=6, mark0="waldweg1", mark="wald", **EH),
    P(280, 140, 12, mark="holzlager", **EH),
    P(245, 230, 14, h=9, mark0="sprung1", **EH),
    P(310, 300, 16, h=12, mark="lichtung", **EH),
    P(400, 295, 14, b="fels", h=15),
    P(365, 225, 11, b="fels", h=17, mark="kehre"),
    P(445, 195, 14, b="fels", h=19, mark="damm0"),
    P(440, 70, 0, surf="beton", b="mauer", h=20, mark="damm"),
    P(440, 40, 16, b="fels", h=20, mark="tunnel0"),
    P(470, -40, 18, b="fels", tunnel=True, h=14),
    P(400, -95, 16, b="fels", tunnel=True, h=8, mark0="steg0"),
    P(335, -50, 13, b="fels", h=6, mark="ufer"),
    P(290, -115, 12, b="fels", h=4),
    P(200, -125, 14, bl="wasser", br="bande", h=1, mark="see"),
    P(135, -80, 13, h=0),
    P(95, -135, 12, h=0),
    P(30, -165, 14, b="hecke", h=0, mark="forst"),
    P(-60, -135, 14, h=2, mark0="sprung2", **EH),
    P(-70, -55, 14, h=4, mark="forstweg", **EH),
    P(-150, -30, 14, h=2, **EH),
    P(-150, 35, 14, h=0),
    P(-75, 0, 16, mark="schikane"),
]))

# 3 ---------------------------------------------------------------- Felsenschlucht
TRACKS.append(WP({
    "id": "felsenschlucht", "name": "Felsenschlucht", "kind": "mittel", "biome": "canyon", "laps": 3,
    "chapter": 1, "story": "Die Schlucht trennt das Bergland vom Meer. Treibsand im Talboden, die einzige Brücke ist eine Kanone.",
    "sky": "4f8fcf", "horizon": "f0c79a", "grass": "9a7a4a", "sun": -38.0, "sun_energy": 1.3,
    "pit_def": {"from": "m:-60", "to": "m:100", "side": -1, "style": "canyon"},
    "boxes_def": ["kehre", "landung", "canyon", "trog", "bogen"],
    "pads_def": [["rampe0", 0.0]],
    "jumps_def": [{"at": "sprung1", "len": 13, "h": 3.0, "gap": 12},
                  {"at": "sprung2", "len": 12, "h": 2.6}],
    "traps_def": [{"kind": "geruest", "at": "mine", "side": 1},
                  {"kind": "container_stapel", "at": "trog", "side": -1}],
    "obst_def": [{"kind": "felsbrocken", "at": "geroell", "period": 6.0, "phase": 0.0},
                 {"kind": "felsbrocken", "at": "canyon", "period": 7.0, "phase": 3.0},
                 {"kind": "felsbrocken", "at": "bogen", "period": 6.5, "phase": 1.5}],
    "branch_defs": [{"from": "sand0+25", "to": "kehre0-15", "kind": "abkuerzung", "name": "Felssims", "lat0": 3.4, "lat1": 3.4, "hw": 3.6, "boxes_m": [52],
                     "segs": [R(9, 75, surf="kies", b="fels", h=7), S(8, surf="kies", b="fels", h=9), L(12, 75, surf="kies", bl="offen", br="fels", h=11), S(30, surf="kies", bl="offen", br="fels", h=11), AUTO(12, surf="kies", bl="offen", br="fels")]}],
}, [
    P(0, 0, 0, b="fels", mark0="start"),
    P(140, 0, 36, surf="sand", b="fels", h=2),
    P(205, 60, 14, surf="sand", b="fels", h=4, mark0="sims0"),
    P(180, 130, 12, surf="treibsand", b="fels", h=5, mark0="sand0"),
    P(305, 175, 18, surf="sand", b="fels", h=8, mark0="kehre0", mark="kehre"),
    P(335, 90, 20, surf="sand", b="fels", h=10, mark="geroell"),
    P(425, 60, 28, b="fels", h=14, mark="rampe0"),
    P(475, 130, 30, bl="offen", br="fels", h=16, mark="rampe"),
    P(475, 190, 0, cannon=12, h=14),
    P(475, 285, 0, b="fels", h=12, mark="landung"),
    P(475, 330, 24, b="fels", tunnel=True, h=6),
    P(400, 385, 24, b="fels", tunnel=True, h=0, mark="mine"),
    P(310, 360, 28, b="fels", tunnel=True, h=-2),
    P(250, 425, 20, surf="sand", b="fels", h=0, mark0="sprung1"),
    P(150, 405, 14, surf="sand", b="fels", h=0, mark="canyon"),
    P(105, 455, 12, surf="sand", b="fels", h=1),
    P(60, 410, 12, b="fels", h=2),
    P(0, 385, 30, b="fels", h=4, mark="trog"),
    P(-65, 425, 14, b="fels", h=6),
    P(-140, 380, 12, b="fels", h=4, mark0="sprung2"),
    P(-100, 320, 11, b="fels", h=5),
    P(-160, 265, 11, b="fels", h=6, mark="bogen"),
    P(-105, 205, 12, b="fels", h=6),
    P(-165, 145, 12, b="fels", h=4),
    P(-115, 85, 12, b="fels", h=2),
    P(-160, 40, 14, b="fels", h=0),
    P(-90, 0, 18, b="fels"),
]))

# 4 ---------------------------------------------------------------- Küstenstraße & Strand
TRACKS.append(WP({
    "id": "kueste", "name": "Küstenstraße", "kind": "mittel", "biome": "kueste", "laps": 4,
    "chapter": 2, "story": "Endlich das Meer! Die Küstenstraße führt über Klippen und quer über den Strand, und mit jeder Runde steigt die Flut.",
    "sky": "4aa3e0", "horizon": "f6e7c8", "grass": "6a9a45", "sun": -45.0, "sun_energy": 1.35,
    "pit_def": {"from": "m:-50", "to": "m:110", "side": -1, "style": "strand"},
    "boxes_def": ["hafenecke", "leuchtturm", "strand0", "steg", "markt"],
    "pads_def": [["klippe", -2.5]],
    "jumps_def": [{"at": "sprung1", "len": 12, "h": 2.6}],
    "traps_def": [{"kind": "werbetafel", "at": "gasse", "side": -1},
                  {"kind": "geruest", "at": "markt", "side": 1}],
    "obst_def": [{"kind": "welle", "at": "wellen", "period": 6.0, "phase": 0.0}],
}, [
    P(0, 0, 0, surf="pflaster", bl="gebaeude", br="bande", mark0="start"),
    P(130, 0, 28, surf="pflaster", bl="gebaeude", br="mauer", mark="hafenecke"),
    P(190, -55, 22, bl="mauer", br="offen", h=4),
    P(230, -135, 38, bl="fels", br="offen", h=10),
    P(320, -175, 26, bl="fels", br="offen", h=15, mark="klippe"),
    P(420, -150, 26, bl="fels", br="offen", h=16),
    P(500, -195, 14, bl="mauer", br="offen", h=18, mark="leuchtturm"),
    P(525, -95, 24, bl="offen", br="fels", h=14, mark0="sprung1"),
    P(470, 0, 24, bl="offen", br="fels", h=10),
    P(505, 90, 30, b="fels", h=5),
    P(430, 155, 50, surf="sand", b="strand", h=1, mark="strand0"),
    P(330, 165, 26, surf="treibsand", b="strand", h=0, mark="wellen"),
    P(210, 195, 26, surf="sand", b="strand", h=0),
    P(130, 230, 22, surf="asphalt", bl="mauer", br="offen", h=-6.5, water=-7.4, flood=[-7.4, -3.6, -1.6, -0.8], mark="flut"),
    P(40, 265, 22, surf="holz", b="zaun", h=0, mark="steg"),
    P(-40, 225, 20, surf="pflaster", b="gebaeude", mark="gasse"),
    P(-60, 150, 20, surf="pflaster", b="gebaeude"),
    P(-20, 100, 16, surf="pflaster", b="gebaeude", mark="markt"),
    P(-80, 55, 16, surf="pflaster", b="gebaeude"),
    P(-60, 0, 20, surf="pflaster", bl="gebaeude", br="bande"),
]))

# 5 ---------------------------------------------------------------- Hafen
BC = dict(surf="beton", b="kai")   # 13.12.: Hafengelände offen (Container als feste Körper), daneben Reset wie Absturz
TRACKS.append(WP({
    "id": "hafen", "name": "Hafen", "kind": "kurz", "biome": "hafen", "laps": 4,
    "chapter": 2, "story": "Zwischen Containern und Kränen geht es um jeden Zentimeter. Über das Hafenbecken hilft nur die Kanone.",
    "sky": "7aa6cf", "horizon": "e2e6ea", "grass": "6a7a5a", "sun": -35.0, "sun_energy": 1.15,
    "pit_def": {"from": "m:-45", "to": "m:110", "side": -1, "style": "hafen"},
    "boxes_def": ["kran", "ufer", "gleis", "kai", "lager"],
    "pads_def": [["pier0", 0.0]],
    "jumps_def": [{"at": "sprung1", "len": 12, "h": 2.8}, {"at": "gleis-58", "len": 12, "h": 3.4},
                  {"at": "stapel+28", "len": 10, "h": 2.2},
                  {"at": "deck_ab-22", "len": 10, "h": 2.0, "gap": 12}],
    "traps_def": [{"kind": "container_stapel", "at": "stapel", "side": 1},
                  {"kind": "container_stapel", "at": "kai-30", "side": -1}],
    "obst_def": [{"kind": "kran", "at": "kran", "period": 5.0, "phase": 0.0},
                 {"kind": "zug", "at": "gleis-30", "period": 15.0, "phase": 6.0}],
    # 08.12.: Oben übers Containerdeck (lenken) oder unten gerade durch den Containertunnel
    "branch_defs": [{"from": "kai-40", "to": "m:-60", "kind": "alternativ", "name": "Containertunnel",
                     "lat0": 3.4, "lat1": -3.4, "hw": 4.0,
                     # 10.12. (Dennis): in einer zufälligen Runde versperrt eine Pollerreihe die Durchfahrt
                     "blocks_m": [[48, l, 0.8, 0.8, "poller", "sperre"] for l in (-5.6, -3.4, -1.2, 1.2, 3.4, 5.6)],
                     "segs": [R(25, 50, surf="beton", b="container", h=0),
                              S(60, surf="beton", b="container", tunnel=True, h=0),
                              L(30, 30, surf="beton", b="container", tunnel=True, h=0),
                              S(10, surf="beton", b="container", tunnel=True, h=0),
                              AUTO(25, surf="beton", b="container", h=0)]}],
}, [
    P(0, 0, 0, mark0="start", **BC),
    P(110, 0, 18, **BC),
    P(140, 60, 16, **BC),
    P(110, 115, 16, mark="kran", **BC),
    P(175, 155, 16, mark="stapel", **BC),
    P(250, 125, 20, h=2, mark="pier0", **BC),
    P(300, 175, 28, surf="beton", bl="offen", br="container", h=4, mark="pier"),
    P(300, 235, 0, cannon=10, h=4),
    P(300, 315, 0, surf="beton", b="leitplanke", h=3, mark="ufer"),
    P(300, 350, 20, surf="beton", b="gebaeude", tunnel=True, mark="halle"),
    P(230, 385, 20, surf="beton", b="gebaeude", tunnel=True),
    P(160, 350, 15, surf="beton", b="gebaeude", mark0="hallenende"),
    P(115, 405, 15, mark="gleis", **BC),
    P(35, 385, 24, mark0="sprung1", **BC),
    P(-40, 425, 20, surf="beton", bl="container", br="offen", h=0, mark="kai"),
    # 08.12.: Containerdeck: Rampe hoch, oben auf den Containern weiter, am Ende Sprung runter
    P(-95, 350, 20, surf="beton", bl="container", br="offen", h=5.2, mark0="deck0"),
    P(-60, 280, 15, surf="beton", bl="offen", br="container", h=5.2),
    P(-105, 220, 15, surf="beton", bl="container", br="offen", h=5.2, mark="lager"),
    P(-60, 150, 14, surf="beton", b="container", h=5.2, mark="deck_ab"),
    P(-105, 80, 14, h=0, **BC),
    P(-70, 0, 22, **BC),
]))

# 6 ---------------------------------------------------------------- Autobahnkreuz
TRACKS.append({
    "id": "autobahn", "name": "Autobahnkreuz", "kind": "lang", "biome": "autobahn", "laps": 4,
    "chapter": 2, "story": "Vollgas auf der gesperrten Autobahn. Im Kreuz geht es über- und untereinander, auf der Baustelle wird es eng.",
    "sky": "6d9fd4", "horizon": "eaeef0", "grass": "6a8a4a", "sun": -50.0, "sun_energy": 1.2,
    "start": (0, 0, 0), "bounds_default": "leitplanke",
    "segs": [
        S(180, mark0="start"),
        R(40, 70, h=4),
        *CHI(22, 40, "L", h=8),
        S(60, h=10, mark="bruecke"),
        R(35, 100, h=10),
        S(60, h=8, mark="kleeblatt0"),
        R(36, 270, h=-2, mark="kleeblatt"),
        S(60, h=0, mark0="sprung1"),
        *CHI(18, 40, "L", h=0, mark="baustelle0"),
        S(50, b="container", h=0, mark="baustelle"),
        *CHI(14, 45, "R", b="container", h=0),
        R(30, 80, h=0),
        L(30, 40),
        S(90, tunnel=True, mark="tunnel"),
        R(30, 40, tunnel=True),
        S(40, mark="ausfahrt"),
        R(22, 90, b="fels"),
        S(60, mark0="sprung2", b="fels"),
        *CHI(20, 40, "L"),
        S(40, mark="rastplatz0"),
        # 08.12.: Hauptweg geradeaus mit Teilrampe rechts, Rastplatz-Schleife als Sonderweg
        S(36, h=7),
        S(46.7, h=7, mark="rastplatz"),
        S(50, h=10, mark="bruecke2"),
        *CHI(22, 40, "L", h=6),
        S(30, h=2),
        *ESS(30, 40, "L", 15, h=0),
        AUTO(40),
    ],
    "pit_def": {"from": "m:-70", "to": "m:140", "side": 1, "style": "autobahn"},
    "boxes_def": ["bruecke", "baustelle", "tunnel", "ausfahrt", "bruecke2"],
    "pads_def": [["kleeblatt0", 0.0], ["tunnel", 3.0]],
    "jumps_def": [{"at": "sprung1", "len": 14, "h": 3.4, "gap": 14},
                  {"at": "sprung2", "len": 14, "h": 3.0},
                  {"at": "rastplatz0+4", "len": 13, "h": 2.6, "lat": 3.5, "w": 7.0}],
    "traps_def": [{"kind": "geruest", "at": "baustelle0", "side": 1},
                  {"kind": "werbetafel", "at": "m:-180", "side": -1}],
    "obst_def": [{"kind": "kran", "at": "baustelle", "period": 5.0, "phase": 0.0}],
    "traffic": {"n": 7, "speed": 15.0, "lane": 5.2, "lanes": [5.2], "n_back": 6, "speed_back": 17.0, "back_lane": -5.2},
    # 08.12. abends: Rastplatz links neben der Autobahn, ohne Unterführung (Dennis: Wege überlappten optisch)
    "branch_defs": [{"from": "rastplatz0-25", "to": "rastplatz+46", "kind": "alternativ", "name": "Rastplatz",
                     "lat0": -3.4, "lat1": -3.4, "hw": 4.2, "boxes_m": [75, 100],
                     "segs": [L(35, 50, surf="beton", b="zaun", h=6.5),
                              R(35, 50, surf="beton", b="zaun", h=7),
                              S(50, surf="beton", b="zaun", h=7),
                              R(30, 50, surf="beton", b="zaun", h=8),
                              AUTO(30, surf="beton", b="zaun")]},
                    # 08.12.: Bergpfad rechts über den Tunnelberg, kommt hinter der Schanze wieder raus
                    {"from": "tunnel-125", "to": "sprung2+50", "kind": "abkuerzung", "name": "Bergpfad",
                     "lat0": 3.4, "lat1": 3.4, "hw": 3.6, "boxes_m": [85],
                     # 09.12.: zweigt vor dem Tunnelportal ab und mündet hinter der Landung von Schanze 2
                     "segs": [R(25, 55, surf="erde", b="fels", h=2), S(15, surf="erde", b="fels", h=6),
                              L(25, 70, surf="erde", b="fels", h=9), S(40, surf="erde", b="fels", h=10),
                              R(25, 20, surf="erde", b="fels", h=8), AUTO(30, surf="erde", b="fels")]}],
})

# 7 ---------------------------------------------------------------- Altstadt
TRACKS.append(WP({
    "id": "altstadt", "name": "Altstadt", "kind": "kurz", "biome": "altstadt", "laps": 5,
    "chapter": 3, "story": "Enge Gassen, Kopfsteinpflaster, Baugerüste an jeder Ecke und eine Straßenbahn, die keine Rücksicht nimmt.",
    "sky": "5b8fc9", "horizon": "f1dcc0", "grass": "4f7a3a", "sun": -30.0, "sun_energy": 1.1,
    "bounds_default": "gebaeude",
    "pit_def": {"from": "m:-40", "to": "m:110", "side": -1, "style": "stadt"},
    "boxes_def": ["tram", "stadttor", "dom", "markt", "gasse"],
    "jumps_def": [{"at": "treppe", "len": 11, "h": 2.0}],
    "traps_def": [{"kind": "geruest", "at": "geruest1", "side": 1},
                  {"kind": "geruest", "at": "geruest2", "side": -1},
                  {"kind": "werbetafel", "at": "markt", "side": 1}],
    "obst_def": [{"kind": "tram", "at": "tram", "period": 12.0, "phase": 3.0}],
}, [
    P(0, 0, 0, surf="pflaster", mark0="start"),
    P(110, 0, 14, surf="pflaster", mark="tram"),
    P(130, 70, 13, surf="pflaster"),
    P(80, 110, 13, surf="pflaster"),
    P(120, 170, 14, surf="pflaster", tunnel=True, mark="stadttor"),
    P(35, 210, 16, surf="pflaster", h=2),
    P(-45, 180, 12, surf="pflaster", h=4, mark="geruest1"),
    P(-35, 120, 12, surf="pflaster", h=4),
    P(-100, 90, 14, surf="pflaster", h=3, mark="dom"),
    P(-180, 120, 14, surf="pflaster", h=2, mark0="treppe"),
    P(-235, 60, 14, surf="pflaster", h=0),
    P(-215, -15, 18, surf="pflaster", bl="gebaeude", br="mauer", mark="markt0"),
    P(-150, -75, 12, surf="pflaster", bl="gebaeude", br="mauer", mark="markt"),
    P(-75, -105, 12, surf="pflaster", h=2, mark="geruest2"),
    P(-10, -70, 11, surf="pflaster", h=1, mark="gasse"),
    P(-70, -35, 11, surf="pflaster", h=0),
    P(-130, 0, 14, surf="pflaster"),
]))

# 8 ---------------------------------------------------------------- Innenstadt bei Nacht
TRACKS.append({
    "id": "innenstadt", "name": "Innenstadt bei Nacht", "kind": "mittel", "biome": "stadt_nacht", "laps": 4,
    "chapter": 3, "story": "Die Lichter der Stadt, eine Spirale durchs Parkhaus und der Fluss, der bei Regen über die Ufer tritt.",
    "sky": "0b1430", "horizon": "2a2f5a", "grass": "2f4a2a", "sun": -12.0, "sun_energy": 0.25, "night": True,
    "start": (0, 0, 0), "bounds_default": "gebaeude",
    "segs": [
        S(130, mark0="start"),
        R(25, 85),
        *ESS(20, 40, "L", 20),
        S(50, mark="boulevard"),
        L(28, 90),
        S(50, h=0, mark="einfahrt"),
        # 09.12. abends (Dennis): statt Spirale ein Block mit Parkhaus, Hauptweg außen herum
        L(14, 90, mark0="parkhaus0"),
        S(40, mark="parkhaus"),
        R(14, 90),
        S(28.6),
        R(14, 86.8),
        S(46.9, mark0="parkhaus_ab"),
        S(50, b="bande", h=0, mark0="rampe"),
        S(110, surf="beton", b="leitplanke", h=6, mark="fluss"),
        R(28, 90, h=2),
        S(60, mark="bus"),
        *CHI(16, 40, "L", mark="allee"),
        S(40, mark0="sprung1"),
        S(25, tunnel=True, h=-9, water=-4.0, flood=[-12.0, -4.0, -3.5]),
        S(30, tunnel=True, h=-9, water=-4.0, flood=[-12.0, -4.0, -3.5], mark="unterfuehrung"),
        S(30, h=0, water=-4.0, flood=[-12.0, -4.0, -3.5]),
        *ESS(22, 45, "L", 0),
        S(40),
        R(20, 90, mark="kreuzung"),
        S(70, mark="baustelle"),
        *CHI(14, 45, "R"),
        S(50),
        L(16, 60),
        R(16, 60),
        S(40),
        AUTO(25),
    ],
    "pit_def": {"from": "m:-60", "to": "m:130", "side": -1, "style": "stadt"},
    "boxes_def": ["boulevard", "fluss", "bus", "kreuzung", "m:-120"],
    "pads_def": [["rampe", 0.0]],
    "jumps_def": [{"at": "sprung1", "len": 12, "h": 2.6}],
    "traps_def": [{"kind": "werbetafel", "at": "einfahrt", "side": -1},
                  {"kind": "geruest", "at": "baustelle", "side": 1}],
    "obst_def": [{"kind": "bus", "at": "bus", "period": 10.0, "phase": 2.0},
                 {"kind": "tram", "at": "m:-200", "period": 12.0, "phase": 1.0}],
    "branch_defs": [{"from": "parkhaus-28", "to": "parkhaus_ab+45", "kind": "abkuerzung", "name": "Parkhaus",
                     "lat0": 3.4, "lat1": 3.4, "hw": 3.6,
                     # 09.12. abends: quer durchs Erdgeschoss des Parkhauses im Häuserblock (beton + tunnel = Parkhaus-Optik)
                     "segs": [R(12, 90, surf="beton", b="gebaeude", tunnel=True), S(28, surf="beton", b="gebaeude", tunnel=True),
                              R(12, 90, surf="beton", b="gebaeude", tunnel=True), AUTO(10, surf="beton", b="gebaeude", tunnel=True)]}],
})

# 9 ---------------------------------------------------------------- Gipfelsturm
TRACKS.append({
    "id": "gipfelsturm", "name": "Gipfelsturm", "kind": "lang", "biome": "hochgebirge", "laps": 3,
    "chapter": 3, "story": "Serpentinen, Eis, Steinschlag und ein Bergsee: Der höchste Pass des Landes ist die letzte Hürde vor der Hauptstadt.",
    "sky": "6a9fd8", "horizon": "e4eef8", "grass": "5b7f4a", "sun": -30.0, "sun_energy": 1.15,
    "start": (0, 0, 0),
    "segs": [
        S(150, mark0="start"),
        R(45, 80, h=3),
        *ESS(28, 40, "L", 10, h=6),
        S(50, h=8, mark0="sprung1"),
        R(30, 90, b="fels", h=10),
        S(80, bl="offen", br="fels", h=14, mark="steinschlag"),
        L(14, 180, b="fels", h=17, mark="kehre1"),
        S(90, bl="fels", br="offen", h=22),
        R(14, 180, b="fels", h=25, mark="kehre2"),
        *CHI(24, 30, "L", b="fels", h=28),
        S(50, b="fels", h=30),
        L(14, 180, surf="schnee", b="fels", h=33, mark="kehre3"),
        S(70, surf="schnee", bl="fels", br="offen", h=37, mark="huette"),
        R(40, 90, surf="schnee", b="fels", tunnel=True, h=40),
        S(50, surf="schnee", b="fels", tunnel=True, h=40),
        R(40, 90, surf="schnee", b="fels", tunnel=True, h=38),
        *ESS(30, 35, "L", 20, surf="schnee", b="fels", tunnel=True, h=34),
        S(60, surf="schnee", b="fels", tunnel=True, h=32, mark="eistunnel"),
        L(35, 90, surf="schnee", bl="offen", br="fels", h=26),
        S(60, surf="schnee", bl="offen", br="fels", h=20, mark0="sprung2"),
        *CHI(22, 35, "R", bl="offen", br="fels", h=12),
        R(30, 90, b="fels", h=4),
        S(130, b="fels", h=-8, water=0.0, mark="see"),
        R(40, 90, b="fels", h=0),
        S(70, b="fels", h=12, mark="schanze"),
        S(90, cannon=14, h=8),
        S(50, h=4, mark="landung"),
        *CHI(26, 35, "L"),
        S(50, mark="tal"),
        *ESS(30, 35, "R", 10),
        S(40),
        *CHI(22, 35, "L"),
        AUTO(40),
    ],
    "pit_def": {"from": "m:-60", "to": "m:140", "side": -1, "style": "berg"},
    "boxes_def": ["steinschlag", "kehre2", "huette", "eistunnel", "landung"],
    "pads_def": [["kehre2", 0.0], ["eistunnel", 0.0], ["m:-300", 0.0], ["m:-262", -3.0], ["m:-232", 3.0]],
    # 09.12. (Dennis): Röhre im Tal, man fährt am Boden, an der Wand und an der Decke
    "warps_def": [{"kind": "tube", "at": "m:-295", "len": 100.0, "rt": 7.0, "turns": 1.0, "vmin": 16.0}],
    "jumps_def": [{"at": "sprung1", "len": 13, "h": 2.8},
                  {"at": "sprung2", "len": 13, "h": 3.2, "gap": 11}],
    "traps_def": [{"kind": "baum", "at": "huette", "side": -1}],
    "obst_def": [{"kind": "felsbrocken", "at": "steinschlag", "period": 6.0, "phase": 1.0},
                 {"kind": "felsbrocken", "at": "kehre3", "period": 7.5, "phase": 4.0}],
})

# 10 --------------------------------------------------------------- Hauptstadt-Finale
GB = dict(b="gebaeude")
TRACKS.append(WP({
    "id": "hauptstadt", "name": "Hauptstadt-Finale", "kind": "lang", "biome": "hauptstadt", "laps": 3,
    "chapter": 4, "story": "Das große Finale: Start im Stadion, durch den Schlosspark, unter dem Fluss hindurch und zurück vor die jubelnde Menge.",
    "sky": "4f86c6", "horizon": "f3d9b0", "grass": "4f8a3c", "sun": -28.0, "sun_energy": 1.25,
    "branch_defs": [{"from": "landung+12", "to": "baustelle+18", "kind": "abkuerzung", "name": "Hinterhof",
                     "lat0": 3.4, "lat1": 3.4, "hw": 3.0,
                     # Hindernisse auf der Abkürzung: [Meter ab Abzweig, Querlage, Länge, Breite, Art]
                     "blocks_m": [[60, -1.6, 1.8, 2.0, "kisten"], [95, 1.6, 1.8, 2.0, "fass"], [130, -1.6, 1.8, 2.0, "kisten"],
                                  [165, 1.6, 1.8, 2.0, "fass"], [232, -1.6, 1.8, 2.0, "kisten"]],
                     "segs": [R(10, 55, surf="pflaster", **GB), S(14, surf="pflaster", **GB), L(14, 55, surf="pflaster", **GB),
                              S(160, surf="pflaster", **GB), L(24, 60, surf="pflaster", **GB), S(20, surf="pflaster", tunnel=True, **GB),
                              AUTO(16, surf="pflaster", **GB)]}],
    "pit_def": {"from": "m:-60", "to": "m:120", "side": 1, "style": "rennstrecke"},
    "boxes_def": ["stadion", "park", "fluss", "landung", "baustelle0", "looping+100", "rueckweg+70"],
    "pads_def": [["allee", 0.0], ["fluss0", 0.0], ["dach-60", 0.0], ["looping-70", -2.5], ["looping-45", 2.5], ["looping-22", 0.0]],
    "jumps_def": [{"at": "sprung1", "len": 12, "h": 2.6},
                  {"at": "dach-10", "len": 10, "h": 1.4, "gap": 18},
                  {"at": "sprung2", "len": 13, "h": 3.0, "gap": 10},
                  {"at": "rueckweg", "len": 12, "h": 2.4}],
    # Looping auf der langen Geraden (Fahrphysik eben, Darstellung als Schleife)
    "warps_def": [{"kind": "loop", "at": "looping", "len": 75.0, "k": 1.3, "w": 7.5, "vmin": 17.0}],
    "traps_def": [{"kind": "werbetafel", "at": "allee", "side": 1},
                  {"kind": "geruest", "at": "baustelle+48", "side": -1},
                  {"kind": "werbetafel", "at": "looping+135", "side": -1}],
    "obst_def": [{"kind": "bus", "at": "regierung", "period": 11.0, "phase": 2.0}],
}, [
    P(0, 0, 0, b="mauer", mark0="start"),
    P(130, 0, 35, b="mauer"),
    P(180, 65, 30, b="mauer", mark="stadion"),
    P(105, 115, 24, b="mauer"),
    P(40, 90, 30, mark="allee", **GB),
    P(-25, 150, 26, mark0="sprung1", **GB),
    P(20, 235, 26, surf="kies", b="hecke", mark="park0"),
    P(110, 250, 25, surf="kies", b="hecke", mark="park", h=0),
    # Parkhaus: drei Rampen (je +5 m), oben übers Dach und mit Sprung runter
    P(160, 250, 12, surf="beton", b="mauer", tunnel=True, h=5, mark0="parkhaus0"),
    P(160, 330, 12, surf="beton", b="mauer", tunnel=True),
    P(184, 330, 12, surf="beton", b="mauer", tunnel=True, h=10),
    P(184, 255, 12, surf="beton", b="mauer", tunnel=True),
    P(208, 255, 12, surf="beton", b="mauer", h=15, mark="dach"),
    P(208, 350, 0, surf="pflaster", b="gebaeude", h=0),
    P(208, 440, 18, surf="pflaster", b="gebaeude", mark="schloss"),
    # 10.12.: Fluss-Unterführung: bis zum Wasser eben, dann in ~25 m auf -4,5 (sonst sichtbarer flacher Übergang)
    P(110, 495, 28, b="fels", h=0, mark="fluss0"),
    P(-30, 505, 28, b="fels", tunnel=True, h=-4.5, water=0.0),
    P(-50.6, 490.8, 0, b="fels", tunnel=True, h=-4.8, water=0.0, mark="fluss"),
    P(-110, 450, 28, b="mauer", h=8, mark="schanze"),
    P(-110, 370, 0, cannon=12, h=6),
    P(-110, 285, 0, b="gebaeude", h=2, mark="landung"),
    P(-110, 240, 28, b="gebaeude", h=0),
    P(-210, 205, 28, h=0, mark="regierung", **GB),
    P(-265, 140, 20, mark="baustelle0", **GB),
    P(-195, 100, 16, mark0="sprung2", **GB),
    P(-245, 40, 16, mark0="baustelle", **GB),
    # Verlängerung 09.12.: lange Gerade mit Looping, Rückweg mit Schikane
    P(-220, -130, 30, b="mauer"),
    P(-20, -130, 0, b="mauer", mark0="looping"),
    P(170, -130, 30, b="mauer"),
    P(190, -60, 25, b="mauer"),
    P(90, -40, 22, b="mauer", mark0="rueckweg"),
    P(30, -80, 20, b="mauer"),
    P(-60, -50, 20, b="mauer"),
    P(-120, -20, 16, b="mauer"),
    P(-90, 0, 16, b="mauer"),
]))
