class_name WarPrizes
extends RefCounted
## Arms Pratap can carry: his own, and what he has taken from the commanders he
## beat. GAMEPLAY - FICTIONAL. Each of the taken ones gives something and asks
## something for it, so none is simply the best; what makes him stronger is Gear.
## Chosen on the campaign map.

## mesh: part of the model that shows it. line: a few words; tale: for ArmsPage.
## attack, defence, guard, stamina: points, see POINTS.
const ARMS := {
	"talwar": {"slot": "sword", "name": "The First Talwar", "line": "The sword he rode out with", "mesh": "_weapon_",
		"tale": "The first talwar he rode out with: a curved, single-edged blade, keen to the point and light in the turn. It favours nothing and fails at nothing."},
	"khan_tegha": {"slot": "sword", "name": "The Broad Tegha", "line": "Taken from Bahlol Khan at Haldighati", "mesh": "_tegha_",
		"tale": "Won from Bahlol Khan at Haldighati. A wide, heavy blade that bites deep, and is slow to come back between him and the next blow.",
		"attack": 3, "defence": -3, "from": "_weapon_", "ask": "Take up his sword"},
	"salar_shamshir": {"slot": "sword", "name": "The Crescent Shamshir", "line": "Taken from the Qafila-Salar in the hills", "mesh": "_shamshir_",
		"tale": "Won from the Qafila-Salar in the hills. Slender and deeply curved, it draws through a cut and never drags at the arm. What it spares in weight it lacks in force.",
		"attack": -3, "stamina": 6, "from": "_weapon_", "ask": "Take up his sword"},
	"khan_gurz": {"slot": "sword", "name": "The Flanged Gurz", "line": "Taken from Abdullah Khan at Kumbhalgarh", "mesh": "_gurz_",
		"tale": "Won from Abdullah Khan at Kumbhalgarh. A mace with an iron head, made to be felt through armour. Every swing has to be paid for in breath.",
		"attack": 4, "stamina": -6, "head": true, "from": "_weapon_", "ask": "Take up his mace"},
	"sardar_tabar": {"slot": "sword", "name": "The Long Tabar", "line": "Taken from the Harawal-Sardar at Chavand", "mesh": "_tabar_",
		"tale": "Won from the Harawal-Sardar at Chavand. An axe on a long shaft, the hardest hitter of them all. Whoever swings it leaves himself open.",
		"attack": 6, "defence": -6, "head": true, "from": "_weapon_", "ask": "Take up his axe"},
	"dhal": {"slot": "shield", "name": "The First Dhal", "line": "The shield he rode out with", "mesh": "_shield_",
		"tale": "The first dhal he rode out with: round, domed and bossed, close on the forearm. It covers him well and weighs on nothing else."},
	"kiladar_dhal": {"slot": "shield", "name": "The Gilded Dhal", "line": "Taken from the Kiladar of Dewair", "mesh": "_gilt_",
		"tale": "Won from the Kiladar of Dewair. Its deep gilded dome sheds the weight of a caught blow. It is a shield to stand behind, not to move with, and more gets past its rim.",
		"guard": 6, "defence": -3, "from": "_shield_", "ask": "Take up his shield"},
	"faujdar_dhal": {"slot": "shield", "name": "The Bright Steel Dhal", "line": "Taken from the Faujdar at Udaipur", "mesh": "_steel_",
		"tale": "Won from the Faujdar at Udaipur. Broad, polished steel between him and harm. The arm that carries it tires sooner.",
		"defence": 3, "stamina": -6, "from": "_shield_", "ask": "Take up his shield"},
}
## One point is one part in a hundred. [key, name, more of it, less of it]
const POINTS := [["attack", "Attack", "His cuts strike %d%% harder", "His cuts strike %d%% softer"],
	["defence", "Defence", "Blows hurt him %d%% less", "Blows hurt him %d%% more"],
	["guard", "Guard", "A caught blow costs %d%% less stamina", "A caught blow costs %d%% more stamina"],
	["stamina", "Stamina", "His cuts tire him %d%% less", "His cuts tire him %d%% more"]]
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


## What the arms he has in his hands do together, as one of Hero3D's factors.
static func factor(point: String, ids: Array) -> float:
	var n := 0
	for id in ids:
		n += int(ARMS[id].get(point, 0))
	return 1.0 + (n if point == "attack" else -n) / 100.0


static func signed(n: int) -> String:
	return "+%d" % n if n >= 0 else "\u2212%d" % -n


## "Attack +3   Defence -3", or that it is even in all things.
static func in_short(id: String) -> String:
	var out := PackedStringArray()
	for p in POINTS:
		if ARMS[id].has(p[0]):
			out.append("%s %s" % [p[1], signed(ARMS[id][p[0]])])
	return "Even in all things" if out.is_empty() else "   ".join(out)
