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

const UPGRADE_STEP := 0.02   # +2 % pro Upgrade-Stufe auf einen Wert
const UPGRADE_MAX := 5

const LIST := [
	{"id": "allround", "name": "Allrounder", "type": "auto", "acc": 1.00, "top": 1.00, "handling": 1.00, "weight": 1.00, "fuel": 1.00},
	{"id": "sprinter", "name": "Sprinter", "type": "auto", "acc": 1.12, "top": 0.96, "handling": 1.02, "weight": 0.95, "fuel": 1.00},
	{"id": "pfeil", "name": "Pfeil", "type": "auto", "acc": 0.92, "top": 1.06, "handling": 0.96, "weight": 1.00, "fuel": 1.05},
	{"id": "brocken", "name": "Brocken", "type": "auto", "acc": 0.95, "top": 1.00, "handling": 0.95, "weight": 1.25, "fuel": 1.02},
	{"id": "kurvenkuenstler", "name": "Kurvenkünstler", "type": "auto", "acc": 1.00, "top": 0.97, "handling": 1.12, "weight": 0.95, "fuel": 1.00},
	{"id": "sparfuchs", "name": "Sparfuchs", "type": "auto", "acc": 0.97, "top": 0.99, "handling": 1.00, "weight": 1.00, "fuel": 0.80},
	{"id": "blitzrad", "name": "Blitzrad", "type": "motorrad", "acc": 1.10, "top": 1.03, "handling": 1.05, "weight": 0.70, "fuel": 0.90},
]


## Werte eines Fahrzeugs inkl. Upgrades, z. B. upgrades = {"acc": 2, "top": 1}
static func stats(index: int, upgrades: Dictionary = {}) -> Dictionary:
	var v: Dictionary = LIST[clampi(index, 0, LIST.size() - 1)].duplicate()
	for key in ["acc", "top", "handling", "weight"]:
		v[key] = v[key] * (1.0 + UPGRADE_STEP * clampi(upgrades.get(key, 0), 0, UPGRADE_MAX))
	v["fuel"] = v["fuel"] * (1.0 - UPGRADE_STEP * clampi(upgrades.get("fuel", 0), 0, UPGRADE_MAX))
	return v
