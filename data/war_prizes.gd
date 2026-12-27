class_name WarPrizes
extends RefCounted
## Arms Pratap can carry: his own, and what he has taken from the commanders he
## beat. GAMEPLAY - FICTIONAL. They change what is seen in his hands and nothing
## else: what makes him stronger is Gear. Chosen on the campaign map.

## mesh: part of the model that shows it.
const ARMS := {
	"talwar": {"slot": "sword", "name": "His talwar", "line": "The sword he rode out with", "mesh": "_weapon_"},
	"khan_tegha": {"slot": "sword", "name": "The broad tegha", "line": "A look: broad and heavy", "mesh": "_tegha_",
		"from": "_weapon_", "ask": "Take up his sword"},
	"salar_shamshir": {"slot": "sword", "name": "The curved shamshir", "line": "A look: slim, deeply curved", "mesh": "_shamshir_",
		"from": "_weapon_", "ask": "Take up his sword"},
	"khan_gurz": {"slot": "sword", "name": "The flanged gurz", "line": "A look: a mace", "mesh": "_gurz_",
		"head": true, "from": "_weapon_", "ask": "Take up his mace"},
	"sardar_tabar": {"slot": "sword", "name": "The long tabar", "line": "A look: an axe on a long shaft", "mesh": "_tabar_",
		"head": true, "from": "_weapon_", "ask": "Take up his axe"},
	"dhal": {"slot": "shield", "name": "His dhal", "line": "The shield he rode out with", "mesh": "_shield_"},
	"kiladar_dhal": {"slot": "shield", "name": "The gilt dhal", "line": "A look: gilded", "mesh": "_gilt_",
		"from": "_shield_", "ask": "Take up his shield"},
	"faujdar_dhal": {"slot": "shield", "name": "The steel dhal", "line": "A look: broad and bright", "mesh": "_steel_",
		"from": "_shield_", "ask": "Take up his shield"},
}
const OWN := {"sword": "talwar", "shield": "dhal"}


static func owned(id: String) -> bool:
	return id in OWN.values() or id in Game.progress.get("arms_won", [])


static func any_won() -> bool:
	return not (Game.progress.get("arms_won", []) as Array).is_empty()


## Everything he has for one hand, his own first.
static func in_slot(slot: String) -> Array:
	return ARMS.keys().filter(func(id): return ARMS[id].slot == slot and owned(id))


static func carried(slot: String) -> String:
	var id := String(Game.progress.get(slot, ""))
	return id if ARMS.has(id) and ARMS[id].slot == slot and owned(id) else OWN[slot]


static func carry(id: String) -> void:
	if owned(id):
		Game.progress[ARMS[id].slot] = id
		Game.save_game()


## He takes it up, and it is in his hand from now on.
static func win(id: String) -> void:
	if not owned(id):
		Game.progress.arms_won.append(id)
	carry(id)


static func picture(id: String) -> Texture2D:
	return load("res://assets/ui/arms/%s.webp" % id)
