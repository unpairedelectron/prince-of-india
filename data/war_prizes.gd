class_name WarPrizes
extends RefCounted
## Arms Pratap can carry: his own, and what he has taken from the commanders he
## beat. GAMEPLAY - FICTIONAL. Chosen on the campaign map.
##
## The rules, and prizes_test holds them:
## - The First Talwar and the First Dhal are the measure: nought in everything.
## - No piece takes anything away. The next one of a kind is nowhere worse than
##   the one before it, and better in all.
## - What a player leans to he chooses himself: every piece taken brings two
##   steps of PRACTICE, to be put where he likes, and moved as often as he likes.
## - The spear and the bow keep up: they are as good as the best blade he has won.

## name: a name of its own, old words and invented for this game; means: what the
## word means; kind: what it is.
## mesh: part of the model that shows it. line: a few words; tale: for ArmsPage.
## attack, force, defence, guard, stamina: points, see POINTS.
const ARMS := {
	"talwar": {"slot": "sword", "name": "Sangini", "kind": "The First Talwar", "means": "the companion", "line": "The sword he rode out with", "mesh": "_weapon_",
		"tale": "The first talwar he rode out with: a curved, single-edged blade, keen to the point and light in the turn. Every other blade is measured against it."},
	"khan_tegha": {"slot": "sword", "name": "Toofan", "kind": "The Broad Tegha", "means": "the storm", "line": "Taken from Bahlol Khan at Haldighati", "mesh": "_tegha_",
		"tale": "Won from Bahlol Khan at Haldighati. A wide blade with its weight far forward: it bites deeper than the first talwar, and is felt through a raised guard.",
		"attack": 4, "force": 6, "from": "_weapon_", "ask": "Take up his sword"},
	"salar_shamshir": {"slot": "sword", "name": "Naagin", "kind": "The Crescent Shamshir", "means": "the serpent", "line": "Taken from the Qafila-Salar in the hills", "mesh": "_shamshir_",
		"tale": "Won from the Qafila-Salar in the hills. Slender and deeply curved, it draws through a cut and hardly pulls at the arm. With this one he can fight long.",
		"attack": 5, "force": 6, "stamina": 8, "from": "_weapon_", "ask": "Take up his sword"},
	"khan_gurz": {"slot": "sword", "name": "Vajraghat", "kind": "The Flanged Gurz", "means": "the thunderstroke", "line": "Taken from Abdullah Khan at Kumbhalgarh", "mesh": "_gurz_",
		"tale": "Won from Abdullah Khan at Kumbhalgarh. A mace with a flanged iron head, made to be felt through armour. No guard stands up to it for long.",
		"attack": 8, "force": 16, "stamina": 8, "head": true, "from": "_weapon_", "ask": "Take up his mace"},
	"sardar_tabar": {"slot": "sword", "name": "Pralay", "kind": "The Long Tabar", "means": "the end of all things", "line": "Taken from the Harawal-Sardar at Chavand", "mesh": "_tabar_",
		"tale": "Won from the Harawal-Sardar at Chavand. An axe on a long shaft that swings with its own weight. The hardest hitter of them all.",
		"attack": 12, "force": 18, "stamina": 10, "head": true, "from": "_weapon_", "ask": "Take up his axe"},
	"dhal": {"slot": "shield", "name": "Prahari", "kind": "The First Dhal", "means": "the sentinel", "line": "The shield he rode out with", "mesh": "_shield_",
		"tale": "The first dhal he rode out with: round, domed and bossed, close on the forearm. Every other shield is measured against it."},
	"kiladar_dhal": {"slot": "shield", "name": "Suryamukh", "kind": "The Gilded Dhal", "means": "the face of the sun", "line": "Taken from the Kiladar of Dewair", "mesh": "_gilt_",
		"tale": "Won from the Kiladar of Dewair. A blow slides off its deep gilded dome, so that he can stand behind it longer.",
		"defence": 2, "guard": 10, "from": "_shield_", "ask": "Take up his shield"},
	"faujdar_dhal": {"slot": "shield", "name": "Abhedya", "kind": "The Bright Steel Dhal", "means": "that which nothing pierces", "line": "Taken from the Faujdar at Udaipur", "mesh": "_steel_",
		"tale": "Won from the Faujdar at Udaipur. Broad, polished steel between him and harm, and so well hung that the arm behind it stays fresh.",
		"defence": 6, "guard": 12, "stamina": 5, "from": "_shield_", "ask": "Take up his shield"},
}
## For both hands. Their points come on top of those of the best blade he has won.
const LONG := {
	"bhala": {"slot": "long", "name": "Bijli", "kind": "The Bhala", "means": "lightning", "line": "The long spear", "attack": 4, "stamina": 6,
		"tale": "The long spear. He reaches a man before that man reaches him, and at its full length it is strongest. Close in, it is weaker than a sword."},
	"bow": {"slot": "long", "name": "Baaz", "kind": "The Bow", "means": "the falcon", "line": "Ten arrows for a fight", "attack": 4, "force": 6,
		"tale": "Ten arrows for a fight, and no more. Keep them for the moment when his guard is down: then they go deepest."},
}
## One point is one part in a hundred. [key, name, what it does]
const POINTS := [["attack", "Attack", "His blows strike %d%% harder"],
	["force", "Force", "His blows wear a commander's guard down %d%% more"],
	["defence", "Defence", "Blows hurt him %d%% less"],
	["guard", "Guard", "A caught blow costs %d%% less stamina"],
	["stamina", "Stamina", "His blows tire him %d%% less"]]
## What one step of practice is worth in each.
const STEP := {"attack": 1, "force": 2, "defence": 1, "guard": 2, "stamina": 2}
const STEPS_EACH := 2            ## steps that a piece taken brings
const STEPS_MOST := 6            ## in one thing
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


## "Toofan, the Broad Tegha"
static func full_name(id: String) -> String:
	var k: String = about(id).kind
	return "%s, %s" % [about(id).name, k.left(1).to_lower() + k.substr(1)]


static func about(id: String) -> Dictionary:
	return LONG[id] if LONG.has(id) else ARMS[id]


## The points of one piece. The spear and the bow are kept as good as the best
## blade he has won, whichever he carries.
static func points(id: String, point: String) -> int:
	var n := int(about(id).get(point, 0))
	if LONG.has(id):
		var best := 0
		for s in in_slot("sword"):
			best = maxi(best, int(ARMS[s].get(point, 0)))
		n += best
	return n


## What the arms he has in his hands and his practice do together, as one of
## Hero3D's factors.
static func factor(point: String, ids: Array) -> float:
	var n: int = practised(point) * STEP[point]
	for id in ids:
		n += points(id, point)
	return 1.0 + (n if point in ["attack", "force"] else -n) / 100.0


# ------------------------------------------------------------------ practice

## All the steps he has: two for every piece taken.
static func steps() -> int:
	return ARMS.keys().filter(func(id): return not id in OWN.values() and owned(id)).size() * STEPS_EACH


## How many of them are in one thing. What a save says is never taken for more
## than he can have.
static func practised(point: String) -> int:
	var all: Dictionary = Game.progress.get("practice", {})
	var left := steps()
	for p in POINTS:
		var had: Variant = all.get(p[0], 0)
		var n := clampi(int(had) if had is int or had is float else 0, 0, mini(STEPS_MOST, left))
		if p[0] == point:
			return n
		left -= n
	return 0


static func steps_left() -> int:
	var n := steps()
	for p in POINTS:
		n -= practised(p[0])
	return n


## One step more or less in one thing. On disk at once.
static func practise(point: String, by: int) -> bool:
	var n := practised(point) + by
	if n < 0 or n > STEPS_MOST or (by > 0 and steps_left() < by):
		return false
	var all := {}
	for p in POINTS:
		all[p[0]] = practised(p[0])
	all[point] = n
	Game.progress["practice"] = all
	Game.save_game()
	return true


## "Attack +5   Stamina +8", or that it is the first of its kind.
static func in_short(id: String) -> String:
	var out := PackedStringArray()
	for p in POINTS:
		var n := points(id, p[0])
		if n > 0:
			out.append("%s +%d" % [p[1], n])
	return "The one he began with" if out.is_empty() else "   ".join(out)
