extends Node
## Three lives for a chapter: how often he comes back to a checkpoint, what is
## on disk of it, the last life, the end of it, and Easy, where nobody counts.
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


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Game.settings.difficulty = "normal"
	await begin()
	check("he begins with three, and they are seen", lv.lives == 3 and lv.hud._lives.visible and lv.hud._lives.left == 3)
	await fall()
	await frames(3)
	check("a life is gone on disk as he falls", int(Halfway.of("haldighati").get("lives", -1)) == 2, str(Halfway.of("haldighati")))
	check("back at the checkpoint", await back())
	await frames(3)
	check("two left, seen and said", lv.lives == 2 and lv.hud._lives.left == 2 and lv.hud._cap_title.text == "TWO LIVES LEFT", lv.hud._cap_title.text)
	lv.queue_free()
	await frames(3)

	# --- the game closed and opened again
	Game.load_game()
	Halfway.next = "haldighati"
	lv = load("res://scenes/side/haldighati.tscn").instantiate()
	add_child(lv)
	await until(func(): return lv.hero.input_enabled and lv.hud.may_pause(), 1500)
	check("closing the game gives none back", lv.lives == 2 and lv.hud._lives.left == 2)
	await fall()
	await back()
	check("one left", lv.hud._cap_title.text == "ONE LIFE LEFT" and lv.lives == 1, lv.hud._cap_title.text)
	await frames(60)
	await fall()
	await back()
	check("the last one says what follows", lv.lives == 0 and lv.hud._cap_title.text == "THE LAST LIFE" and lv.hud._cap_body.text.contains("first step"))
	check("he still plays on", not lv._done and lv.hero.hp > 0.0)
	await frames(60)
	await fall()
	await frames(3)
	check("with the last life the way back is gone from the disk", Halfway.of("haldighati").is_empty())
	await until(func(): return "Begin the chapter again" in words(), 900)
	check("the page: begin again, or the map", "Begin the chapter again" in words() and "To the map" in words(), str(words()))
	check("and he does not come back by himself", not await until(func(): return lv.hero.state != Hero3D.S.DEAD, 240))
	lv.queue_free()
	await frames(3)

	# --- Easy
	Game.settings.difficulty = "easy"
	await begin()
	check("on Easy nobody counts", not lv.hud._lives.visible)
	for i in 4:
		await fall()
		await back()
		await frames(60)
	check("and he always comes back", lv.lives == 3 and lv.fell == 4 and not lv._done, "%d falls" % lv.fell)
	lv.queue_free()
	await frames(3)
	Game.settings.difficulty = "normal"
	print("RESULT %d passed, %d failed" % [passed, failed])
	get_tree().quit(int(failed > 0))
