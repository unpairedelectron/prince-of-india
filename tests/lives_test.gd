extends Node
## Three lives for the fight with a commander, none counted on the road: what is
## on disk of it, the last life, the choice after it, and Easy, where nobody counts.
## Run: godot --headless --path . --fixed-fps 60 res://tests/lives_test.tscn

var passed := 0
var failed := 0
var lv: SideLevel


func check(what: String, ok: bool, note := "") -> void:
	passed += int(ok)
	failed += int(not ok)
	print(("ok   " if ok else "FAIL ") + what + ("" if note == "" else "  (" + note + ")"))


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func until(f: Callable, most: int) -> bool:
	for i in most:
		if f.call():
			return true
		await get_tree().physics_frame
	return f.call()


func fall() -> void:
	for i in 60:
		lv.hero._iframes = 0.0
		lv.hero.take_hit({"damage": 500.0, "dir": Vector3(1, 0, 0), "unblockable": true})
		if lv.hero.state == Hero3D.S.DEAD:
			break
		await frames(2)


func back() -> bool:
	return await until(func(): return lv.hero.state != Hero3D.S.DEAD, 900)


func words() -> Array:
	return lv.hud.find_children("*", "Button", true, false).map(func(b): return b.text)


func begin() -> void:
	Game.progress = Game.FRESH.duplicate(true)
	Game.save_game()
	lv = load("res://scenes/side/haldighati.tscn").instantiate()
	add_child(lv)
	await until(func():
		lv.hero.hp = 90.0
		return not Halfway.of("haldighati").is_empty() and lv.hero.input_enabled, 3000)


func again() -> void:
	if lv:
		lv.queue_free()
		await frames(3)
	Game.load_game()
	Halfway.next = "haldighati"
	lv = load("res://scenes/side/haldighati.tscn").instantiate()
	add_child(lv)
	await until(func(): return lv.hero != null and lv._phase in ["foot", "boss"] and lv.hero.input_enabled and lv.hud.may_pause() and lv._hearts == (lv.lives if lv._phase == "boss" else -1), 1500)


## On from the last checkpoint of the road into the fight with Bahlol Khan.
func to_him() -> bool:
	return await until(func():
		lv.hero.hp = 100.0
		if lv._phase == "boss":
			return lv.hero.input_enabled and Halfway.of("haldighati").get("act", "") == "duel"
		for c in get_tree().get_nodes_in_group("foe3d"):
			if c != lv.boss and c.alive() and c.is_physics_processing() and absf(c.global_position.x - lv.hero.global_position.x) < 14.0:
				c.take_hit({"damage": 9999.0, "dir": Vector3(1, 0, 0), "power": true, "source": lv.hero})
		if lv.hero.input_enabled and lv.hero.global_position.x < Haldighati.ARENA.x + 6.0:
			lv.hero.global_position.x += 0.08
		return false, 4000)


func lose() -> void:
	await fall()
	await back()
	await frames(20)


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Game.settings.difficulty = "normal"
	await begin()
	check("on the road no lives are shown", not lv.hud._lives.visible and not lv.counts_lives())
	for i in 4:
		await lose()
		await frames(40)
	check("he falls four times there and always comes back to his checkpoint", lv.fell == 4 and not lv._done and lv.lives == 3 and not Halfway.of("haldighati").is_empty(), "%d falls" % lv.fell)

	# --- from the last checkpoint of the road to the commander
	var road := Halfway.of("haldighati").duplicate(true)
	road.act = "foot"
	road.x = 398.0
	Halfway.put("haldighati", road)
	Game.save_game()
	await again()
	check("the road again, and no lives", lv._phase == "foot" and not lv.hud._lives.visible, lv._phase)
	check("he comes to the commander", await to_him())
	await frames(3)
	check("there they are: three", lv.lives == 3 and lv.hud._lives.visible and lv.hud._lives.left == 3)
	check("and it is said", await until(func(): return lv.hud._toast.text.begins_with("THREE LIVES") and lv.hud._toast.modulate.a > 0.5, 600))
	check("the way back before him is on disk", Halfway.of("haldighati").get("before", {}).get("act", "") == "foot", str(Halfway.of("haldighati")))
	await fall()
	await frames(3)
	check("a life is gone on disk as he falls", int(Halfway.of("haldighati").get("lives", -1)) == 2)
	check("back before him", await back())
	await frames(3)
	check("two left, seen and said", lv.lives == 2 and lv.hud._lives.left == 2 and lv.hud._cap_title.text == "TWO LIVES LEFT", lv.hud._cap_title.text)

	# --- the game closed and opened again
	await again()
	await to_him()
	await frames(3)
	check("closing the game gives none back", lv._phase == "boss" and lv.lives == 2 and lv.hud._lives.visible and lv.hud._lives.left == 2, "%s %d" % [lv._phase, lv.lives])
	check("nor does it lose the way back", Halfway.of("haldighati").get("before", {}).get("act", "") == "foot")
	await frames(60)
	await fall()
	await back()
	await frames(3)
	check("the last one says what follows", lv.lives == 1 and lv.hud._cap_title.text == "THE LAST LIFE" and lv.hud._cap_body.text.contains("this fight is lost"), lv.hud._cap_title.text)
	await until(func(): return get_tree().paused, 120)
	var card: HelpCard = lv.get_children().filter(func(c): return c is HelpCard).front()
	check("and help is offered", card != null)
	if card:
		(card.find_child("No", true, false) as Button).pressed.emit()
	await frames(60)
	await fall()
	await frames(3)
	var r := Halfway.of("haldighati")
	check("the third fall: on disk he stands before the commander again, with three", r.get("act", "") == "foot" and int(r.get("lives", 0)) == 3 and int(r.get("fell", 0)) == 7, str(r))
	await until(func(): return "Last checkpoint" in words(), 900)
	check("the page: last checkpoint, the chapter again, or the map", "Last checkpoint" in words() and "Begin the chapter again" in words() and "To the map" in words(), str(words()))
	check("and he does not come back by himself", not await until(func(): return lv.hero.state != Hero3D.S.DEAD, 240))
	await again()
	check("from there he goes on along the road", lv._phase == "foot" and lv.lives == 3 and not lv.hud._lives.visible and absf(lv.hero.global_position.x - 398.0) < 12.0, "%s %.0f" % [lv._phase, lv.hero.global_position.x])
	check("and meets the commander with three lives", await to_him() and lv.lives == 3)

	# --- Easy
	Game.settings.difficulty = "easy"
	await frames(5)
	check("on Easy nobody counts", not lv.hud._lives.visible)
	for i in 4:
		await fall()
		await until(func(): return lv.hero.state != Hero3D.S.DEAD or get_tree().paused, 900)
		await frames(20)
		for c in lv.get_children():
			if c is HelpCard and not c.is_queued_for_deletion():
				(c.find_child("No", true, false) as Button).pressed.emit()
		await frames(40)
	check("and he always comes back", lv.lives == 3 and not lv._done, "%d falls" % lv.fell)
	lv.queue_free()
	await frames(3)
	Game.settings.difficulty = "normal"
	print("RESULT %d passed, %d failed" % [passed, failed])
	get_tree().quit(int(failed > 0))
