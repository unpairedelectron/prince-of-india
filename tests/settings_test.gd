extends Node
## Every setting offered in the 2.5D game must change something there, every
## sound the chapter asks for must exist, and menu <-> chapter must be safe to
## repeat. Run: godot --headless --fixed-fps 60 res://tests/settings_test.tscn

var ok := 0
var n := 0


func check(what: String, good: bool) -> void:
	n += 1
	ok += int(good)
	print(("ok   " if good else "FAIL ") + what)


func frames(k: int) -> void:
	for i in k:
		await get_tree().physics_frame


func _ready() -> void:
	var keep: Dictionary = Game.settings.duplicate()
	Game.settings.touch_controls = "on"
	Game.settings.button_scale = 1.0
	Game.settings.difficulty = "normal"
	Haldighati.start_at = "duel"
	var lv = load("res://scenes/side/haldighati.tscn").instantiate()
	add_child(lv)
	await frames(60)
	var r0: float = lv.hud._btn["attack"].radius
	Game.set_setting("button_scale", 1.3)
	await frames(2)
	check("button size", is_equal_approx(lv.hud._btn["attack"].radius, r0 * 1.3))
	var view := get_viewport().get_visible_rect()
	var inside := true
	for b in lv.hud._btn.values():
		inside = inside and view.has_point(b.position)
	check("largest buttons stay on screen", inside)
	check("buttons stay under the panels", lv.hud._root.is_ancestor_of(lv.hud._btn["attack"]) and lv.hud._pads.get_index() == 0)
	var right: float = view.size.x - lv.hud._btn["attack"].position.x
	get_window().size = Vector2i(1600, 592)
	await frames(3)
	var now_w := get_viewport().get_visible_rect().size.x
	check("buttons follow a new screen shape (%d -> %d)" % [view.size.x, now_w], now_w != view.size.x and absf(now_w - lv.hud._btn["attack"].position.x - right) < 1.0)
	Game.set_setting("effects", "high")
	check("smooth edges on", get_viewport().msaa_3d == Viewport.MSAA_4X)
	Game.set_setting("effects", "low")
	check("smooth edges off", get_viewport().msaa_3d == Viewport.MSAA_DISABLED)
	var lost := {}
	for d in ["easy", "normal", "hard"]:
		Game.settings.difficulty = d
		lv.hero.hp = 100.0
		lv.hero._iframes = 0.0
		lv.hero.take_hit({"damage": 10.0, "dir": Vector3.LEFT})
		lost[d] = 100.0 - lv.hero.hp
	check("difficulty changes damage %s" % lost, lost.easy < lost.normal and lost.normal < lost.hard)
	Game.settings.difficulty = "easy"
	var a: Foe3D = lv.foe("soldier", 420.0, 0.0)
	Game.settings.difficulty = "hard"
	var b2: Foe3D = lv.foe("soldier", 422.0, 0.0)
	check("difficulty changes wind-up", a.telegraph > b2.telegraph)
	lv.boss.hp = 100.0
	lv.boss.rally(0.2)
	check("the commander rallies", is_equal_approx(lv.boss.hp, 100.0 + lv.boss.max_hp * 0.2))
	# sounds: every name used by the chapter's scripts
	var missing := []
	var rx := RegEx.create_from_string("sfx\\(\"([a-z_]+)\"(?: if [^\"]+ else \"([a-z_]+)\")?")
	for dir in ["res://scripts/3d/", "res://scripts/side/"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				for m in rx.search_all(FileAccess.get_file_as_string(dir + f)):
					for g in [m.get_string(1), m.get_string(2)]:
						if g != "" and Audio._pick(g) == null:
							missing.append(g)
	check("no missing sounds %s" % [missing], missing.is_empty())
	var one := Audio._pick("parry")
	check("a sound never repeats itself", Audio._pick("parry") != one)
	lv.queue_free()
	await frames(5)
	check("river stops with the level", not Audio._river.playing)
	# there and back
	var base := 0.0
	for i in 4:
		var menu = load(Game.SCENE_MENU).instantiate()
		add_child(menu)
		await frames(10)
		menu.queue_free()
		await frames(3)
		var l2 = load("res://scenes/side/haldighati.tscn").instantiate()
		add_child(l2)
		await frames(20)
		l2.queue_free()
		await frames(3)
		if i == 1:
			base = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var now := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	check("nothing left behind (%d -> %d nodes)" % [base, now], now <= base + 2)
	check("lane is released", is_nan(Hero3D.lane))
	Game.settings = keep
	Game.save_game()
	print("RESULT %d/%d passed" % [ok, n])
	get_tree().quit()
