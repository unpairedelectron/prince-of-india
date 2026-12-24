class_name Endless
extends RefCounted
## Endless Valour and the Daily Raid.
##
## Endless: rooms are generated one after another, each a little harder (tier
## rises every room), mixing crowds, traps, fights, wave arenas and a commander
## every fifth room. The run ends at the first defeat (falls only cost health).
## Daily Raid: the same seed, hero, place and twist for every player on a given
## date, so scores can be compared (leaderboards via Google Play Games).

const ROOMS := 30
const THEMES := ["mewar", "sahyadri", "jhansi", "assam", "aravalli_night", "pune_night", "gwalior", "jhansi_siege"]
const FACTION_FOR := {"mewar": "", "aravalli_night": "", "sahyadri": "bijapur", "pune_night": "mughal",
	"jhansi": "orchha", "jhansi_siege": "company", "gwalior": "company", "assam": "mughal_east"}

## id: [title, description]
const TWISTS := {
	"iron_brutes": ["Iron Brutes", "A mace-wielding brute guards every room."],
	"fire_festival": ["Fire Festival", "Twice the fire vents. Lure them in."],
	"glass_talwar": ["Glass Talwar", "You deal 50% more damage - and take 50% more."],
	"horde_night": ["Horde Night", "Twice as many levies in every crowd."],
	"arrow_rain": ["Arrow Rain", "Arrow volleys fall in every room."],
	"blade_dance": ["Blade Dance", "Swinging blades everywhere."],
}

static var mode := ""          ## "endless" or "raid"
static var level := {}         ## generated level dict (same shape as Campaigns.LEVELS entries)
static var twist := ""


static func _day() -> int:
	return int(Time.get_unix_time_from_datetime_string(Meta.today() + "T00:00:00") / 86400)


static func raid_hero() -> String:
	return Campaigns.HERO_ORDER[_day() % Campaigns.HERO_ORDER.size()]


static func raid_twist() -> String:
	var keys := TWISTS.keys()
	return keys[(_day() * 7 + 3) % keys.size()]


static func raid_theme() -> String:
	return THEMES[(_day() * 5 + 1) % THEMES.size()]


static func raid_title() -> String:
	return "%s - %s" % [TWISTS[raid_twist()][0], Campaigns.HEROES[raid_hero()].name]


static func raid_description() -> String:
	return TWISTS[raid_twist()][1] + "  Hero of the day: " + Campaigns.HEROES[raid_hero()].name + "."


static func start(m: String) -> void:
	mode = m
	var rng := RandomNumberGenerator.new()
	var th := ""
	if m == "raid":
		rng.seed = hash("ajeya-raid-" + Meta.today())
		Game.progress.hero = raid_hero()
		twist = raid_twist()
		th = raid_theme()
	else:
		rng.randomize()
		twist = ""
		th = THEMES[rng.randi() % THEMES.size()]
	level = generate(rng, th, twist)
	Game.progress.current_mission = m
	Game.progress.checkpoint = -1
	Game.save_game()
	Game.goto("res://scenes/environments/campaign/endless.tscn")


static func generate(rng: RandomNumberGenerator, th: String, tw: String) -> Dictionary:
	var segs: Array = [["hint", "Endless Valour: every room is harder. One defeat ends the run - falls only cost health."], ["run", 400], ["rings"], ["supply"]]
	for r in ROOMS:
		var d := r + 1
		segs.append(["obj", "Room %d" % d])
		var kinds := ["horde", "traps", "fight", "fight", "traps"]
		if d % 5 == 0:
			segs.append(["boss", {"name": "Commander of Room %d" % d, "hp": 220.0 + 70.0 * d,
				"adds": [["minion", 0.88], ["minion", 0.94]] if d < 15 else [["brute", 0.9], ["archer", 0.96]]}, 1000])
		elif d % 3 == 0:
			var waves := []
			for w in mini(1 + d / 4, 3):
				waves.append(_wave(rng, d))
			segs.append(["arena", waves, 1000])
		else:
			match kinds[rng.randi() % kinds.size()]:
				"horde":
					segs.append(["horde", (4 + d / 2) * (2 if tw == "horde_night" else 1), 900])
				"traps":
					segs.append_array(_traps(rng, d, tw))
				_:
					segs.append(["foes", _foes(rng, d), 900])
		if tw == "iron_brutes" and d % 5 != 0:
			segs.append(["foes", [["brute", 300]], 600])
		if tw == "arrow_rain":
			segs.append(["volley", 700, "arrows"])
		segs.append(["cp"])
		if d % 2 == 0:
			segs.append(["supply"])
		if d % 3 == 1:
			segs.append(["rings"])
	segs.append(["obj", "You have cleared every room!"])
	segs.append(["run", 500])
	return {"title": "Endless Valour" if mode != "raid" else "Daily Raid", "place": Meta.today() if mode == "raid" else "A test without end",
		"caption": "DAILY RAID  -  " + raid_title().to_upper() if mode == "raid" else "ENDLESS VALOUR",
		"theme": th, "faction": FACTION_FOR.get(th, ""), "tier": 1.0, "objective": "Room 1", "any_hero": true,
		"intro": [], "outro": [], "segments": segs}


static func _foes(rng: RandomNumberGenerator, d: int) -> Array:
	var pool := ["sword", "sword", "spear", "archer"]
	if d >= 3:
		pool += ["armoured", "minion", "minion"]
	if d >= 6:
		pool += ["brute", "musket"]
	var out := []
	for i in mini(2 + d / 3, 6):
		out.append([pool[rng.randi() % pool.size()], 220 + i * 120])
	return out


static func _wave(rng: RandomNumberGenerator, d: int) -> Array:
	var out := []
	for e in _foes(rng, d).slice(0, mini(2 + d / 5, 4)):
		out.append([e[0], rng.randf_range(0.5, 0.95)])
	return out


static func _traps(rng: RandomNumberGenerator, d: int, tw: String) -> Array:
	var opts := [["spikes", 2 + d / 6], ["fire", 2 + d / 6], ["pendulum", 1 + d / 8], ["darts", 1 + d / 8], ["crumble", 3], ["pillars", 3, 140], ["gap", 140]]
	var out := []
	for i in 2:
		var t: Array = opts[rng.randi() % opts.size()].duplicate()
		if tw == "fire_festival" and t[0] == "fire":
			t[1] *= 2
		if tw == "blade_dance":
			t = ["pendulum", 2]
		out.append(t)
		if t[0] in ["crumble", "pillars", "gap"]:
			out.append(["run", 240])
	return out


## Tier (difficulty) of a room.
static func room_tier(d: int) -> float:
	return minf(1.0 + 0.4 * (d - 1), 8.0)
