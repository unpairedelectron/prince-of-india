extends Node
## Every setting offered in the 2.5D game must change something there, every
## sound the chapter asks for must exist, and menu <-> chapter must be safe to
## repeat. Run: godot --headless --fixed-fps 60 res://tests/settings_test.tscn

var ok := 0
var n := 0


func check(what: String, good: bool, note := "") -> void:
	n += 1
	ok += int(good)
	print(("ok   " if good else "FAIL ") + what + ("" if note == "" else "  (" + note + ")"))


func frames(k: int) -> void:
	for i in k:
		await get_tree().physics_frame


func _touch(at: Vector2, down: bool, finger := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = at
	e.pressed = down
	get_viewport().push_input(e, true)


func _drag(at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = at
	get_viewport().push_input(e, true)


## The round movement pad, driven by real touch events.
func _pad(hud: SideHud) -> void:
	var st: TouchStick = hud._stick
	hud._cine = false
	hud._show_buttons(true)
	hud.set_riding(false)
	check("pad fully on screen", st.home.x - st.radius >= 0.0 and st.home.y + st.radius <= get_viewport().get_visible_rect().size.y)
	_touch(st.home, true)
	check("thumb at rest does not move him", Input.get_axis("move_left", "move_right") == 0.0)
	_drag(st.home + Vector2(st.radius, 0))
	check("slide right runs right", Input.get_axis("move_left", "move_right") > 0.95)
	_touch(st.home, false)
	_touch(st.home, true)
	_drag(st.home + Vector2(-st.radius * 0.35, 0))
	var half := Input.get_axis("move_left", "move_right")
	check("half a slide left walks left (%.2f)" % half, half < -0.3 and half > -0.7)
	_touch(st.home + Vector2(700, 0), false, 1)
	check("another finger lifting does not stop him", Input.get_axis("move_left", "move_right") < -0.3)
	_touch(st.home, false)
	check("letting go stops him", Input.get_axis("move_left", "move_right") == 0.0)
	_touch(st.home + Vector2(st.radius * 1.4, -st.radius * 1.2), true)
	check("pad comes to the thumb", st.position != st.home and Input.get_axis("move_left", "move_right") == 0.0)
	var there := st.position
	_drag(there + Vector2(st.radius * 2.0, 0))
	check("a thumb that slides past the rim takes the pad with it", st.position.x > there.x + st.radius * 0.9 and st.value() == 1.0, "%.0f to %.0f of %.0f, %.2f" % [there.x, st.position.x, st.radius, st.value()])
	_drag(there + Vector2(st.radius * 0.4, 0))
	check("so that he turns round at once", st.value() < -0.4, "%.2f" % st.value())
	var last := 0.0
	var smooth := true
	for i in 60:
		_drag(st.position + Vector2(st.radius * 0.72 * i / 59.0, 0))
		smooth = smooth and st.value() >= last - 0.001 and (st.value() - last < 0.05 or last == 0.0)
		last = st.value()
	check("the further the thumb, the faster, with no step in between", smooth and last == 1.0)
	hud.cinematic(true)
	check("a cutscene stops him and hides the pad", Input.get_axis("move_left", "move_right") == 0.0 and not st.visible)
	hud.cinematic(false)
	_drag(st.position + Vector2(st.radius * 0.5, 0))
	check("the thumb that stayed down through it moves him again", Input.get_axis("move_left", "move_right") > 0.4)
	_touch(st.home, false)
	check("and lets go of him", Input.get_axis("move_left", "move_right") == 0.0)
	hud.set_riding(true)
	var horse: Chetak = hud.hero.get_parent().chetak
	hud.hero.mount = horse
	horse.can_rein = false
	hud._process(0.0)
	check("no reins shown while the horse cannot be reined in", not st.visible)
	horse.can_rein = true
	hud._process(0.0)
	check("and there they are when he can", st.visible)
	_touch(st.home, true)
	_drag(st.home + Vector2(st.radius, 0))
	check("in the saddle, right sends him on", Input.get_axis("move_left", "move_right") > 0.95)
	_drag(st.home + Vector2(0, -st.radius))
	check("and up is up, not to either side", Input.is_action_pressed("move_up") and Input.get_axis("move_left", "move_right") == 0.0)
	_drag(st.home + Vector2(-st.radius, 0))
	check("in the saddle, left reins in", Input.get_axis("move_left", "move_right") < -0.95)
	hud.hero.mount = null
	_touch(st.home, false)
	hud.set_riding(false)
	await frames(2)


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
	await _pad(lv.hud)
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
	lv.boss.rally()
	check("the commander is whole again after a fall", is_equal_approx(lv.boss.hp, lv.boss.max_hp))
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
