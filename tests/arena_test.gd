extends Node
## The arena as a player meets it: from the map to the end of a duel, and the
## same picture over a line with another phone at its other end.

var ok := 0
var fails := 0
const C := preload("res://scripts/arena/duel_core.gd")


func check(what: String, yes: bool, note := "") -> void:
	if yes:
		ok += 1
	else:
		fails += 1
		print("FAIL ", what, "  ", note)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _thumb(p: int) -> void:
	for a in ArenaBoard.SAYS:
		if p & ArenaBoard.SAYS[a]:
			Input.action_press(a)
		else:
			Input.action_release(a)
	for d in [["move_left", C.LEFT], ["move_right", C.RIGHT]]:
		if p & d[1]:
			Input.action_press(d[0])
		else:
			Input.action_release(d[0])


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Game.progress = Game.FRESH.duplicate(true) if "FRESH" in Game else Game.progress
	Game.progress["gold"] = 77
	var m := CampaignMap.new()
	add_child(m)
	await frames(3)
	m._ring.pressed.emit()
	await frames(2)
	var page: ArenaPage = m.find_child("ArenaPage", true, false)
	check("the map opens the arena's page", page != null)
	page._mine[2].pressed.emit()
	page._his[5].pressed.emit()
	page._how[0].pressed.emit()
	check("he chooses himself, the other and how good", Arena.mine == "jhala" and Arena.his == "faujdar" and Arena.level == 0 and "surest" in page._say.text)
	m.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	check("back is meant for the page while it is open", m._covered())
	page._close()
	await frames(2)
	check("and closes it", not m._covered())
	m.queue_free()
	await frames(2)

	for p in DuelMen.ORDER:
		check("%s has all that the arena asks of him" % p, ResourceLoader.exists("res://assets/3d/cast/%s.glb" % p) and DuelMen.MEN[p].blows.size() == 5)

	# --- a whole duel against the computer
	var a: Arena = load(Arena.SCENE).instantiate()
	a.process_mode = PROCESS_MODE_PAUSABLE
	add_child(a)
	await frames(5)
	check("two men stand in the ring and look at each other", a.men.size() == 2 and a.men[0].position.x < 0.0 and a.men[1].position.x > 0.0 and a.men[0].dhal != null)
	var early: int = a.core.s[C.G.TICK]
	a.board.stop()
	await frames(20)
	check("a pause stops it", get_tree().paused and a.core.s[C.G.TICK] <= early + 1, "%d" % a.core.s[C.G.TICK])
	(a.board.find_child("On", true, false) as Button).pressed.emit()
	await frames(5)
	check("and it goes on", not get_tree().paused and a.core.s[C.G.TICK] > early)
	Engine.time_scale = 0.5
	var t0: int = a.core.s[C.G.TICK]
	await frames(60)
	check("sixty ticks a second of its own time", absi(a.core.s[C.G.TICK] - t0 - 30) <= 2, str(a.core.s[C.G.TICK] - t0))
	Engine.time_scale = 1.0
	var mind := DuelMind.new(a.core, 0, 3, 3)
	var seen := {}
	var low := 0.0
	for i in 60 * 60 * 5:
		_thumb(mind.press())
		await get_tree().process_frame
		seen[a.men[0]._clip_now()] = true
		seen[a.men[1]._clip_now()] = true
		low = maxf(low, absf(a.men[0].position.x - a.men[0].at()))
		if a.over:
			break
	_thumb(0)
	check("the duel comes to its end", a.over and a.core.result() in [1, 2, 3])
	check("both were seen to walk, guard, cut, be hit and fall", ["walk", "guard", "slash", "backcut", "cleave", "fall"].all(func(c): return seen.has(c)), str(seen.keys()))
	check("a man is where the duel says", low < 0.2, str(low))
	var over := a.board._page
	check("the last page says who has won", over != null and over.find_child("Again", true, false) != null)
	check("and he presses into nothing after it", a.board.press() == 0)
	check("a duel for its own sake counts for no day", DayDuel.wins() == 0)
	# the duel of the day
	var pairs := {}
	for d in 16:
		pairs[str(DayDuel.pair(20000 + d).slice(0, 2))] = true
	check("sixteen days, sixteen pairs", pairs.size() == 16)
	check("a new day every midnight", absf(DayDuel.today() - Time.get_unix_time_from_system() / 86400.0) < 2.0)
	Arena.day = DayDuel.today()
	a.board.finish(2 - a.me)
	check("lost: the day stays open", DayDuel.waits() and Arena.day >= 0 and DayDuel.wins() == 0)
	a.board.finish(a.me + 1)
	check("won: the day counts, once", not DayDuel.waits() and DayDuel.wins() == 1 and Arena.day == -1 and not DayDuel.won())
	check("a calendar turned back brings nothing", not DayDuel.won(DayDuel.today() - 1) and DayDuel.waits(DayDuel.today() + 1))
	check("no gold, no suns, nothing on record", Gear.gold() == 77 and not Game.progress.has("arena"))
	a.queue_free()
	await frames(3)

	# --- the same picture with another phone at the end of a bad line
	var line := BadLine.new(4, 3, 8, 2, 21)
	var here := C.new(0, 1)
	var there := C.new(0, 1)
	a = load(Arena.SCENE).instantiate()
	a.fight = Rollback.new(here, 0, line.ends[0], 2, 5)
	a.core = here
	var far := Rollback.new(there, 1, line.ends[1], 2, 5)
	add_child(a)
	var one := DuelMind.new(here, 0, 2, 5)
	var two := DuelMind.new(there, 1, 2, 6)
	var jump := 0.0
	var last := [a.men[0].position.x, a.men[1].position.x]
	for i in 60 * 25:
		line.now += 1
		_thumb(one.press())
		far.advance(two.press())
		await get_tree().process_frame
		for k in 2:
			jump = maxf(jump, absf(a.men[k].position.x - last[k]))
			last[k] = a.men[k].position.x
	_thumb(0)
	check("over a bad line: news was late and was put right", a.fight.turned_back > 20 and not a.fight.broken, str(a.fight.turned_back))
	check("nobody leaps across the picture for it", jump < 0.62, str(jump))
	for i in 200:
		line.now += 1
		a.fight.advance(0)
		far.advance(0)
	var end := mini(mini(a.fight.known, far.known), mini(a.fight.tick, far.tick) - 1)
	check("both phones saw one and the same duel", a.fight._past[end] == far._past[end])
	a.queue_free()
	await frames(3)
	line.close()
	print("RESULT %d/%d passed" % [ok, ok + fails])
	get_tree().quit(1 if fails else 0)
