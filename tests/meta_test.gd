extends "res://tests/bot_base.gd"
## Retention systems: login streak, daily quests, achievements, mastery,
## Endless Valour and the Daily Raid.


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.reset_progress()
	Game.settings.touch_controls = "off"
	# --- login streak across days
	OS.set_environment("AJEYA_DATE", "2027-01-01")
	check("Day 1: reward waiting", Meta.check_in() and Meta.streak_day() == 1)
	var c0 := int(Game.progress.coins)
	check("Day 1 reward = 60 Mohur", Meta.claim_login() == 60 and int(Game.progress.coins) == c0 + 60)
	check("Cannot claim twice in a day", Meta.claim_login() == 0)
	OS.set_environment("AJEYA_DATE", "2027-01-02")
	Meta.check_in()
	check("Next day: streak 2", Meta.streak_day() == 2, str(Meta.streak_day()))
	OS.set_environment("AJEYA_DATE", "2027-01-04")
	Meta.check_in()
	check("Missed a day: streak restarts at 1", Meta.streak_day() == 1, str(Meta.streak_day()))
	# --- daily quests
	var q1: Array = Meta.quests().map(func(q): return q.id)
	Meta._ensure().quests = {}
	var q2: Array = Meta.quests().map(func(q): return q.id)
	check("Three quests, same for everyone on a date", q1.size() == 3 and q1 == q2, str(q1))
	var stats: Array = q1.map(func(id): return Meta.QUEST_POOL[id][1])
	check("Quests use three different goals", stats[0] != stats[1] and stats[1] != stats[2] and stats[0] != stats[2])
	OS.set_environment("AJEYA_DATE", "2027-01-05")
	check("New day, new quests", Meta.quests().map(func(q): return q.id) != q1)
	var q: Dictionary = Meta.quests()[0]
	var info: Array = Meta.quest_info(q)
	var done := [false]
	Meta.quest_completed.connect(func(_q): done[0] = true)
	if info[1] in ["best_combo", "endless_room", "stars_total"]:
		Meta._set_stat_max(info[1], info[2])
	else:
		Meta.add_stat(info[1], info[2])
	check("Quest completes from gameplay stats", Meta.quest_done(q) and done[0], "%s %d/%d" % [q.id, q.progress, info[2]])
	var c1 := int(Game.progress.coins)
	check("Claiming a quest pays Mohur", Meta.claim_quest(q) == info[3] and int(Game.progress.coins) == c1 + info[3])
	# --- achievements
	var got := [""]
	Meta.achievement_unlocked.connect(func(id, _t): got[0] = id)
	Meta.on_defeat("sword", true, false)
	check("First defeat unlocks 'First Blood'", "first_blood" in Meta._ensure().achievements, got[0])
	Meta.on_defeat("sword", false, true)
	check("Trap defeats are counted", Meta.stat("trap_kill") >= 1)
	# --- mastery
	Game.progress.hero = "pratap"
	var lv := [0]
	Meta.mastery_level_up.connect(func(_h, l): lv[0] = l)
	Meta.gain_xp(800)
	check("Mastery levels up with XP", Meta.mastery_level("pratap") >= 3 and lv[0] >= 2, "level %d" % Meta.mastery_level("pratap"))
	check("Mastery gives a health bonus", Meta.mastery_bonus("pratap").health > 1.0)
	# --- Endless
	Game.progress.missions_completed = ["gogunda", "shivaji_1", "lakshmibai_1"]
	var r1 := RandomNumberGenerator.new()
	r1.seed = 42
	var r2 := RandomNumberGenerator.new()
	r2.seed = 42
	check("Raid generation is deterministic", str(Endless.generate(r1, "mewar", "horde_night").segments) == str(Endless.generate(r2, "mewar", "horde_night").segments))
	Endless.mode = "endless"
	var gr := RandomNumberGenerator.new()
	gr.seed = 7
	Endless.level = Endless.generate(gr, "sahyadri", "")
	Endless.twist = ""
	Game.progress.current_mission = "endless"
	Game.progress.checkpoint = -1
	load_mission("res://scenes/environments/campaign/endless.tscn")
	await wait(2.6)
	var m: MissionEndless = mission
	check("Endless builds 30 rooms", m._room_x.size() == Endless.ROOMS, str(m._room_x.size()))
	var early := 0.0
	var late := 0.0
	for s in m.field_enemies:
		if is_instance_valid(s) and s.archetype == "sword":
			var room: int = m._room_at(s.global_position.x)
			if room <= 2 and early == 0.0:
				early = s.max_health
			elif room >= 8 and late == 0.0:
				late = s.max_health
	check("Later rooms have tougher soldiers", late > early and early > 0.0, "%.0f vs %.0f" % [early, late])
	p.global_position = Vector2(m._room_x[3] + 40, p.global_position.y - 4)
	await wait(1.0)
	check("Entering a room advances the counter", m.room >= 4, str(m.room))
	p.health.damage(9999.0)
	await wait(3.0)
	check("Defeat ends the run", m._over)
	check("Best room recorded", Meta._ensure().best_endless >= 4, str(Meta._ensure().best_endless))
	get_tree().paused = false
	OS.unset_environment("AJEYA_DATE")
	report()
