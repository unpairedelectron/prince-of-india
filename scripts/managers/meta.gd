extends Node
## Meta progression - the reasons to come back tomorrow. Autoloaded as "Meta".
##   - Daily login streak (7-day reward calendar; missing a day restarts it)
##   - Three daily quests, chosen by date (same for everyone on a given day)
##   - Achievements (mirrored to Google Play Games when that is connected)
##   - Hero mastery: XP from battle raises a level (1-10) with small permanent bonuses
## Everything is stored in Game.progress["meta"] on the device.
##
## Fair-play rules kept here on purpose: rewards are earnable by playing, nothing
## is sold for real money here, and a missed day only restarts the calendar.

signal quest_progress(quest: Dictionary)
signal quest_completed(quest: Dictionary)
signal achievement_unlocked(id: String, title: String)
signal mastery_level_up(hero: String, level: int)
signal changed

const LOGIN_REWARDS := [60, 80, 100, 150, 200, 250, 500]   # Mohur for streak days 1..7 (day 7 repeats)

## id: [description, stat, goal, reward]
const QUEST_POOL := {
	"defeat_40": ["Defeat 40 enemies", "defeat", 40, 120],
	"defeat_80": ["Defeat 80 enemies", "defeat", 80, 200],
	"minions_30": ["Cut down 30 levies", "defeat_minion", 30, 100],
	"brutes_3": ["Defeat 3 brutes", "defeat_brute", 3, 150],
	"takedowns_8": ["Perform 8 takedowns", "takedown", 8, 140],
	"specials_4": ["Use your special move 4 times", "special", 4, 120],
	"parries_10": ["Parry 10 attacks", "parry", 10, 150],
	"traps_5": ["Lure 5 enemies into traps", "trap_kill", 5, 160],
	"chakram_12": ["Hit 12 enemies with the chakram", "chakram_hit", 12, 110],
	"plunge_6": ["Land 6 plunge attacks", "plunge", 6, 110],
	"levels_2": ["Finish 2 levels", "level", 2, 150],
	"stars3_1": ["Earn 3 stars on any level", "three_stars", 1, 180],
	"combo_15": ["Reach a 15-hit combo", "best_combo", 15, 150],
	"endless_5": ["Reach room 5 in Endless", "endless_room", 5, 170],
	"raid_1": ["Play today's Daily Raid", "daily_raid", 1, 120],
	"mohur_300": ["Earn 300 Mohur in battle", "mohur", 300, 120],
}
const ALL_QUESTS_BONUS := 200

## id: [title, description, stat, goal, reward]
const ACHIEVEMENTS := {
	"first_blood": ["First Blood", "Defeat your first enemy", "defeat", 1, 20],
	"hundred": ["A Hundred Foes", "Defeat 100 enemies", "defeat", 100, 100],
	"thousand": ["Army of One", "Defeat 1,000 enemies", "defeat", 1000, 500],
	"executioner": ["No Mercy for Tyranny", "Perform 50 takedowns", "takedown", 50, 200],
	"veer": ["Valour Unleashed", "Use special moves 25 times", "special", 25, 150],
	"trapper": ["The Land Fights Back", "Defeat 25 enemies with traps", "trap_kill", 25, 200],
	"wall": ["Unbreakable Guard", "Parry 100 attacks", "parry", 100, 250],
	"chakra": ["Sudarshan's Student", "Hit 100 enemies with the chakram", "chakram_hit", 100, 200],
	"giant_slayer": ["Giant Slayer", "Defeat 25 brutes", "defeat_brute", 25, 250],
	"commanders": ["Breaker of Commanders", "Defeat 9 bosses", "defeat_champion", 9, 300],
	"combo_30": ["Storm of Steel", "Reach a 30-hit combo", "best_combo", 30, 200],
	"legend_pratap": ["The Lion of Mewar", "Finish Maharana Pratap's story", "hero_done_pratap", 1, 400],
	"legend_shivaji": ["Swarajya", "Finish Chhatrapati Shivaji Maharaj's story", "hero_done_shivaji", 1, 400],
	"legend_lakshmibai": ["Jhansi Will Not Fall", "Finish Rani Lakshmibai's story", "hero_done_lakshmibai", 1, 400],
	"legend_lachit": ["Saraighat", "Finish Lachit Borphukan's story", "hero_done_lachit", 1, 400],
	"ajeya": ["Ajeya - Unconquered", "Win the Gauntlet of Legends", "gauntlet", 1, 1000],
	"stars_30": ["Rising Star", "Earn 30 stars", "stars_total", 30, 200],
	"stars_all": ["Chronicler", "Earn all 87 stars", "stars_total", 87, 1500],
	"streak_7": ["Devotion", "Log in 7 days in a row", "streak", 7, 300],
	"quests_30": ["Dutiful", "Complete 30 daily quests", "quests_done", 30, 300],
	"endless_10": ["Endless Valour", "Reach room 10 in Endless", "endless_room", 10, 300],
	"armoury": ["Master of Arms", "Own 4 weapons", "weapons_owned", 4, 200],
	"mastery_10": ["Living Legend", "Raise a hero to mastery level 10", "mastery_max", 10, 500],
}

## Mastery: XP per level grows; each level gives +4% health, +3% damage, +5% Veer gain.
const MASTERY_MAX := 10
const XP_PER_LEVEL := [0, 300, 700, 1200, 1800, 2600, 3500, 4600, 5900, 7400]

var _session_best_combo := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure()


func _ensure() -> Dictionary:
	if not Game.progress.has("meta") or typeof(Game.progress.meta) != TYPE_DICTIONARY:
		Game.progress["meta"] = {}
	var m: Dictionary = Game.progress.meta
	for k in ["stats", "mastery", "quests"]:
		if typeof(m.get(k)) != TYPE_DICTIONARY:
			m[k] = {}
	if typeof(m.get("achievements")) != TYPE_ARRAY:
		m["achievements"] = []
	for k in ["streak", "best_endless", "best_raid"]:
		m[k] = int(m.get(k, 0))
	for k in ["last_login", "claimed_login", "raid_date"]:
		m[k] = str(m.get(k, ""))
	return m


func today() -> String:
	if OS.has_environment("AJEYA_DATE"):   # tests can pin the date
		return OS.get_environment("AJEYA_DATE")
	return Time.get_date_string_from_system()


static func _day_number(date: String) -> int:
	var d := Time.get_unix_time_from_datetime_string(date + "T00:00:00")
	return int(d / 86400)


# ------------------------------------------------------------------ login streak

## Call when the main menu opens. Updates the streak; returns true if today's
## reward is waiting to be claimed.
func check_in() -> bool:
	var m := _ensure()
	var t := today()
	if m.last_login != t:
		var gap := _day_number(t) - _day_number(m.last_login) if m.last_login != "" else 99
		m.streak = m.streak + 1 if gap == 1 else 1
		m.last_login = t
		_set_stat_max("streak", m.streak)
		Game.save_game()
	_refresh_quests()
	return m.claimed_login != t


func streak_day() -> int:
	return int(_ensure().streak)


## Reward for a streak day (1-based); day 7 and beyond pay the day-7 amount.
func login_reward(day: int) -> int:
	return LOGIN_REWARDS[clampi(day, 1, LOGIN_REWARDS.size()) - 1]


func claim_login() -> int:
	var m := _ensure()
	if m.claimed_login == today():
		return 0
	var r := login_reward(m.streak)
	m.claimed_login = today()
	Game.progress.coins = int(Game.progress.coins) + r
	Game.save_game()
	changed.emit()
	return r


# ------------------------------------------------------------------ daily quests

func _refresh_quests() -> void:
	var m := _ensure()
	var q: Dictionary = m.quests
	if q.get("date", "") == today():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("ajeya-quests-" + today())
	var ids := QUEST_POOL.keys()
	var picked := []
	while picked.size() < 3:
		var id: String = ids[rng.randi() % ids.size()]
		var stat: String = QUEST_POOL[id][1]
		if id in picked or picked.any(func(p): return QUEST_POOL[p][1] == stat):
			continue
		picked.append(id)
	m.quests = {"date": today(), "bonus_claimed": false, "list": picked.map(func(id): return {"id": id, "progress": 0, "claimed": false})}
	Game.save_game()


func quests() -> Array:
	_refresh_quests()
	return _ensure().quests.list


func quest_info(q: Dictionary) -> Array:
	return QUEST_POOL[q.id]


func quest_done(q: Dictionary) -> bool:
	return int(q.progress) >= int(QUEST_POOL[q.id][2])


func claim_quest(q: Dictionary) -> int:
	if q.claimed or not quest_done(q):
		return 0
	q.claimed = true
	var r: int = QUEST_POOL[q.id][3]
	Game.progress.coins = int(Game.progress.coins) + r
	add_stat("quests_done", 1)
	Game.save_game()
	changed.emit()
	return r


func all_quests_claimed() -> bool:
	return quests().all(func(q): return q.claimed)


func claim_bonus() -> int:
	var m := _ensure()
	if not all_quests_claimed() or m.quests.get("bonus_claimed", false):
		return 0
	m.quests.bonus_claimed = true
	Game.progress.coins = int(Game.progress.coins) + ALL_QUESTS_BONUS
	Game.save_game()
	changed.emit()
	return ALL_QUESTS_BONUS


func unclaimed_count() -> int:
	var n := 0
	for q in quests():
		if quest_done(q) and not q.claimed:
			n += 1
	if _ensure().claimed_login != today():
		n += 1
	return n


# ------------------------------------------------------------------ stats & events

func stat(key: String) -> int:
	return int(_ensure().stats.get(key, 0))


func add_stat(key: String, n := 1) -> void:
	var s: Dictionary = _ensure().stats
	s[key] = int(s.get(key, 0)) + n
	_advance_quests(key, n, false)
	_check_achievements(key)


func _set_stat_max(key: String, v: int) -> void:
	var s: Dictionary = _ensure().stats
	if v > int(s.get(key, 0)):
		s[key] = v
	_advance_quests(key, v, true)
	_check_achievements(key)


func _advance_quests(key: String, n: int, is_max: bool) -> void:
	for q in quests():
		var info: Array = QUEST_POOL[q.id]
		if info[1] != key or q.claimed or quest_done(q):
			continue
		q.progress = maxi(int(q.progress), n) if is_max else int(q.progress) + n
		q.progress = mini(int(q.progress), int(info[2]))
		quest_progress.emit(q)
		if quest_done(q):
			quest_completed.emit(q)


func _check_achievements(key: String) -> void:
	var m := _ensure()
	for id in ACHIEVEMENTS:
		var a: Array = ACHIEVEMENTS[id]
		if a[2] != key or id in m.achievements:
			continue
		if stat(key) >= int(a[3]):
			m.achievements.append(id)
			Game.progress.coins = int(Game.progress.coins) + int(a[4])
			achievement_unlocked.emit(id, a[0])
			if has_node("/root/PlayGames"):
				get_node("/root/PlayGames").unlock(id)
	Game.save_game.call_deferred()


## --- game events (called from gameplay code)

func on_defeat(archetype: String, by_player: bool, by_trap: bool) -> void:
	if not (by_player or by_trap):
		return
	add_stat("defeat")
	if archetype in ["minion", "brute", "champion"]:
		add_stat("defeat_" + archetype)
	if by_trap:
		add_stat("trap_kill")
	gain_xp({"minion": 4, "brute": 40, "champion": 150}.get(archetype, 12))


func on_combo(n: int) -> void:
	if n > _session_best_combo:
		_session_best_combo = n
	_set_stat_max("best_combo", n)


func on_level_complete(level_id: String, stars: int, hero_done: bool) -> void:
	add_stat("level")
	if stars >= 3:
		add_stat("three_stars")
	var total := 0
	for l in Game.progress.stars:
		total += int(Game.progress.stars[l])
	_set_stat_max("stars_total", total)
	var hero := Campaigns.hero_for(level_id)
	if Campaigns.LEVELS.get(level_id, {}).get("any_hero", false):
		_set_stat_max("gauntlet", 1)
	elif hero_done and hero != "":
		_set_stat_max("hero_done_" + hero, 1)
	gain_xp(150 + 60 * stars)


func on_weapons_changed() -> void:
	_set_stat_max("weapons_owned", Game.progress.owned_weapons.size())


# ------------------------------------------------------------------ mastery

func mastery_xp(hero: String) -> int:
	return int(_ensure().mastery.get(hero, 0))


func mastery_level(hero: String) -> int:
	var xp := mastery_xp(hero)
	var lvl := 1
	for i in range(1, MASTERY_MAX):
		if xp >= XP_PER_LEVEL[i]:
			lvl = i + 1
	return lvl


## 0..1 progress to the next level (1 at max).
func mastery_progress(hero: String) -> float:
	var lvl := mastery_level(hero)
	if lvl >= MASTERY_MAX:
		return 1.0
	var a: int = XP_PER_LEVEL[lvl - 1]
	var b: int = XP_PER_LEVEL[lvl]
	return clampf(float(mastery_xp(hero) - a) / float(b - a), 0.0, 1.0)


func mastery_bonus(hero: String) -> Dictionary:
	var k := mastery_level(hero) - 1
	return {"health": 1.0 + 0.04 * k, "damage": 1.0 + 0.03 * k, "veer": 1.0 + 0.05 * k}


func gain_xp(n: int) -> void:
	var hero: String = Game.progress.get("hero", "")
	if hero == "" or not Campaigns.HEROES.has(hero):
		return
	var before := mastery_level(hero)
	var mm: Dictionary = _ensure().mastery
	mm[hero] = mastery_xp(hero) + n
	var after := mastery_level(hero)
	if after > before:
		mastery_level_up.emit(hero, after)
		_set_stat_max("mastery_max", after)
