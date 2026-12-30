extends Node
## A phone may close the game at any moment. Every place a chapter can be left
## at is opened again from its record on disk: he stands there, can move, and
## his falls, his health and what counts for the deed are as they were.

const SPOTS := [
	["haldighati", "ride", [100.0, 205.0], {"hero:guards_broken": 0}], ["haldighati", "foot", [205.0, 335.0, 398.0], {"hero:guards_broken": 1}],
	["haldighati", "duel", [404.0], {"hero:guards_broken": 1}], ["haldighati", "elephant", [440.0], {"hero:guards_broken": 2}],
	["haldighati", "ring", [470.0], {"hero:guards_broken": 2}], ["haldighati", "escape", [470.0], {"hero:guards_broken": 2}],
	["hills", "ambush", [33.0, 57.0, 86.0, 118.0], {"seen": 1, "freed": 0}], ["hills", "road", [118.0, 146.0, 180.0], {"seen": 0, "freed": 0}], ["hills", "road", [214.0], {"seen": 0, "freed": 1}],
	["hills", "road", [252.0], {"seen": 0, "freed": 2}], ["hills", "vanish", [312.0], {"seen": 0, "freed": 3}], ["hills", "duel", [420.0], {"seen": 0, "freed": 3}],
	["hills", "raft", [420.0], {"seen": 0, "freed": 3}], ["hills", "camp", [420.0], {"seen": 0, "freed": 3}],
	["dewair", "gate", [48.0, 114.0, 168.0, 212.0], {"hero:parries": 3, "alarm": true}], ["dewair", "yard", [324.0, 332.0, 352.0], {"hero:parries": 5, "alarm": false}],
	["dewair", "duel", [362.0], {"hero:parries": 8, "alarm": false}], ["dewair", "road", [362.0], {"hero:parries": 8, "alarm": false}],
	["kumbhalgarh", "foot", [28.0], {"woken": true}], ["kumbhalgarh", "climb", [28.0], {"woken": true}], ["kumbhalgarh", "wall", [124.0, 160.0, 216.0], {"woken": false}],
	["kumbhalgarh", "gate", [333.0], {"woken": false}], ["kumbhalgarh", "elephant", [333.0], {"woken": false}], ["kumbhalgarh", "guns", [383.0, 412.0, 447.0], {"woken": false}],
	["kumbhalgarh", "gun", [447.0], {"woken": false}], ["kumbhalgarh", "duel", [500.0], {"woken": false}],
	["udaipur", "boats", [8.0, 16.6, 39.0], {"overboard": 3}], ["udaipur", "ghat", [39.0, 57.6], {"overboard": 4}], ["udaipur", "roofs", [57.6, 97.6, 126.6, 157.0, 186.2], {"overboard": 4}],
	["udaipur", "court", [205.0], {"overboard": 4}], ["udaipur", "chase", [230.0], {"overboard": 4}], ["udaipur", "duel", [260.0], {"overboard": 4}],
	["chavand", "ride", [104.0, 212.0, 324.0], {"lit": 1, "burnt": 0, "_wave_n": 0}], ["chavand", "pass", [438.0], {"lit": 3, "burnt": 0, "_wave_n": 0}], ["chavand", "pass", [438.0], {"lit": 3, "burnt": 0, "_wave_n": 2}],
	["chavand", "ford", [438.0], {"lit": 3, "burnt": 1, "_wave_n": 2}], ["chavand", "camp", [500.0, 549.0, 594.0], {"lit": 3, "burnt": 1, "_wave_n": 2}],
	["chavand", "duel", [620.0], {"lit": 3, "burnt": 1, "_wave_n": 2}], ["chavand", "after", [620.0], {"lit": 3, "burnt": 0, "_wave_n": 2}],
	["heir", "march", [40.0, 130.0, 195.0, 235.0], {"rides_taken": 99}], ["heir", "charge", [300.0], {"rides_taken": 99}],
	["heir", "spear", [470.0], {"rides_taken": 99}], ["heir", "duel", [470.0], {"rides_taken": 2}],
]
var passed := 0
var failed := 0


func check(what: String, ok: bool, extra := "") -> void:
	passed += int(ok)
	failed += int(not ok)
	print(("  ok   " if ok else "  FAIL ") + what + ("" if ok else "  " + extra))


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	seed(5)
	Game.settings.difficulty = "easy"
	var only := OS.get_environment("ONLY")
	for s in SPOTS:
		if only == "" or s[0] == only:
			for x in s[2]:
				await spot(s[0], s[1], x, s[3])
	if only == "":
		await by_itself()
		await words()
	print("RESULT %d passed, %d failed" % [passed, failed])
	get_tree().quit(int(failed > 0))


func spot(id: String, act: String, x: float, kept: Dictionary) -> void:
	Game.progress = Game.FRESH.duplicate(true)
	Halfway.put(id, {"act": act, "x": x, "hp": 71.0, "fell": 2, "kept": kept})
	Game.save_game()
	Game.progress = Game.FRESH.duplicate(true)
	Game.load_game()                             # as after a restart
	var r := Halfway.of(id)
	Halfway.next = id
	var lv: SideLevel = load(MewarCampaign.stop_of(id).scene).instantiate()
	add_child(lv)
	var called: Array[String] = []                # the officers who come on, by name
	lv.child_entered_tree.connect(func(n: Node): if n is Foe3D and n.archetype == "captain": _note.call_deferred(called, n))
	var name_ := "%s, %s at %.0f" % [id, act, x]
	check(name_ + ": his falls and the count for the deed", lv.fell == 2 and lv.whole and kept.keys().all(func(k): return lv.get_indexed(k) == kept[k]), str(kept.keys().map(func(k): return lv.get_indexed(k))))
	check(name_ + ": closing the game heals nobody", absf(lv.hero.hp - 71.0) < 0.5 or act in ["duel"], str(lv.hero.hp))
	var on := false
	for i in 1500:
		await frames(1)
		if lv.hud.may_pause() and not lv.hud._cine:
			on = true
			break
	check(name_ + ": he can go on", on, "phase %s" % lv.get("_phase"))
	await frames(40)
	var where: float = lv.hero.global_position.x if lv.hero.mount == null else lv.hero.mount.global_position.x
	if act in ["ride", "foot", "ambush", "march", "yard", "camp", "roofs", "boats", "wall"] and id != "hills" or act == "ambush":
		check(name_ + ": and stands where he was", where > x - 3.0 and where < maxf(x, {"haldighati foot": 302.0, "udaipur roofs": 97.8}.get(id + " " + act, x)) + 22.0, "x %.1f" % where)
	check(name_ + ": on his feet", lv.hero.state != Hero3D.S.DEAD and lv.hero.global_position.y > -4.0, "y %.1f" % lv.hero.global_position.y)
	var now := Halfway.of(id)
	check(name_ + ": the record never goes back", not now.is_empty() and int(now.fell) == 2 and Halfway.ORDER[id].find(now.act) >= Halfway.ORDER[id].find(act), str(now))
	# whoever he had beaten on the way here stays beaten, also when he is on foot again
	if lv.get("ride") is SpearRide:
		lv.ride._fall()
		await frames(300)
	var again := []
	for w in Champions.of(id):
		if x > w.ground.y or Halfway.ORDER[id].find(act) >= Halfway.ORDER[id].find("duel"):
			again.append(w.name)
	var men := get_tree().get_nodes_in_group("champion").filter(func(c): return c.lv == lv and c.who.name in again)
	check(name_ + ": the officers he has beaten stay beaten", men.all(func(c): return c.done and not c.on) and called.all(func(n): return n not in again), str(called.slice(0, 4)) + " %d" % called.size())
	check(name_ + ": an act it knows", lv.act() == "" or lv.act() in Halfway.ORDER[id], lv.act())
	lv.queue_free()
	get_tree().paused = false
	Engine.time_scale = 1.0
	await frames(3)


func _note(to: Array[String], f: Variant) -> void:
	if is_instance_valid(f):
		to.append(f.display_name)


## Played, not set: the first checkpoint is written, a fall too, and the end takes it away.
func by_itself() -> void:
	Game.progress = Game.FRESH.duplicate(true)
	Game.save_game()
	var lv: SideLevel = load("res://scenes/side/haldighati.tscn").instantiate()
	add_child(lv)
	lv.hero.hp = 1000.0
	for i in 3000:
		lv.hero.hp = 90.0
		await frames(1)
		if not Halfway.of("haldighati").is_empty():
			break
	Game.progress = Game.FRESH.duplicate(true)
	Game.load_game()
	var r := Halfway.of("haldighati")
	check("the first checkpoint is on disk by itself", r.get("act") == "ride" and absf(float(r.get("x", 0)) - 100.0) < 1.0 and int(r.fell) == 0, str(r))
	for i in 300:
		if lv.hero.state == Hero3D.S.DEAD:
			break
		lv.hero.hp = 1.0
		lv.hero.take_hit({"damage": 500.0, "dir": Vector3(1, 0, 0), "unblockable": true})
		await frames(1)
	await frames(2)
	Game.progress = Game.FRESH.duplicate(true)
	Game.load_game()
	check("so is a fall, at once", int(Halfway.of("haldighati").get("fell", 0)) == 1, str(Halfway.of("haldighati")))
	lv.complete("", "")
	Game.progress = Game.FRESH.duplicate(true)
	Game.load_game()
	check("the end of the chapter clears it", Halfway.of("haldighati").is_empty() and MewarCampaign.won("haldighati"))
	lv.queue_free()
	Halfway.next = ""
	await frames(3)


func words() -> void:
	Game.progress = Game.FRESH.duplicate(true)
	Halfway.put("dewair", {"act": "yard", "x": 332.0, "hp": 50.0, "fell": 0, "kept": {}})
	var map := CampaignMap.new()
	add_child(map)
	await frames(3)
	check("the map opens at the chapter he was in", map.places[map.chosen].id == "dewair" and map.find_child("GoOn", true, false) != null)
	check("and it can be begun again", map.find_child("Ride", true, false).text == "From the start")
	map.choose(0)
	check("no such button elsewhere", map.find_child("GoOn", true, false) == null)
	map.queue_free()
	Game.progress["halfway"] = {"dewair": "yard"}
	check("a damaged record is no record", Halfway.of("dewair").is_empty() and Halfway.last() == "")
	Game.progress = Game.FRESH.duplicate(true)
