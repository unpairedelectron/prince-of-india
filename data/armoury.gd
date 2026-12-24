class_name Armoury
extends RefCounted
## Weapons for every hero. Earned weapons cost Mohur coins (won in battle);
## premium weapons are in-app purchases (see scripts/managers/store.gd and
## documentation/PLAY_STORE.md for the product ids to create in Play Console).
##
## Balance rule: every level is tuned to be finished with the starting Talwar.
## The best earned weapon (Khanda / Katar) is within ~10% of the premium ones,
## so paying is a shortcut and a style choice, never a requirement.
##
## Stats: damage (x light and heavy damage), reach (x hitbox length), speed
## (x attack speed), crit (chance of a double-damage blow), burn (seconds of
## burning per hit), coins (x Mohur earned).

const ORDER := ["talwar", "pata", "khanda", "katar", "urumi", "agni_khanda", "suvarna_talwar"]

const WEAPONS := {
	"talwar": {"name": "Talwar", "kind": "free", "price": 0,
		"desc": "The curved sword of the subcontinent. Balanced and dependable.",
		"damage": 1.0, "reach": 1.0, "speed": 1.0, "crit": 0.0, "burn": 0.0, "coins": 1.0,
		"blade": Color("d9dde2"), "hilt": Color("c9a14a")},
	"pata": {"name": "Pata", "kind": "coins", "price": 900,
		"desc": "Gauntlet-sword. A longer blade: strike from further away.",
		"damage": 1.05, "reach": 1.3, "speed": 0.95, "crit": 0.0, "burn": 0.0, "coins": 1.0,
		"blade": Color("e4e8ec"), "hilt": Color("8a8f96")},
	"khanda": {"name": "Khanda", "kind": "coins", "price": 1600,
		"desc": "Broad, straight double-edged sword. Heavy blows that break guards.",
		"damage": 1.25, "reach": 1.05, "speed": 0.9, "crit": 0.0, "burn": 0.0, "coins": 1.0,
		"blade": Color("cfd4da"), "hilt": Color("a8784a")},
	"katar": {"name": "Katar", "kind": "coins", "price": 2400,
		"desc": "Punch-dagger. Very fast, and one blow in five lands double.",
		"damage": 0.9, "reach": 0.8, "speed": 1.3, "crit": 0.2, "burn": 0.0, "coins": 1.0,
		"blade": Color("e8ecf0"), "hilt": Color("c9a14a")},
	"urumi": {"name": "Urumi", "kind": "premium", "product": "weapon_urumi", "price_hint": "INR 149",
		"desc": "The flexible whip-sword of Kerala. Huge reach: one sweep strikes a whole crowd.",
		"damage": 1.15, "reach": 1.7, "speed": 1.0, "crit": 0.0, "burn": 0.0, "coins": 1.0,
		"blade": Color("f0f4f8"), "hilt": Color("b3392b")},
	"agni_khanda": {"name": "Agni Khanda", "kind": "premium", "product": "weapon_agni_khanda", "price_hint": "INR 199",
		"desc": "A khanda forged in fire. Every blow sets the enemy burning.",
		"damage": 1.3, "reach": 1.05, "speed": 0.95, "crit": 0.0, "burn": 2.0, "coins": 1.0,
		"blade": Color("ff9a3a"), "hilt": Color("5a1a12")},
	"suvarna_talwar": {"name": "Suvarna Talwar", "kind": "premium", "product": "weapon_suvarna_talwar", "price_hint": "INR 249",
		"desc": "The golden talwar. Faster, harder - and every defeat yields half again as many Mohur.",
		"damage": 1.25, "reach": 1.1, "speed": 1.15, "crit": 0.1, "burn": 0.0, "coins": 1.5,
		"blade": Color("f0c040"), "hilt": Color("7a5a1a")},
}

## One purchase that unlocks all three premium weapons.
const BUNDLE_PRODUCT := "armoury_bundle"
const BUNDLE_HINT := "INR 399"


static func get_weapon(id: String) -> Dictionary:
	return WEAPONS.get(id, WEAPONS.talwar)


static func premium_ids() -> Array:
	return ORDER.filter(func(w): return WEAPONS[w].kind == "premium")
