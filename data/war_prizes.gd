class_name WarPrizes
extends RefCounted
## Arms Pratap can carry: his own, and what he has taken from the commanders he
## beat. GAMEPLAY - FICTIONAL. Won in the chapters, never sold. The gains stay
## small (10-15%), because every duel must be winnable with his own sword and a
## fair fight with a better one. Chosen on the campaign map.

## mesh: part of the model that shows it. cut: his cuts, times this.
## tire: what each cut costs his stamina, times this.
## block: what a caught blow costs his stamina, times this.
## timing: how early a block still turns the blow aside (a parry), times this.
## far: how far his cuts reach, times this.
## shake: how much his cuts shake a commander's guard, times this.
const ARMS := {
	"talwar": {"slot": "sword", "name": "Pratap's talwar", "line": "The sword he rode out with", "mesh": "_weapon_"},
	"khan_tegha": {"slot": "sword", "name": "Bahlol Khan's tegha", "line": "Broad and heavy: cuts strike 12% harder", "mesh": "_tegha_",
		"cut": 1.12, "from": "_weapon_", "ask": "Take up his sword"},
	"salar_shamshir": {"slot": "sword", "name": "The Salar's shamshir", "line": "Light in the hand: cuts tire him 15% less", "mesh": "_shamshir_",
		"tire": 0.85, "from": "_weapon_", "ask": "Take up his sword"},
	"khan_gurz": {"slot": "sword", "name": "Abdullah Khan's gurz", "line": "Heavy head: breaks a guard 15% sooner", "mesh": "_gurz_",
		"shake": 1.15, "head": true, "from": "_weapon_", "ask": "Take up his mace"},
	"sardar_tabar": {"slot": "sword", "name": "The Sardar's tabar", "line": "An axe on a long shaft: cuts reach 12% farther", "mesh": "_tabar_",
		"far": 1.12, "head": true, "from": "_weapon_", "ask": "Take up his axe"},
	"dhal": {"slot": "shield", "name": "Pratap's dhal", "line": "The shield he rode out with", "mesh": "_shield_"},
	"kiladar_dhal": {"slot": "shield", "name": "The Kiladar's gilt dhal", "line": "Well made: blocks tire him 15% less", "mesh": "_gilt_",
		"block": 0.85, "from": "_shield_", "ask": "Take up his shield"},
	"faujdar_dhal": {"slot": "shield", "name": "The Faujdar's steel dhal", "line": "Broad and bright: 15% more time to turn a blow", "mesh": "_steel_",
		"timing": 1.15, "from": "_shield_", "ask": "Take up his shield"},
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
