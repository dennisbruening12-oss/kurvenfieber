class_name Vehicles
extends RefCounted
## Fahrzeugdaten. Werte sind Faktoren auf die Grundphysik (1.0 = Standard).
## Bewusst ausgeglichen: jedes Fahrzeug hat Stärken und Schwächen.
## Später: Garage/Auswahl, Upgrades (UPGRADE_STEP pro Stufe), Skins.
##   acc      Beschleunigung
##   top      Höchstgeschwindigkeit
##   handling Lenkung
##   weight   Gewicht: weniger Schaden und Wegstoßen beim Rammen, aber träger
##   fuel     Spritverbrauch (kleiner = sparsamer)
##   model    Schlüssel in Visuals.CARS bzw. "shc_xx", optional mit Form "@suv" (Visuals.SHAPES)
##   klasse   Fahrzeugtyp für Garage und Shop (Limousine, SUV, Kleinwagen ...)

const UPGRADE_STEP := 0.02   # +2 % pro Upgrade-Stufe auf einen Wert
const UPGRADE_MAX := 5

const LIST := [
	{"id": "allround", "name": "Allrounder", "type": "auto", "acc": 1.00, "top": 1.00, "handling": 1.00, "weight": 1.00, "model": "shc_a01", "klasse": "Limousine", "color": "f5c518", "desc": "Kann alles ein bisschen.", "fuel": 1.00},
	{"id": "sprinter", "name": "Sprinter", "type": "auto", "acc": 1.12, "top": 0.96, "handling": 1.02, "weight": 0.95, "model": "konzept", "klasse": "Supersportwagen", "color": "e5482f", "desc": "Schnell vom Fleck, oben raus etwas kürzer.", "fuel": 1.00},
	{"id": "pfeil", "name": "Pfeil", "type": "auto", "acc": 0.92, "top": 1.06, "handling": 0.96, "weight": 1.00, "model": "shc_a08@flach", "klasse": "GT-Coupé", "color": "2f7de5", "desc": "Spitzentempo, braucht Anlauf und mehr Sprit.", "fuel": 1.05},
	{"id": "brocken", "name": "Brocken", "type": "auto", "acc": 0.95, "top": 1.00, "handling": 0.95, "weight": 1.25, "model": "shc_b01@suv", "klasse": "SUV", "color": "8a8f96", "desc": "Schweres SUV: steckt Rempler weg, lenkt träger.", "fuel": 1.02},
	{"id": "kurvenkuenstler", "name": "Kurvenkünstler", "type": "auto", "acc": 1.00, "top": 0.97, "handling": 1.12, "weight": 0.95, "model": "shc_b02@kompakt", "klasse": "Hot Hatch", "color": "2fbf71", "desc": "Wendiger Hot Hatch: lenkt am schärfsten, etwas weniger Spitze.", "fuel": 1.00},
	{"id": "sparfuchs", "name": "Sparfuchs", "type": "auto", "acc": 0.97, "top": 0.99, "handling": 1.00, "weight": 1.00, "model": "shc_a05@mini", "klasse": "Kleinwagen", "color": "19c3c9", "desc": "Kleiner Stadtflitzer: kommt länger mit einem Tank aus.", "fuel": 0.80},
	{"id": "blitzrad", "name": "Blitzrad", "type": "motorrad", "acc": 1.10, "top": 1.03, "handling": 1.05, "weight": 0.70, "model": "bike", "klasse": "Motorrad", "color": "ff8a1f", "desc": "Motorrad: flink und schnell, aber leicht und empfindlich.", "fuel": 0.90},
]


## Werte eines Fahrzeugs inkl. Upgrades, z. B. upgrades = {"acc": 2, "top": 1}
static func stats(index: int, upgrades: Dictionary = {}) -> Dictionary:
	var v: Dictionary = LIST[clampi(index, 0, LIST.size() - 1)].duplicate()
	for key in ["acc", "top", "handling", "weight"]:
		v[key] = v[key] * (1.0 + UPGRADE_STEP * clampi(upgrades.get(key, 0), 0, UPGRADE_MAX))
	v["fuel"] = v["fuel"] * (1.0 - UPGRADE_STEP * clampi(upgrades.get("fuel", 0), 0, UPGRADE_MAX))
	return v
