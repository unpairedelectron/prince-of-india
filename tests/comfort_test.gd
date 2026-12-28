extends Node
## What the player can arrange for himself, and the moment of a turned blow.
## Run: godot --headless --fixed-fps 60 res://tests/comfort_test.tscn

var ok := 0
var n := 0
var lv: SideLevel
var h: Hero3D
var b: Foe3D


func check(what: String, good: bool, note := "") -> void:
	n += 1
	ok += int(good)
	print(("ok   " if good else "FAIL ") + what + ("" if note == "" else "  (" + note + ")"))


func frames(k: int) -> void:
	for i in k:
		await get_tree().physics_frame


func touch(at: Vector2, down: bool, finger := 3) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = at
	e.pressed = down
	get_viewport().push_input(e, true)


func mouse(at: Vector2, down: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = at
	e.pressed = down
	return e


func pad(button: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		for i in 3:
			await get_tree().process_frame


func struck(more := {}) -> String:
	h._iframes = 0.0
	h.hp = 100.0
	var i := {"damage": 8.0, "dir": Vector3(signf(h.global_position.x - b.global_position.x), 0, 0), "source": b}
	i.merge(more, true)
	return h.take_hit(i)


func calm() -> void:
	for a in ["block", "attack", "move_left", "move_right"]:
		Input.action_release(a)
	h._go(Hero3D.S.MOVE)
	h._help_t = 0.0
	h.stamina = h.MAX_ST
	h.velocity = Vector3.ZERO
	b.global_position.x = h.global_position.x + 1.9
	h.rotation.y = -PI * 0.5
	await frames(8)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var keep: Dictionary = Game.settings.duplicate(true)
	Game.settings.merge({"touch_controls": "on", "difficulty": "normal", "places": {}, "guard_help": false, "shake": 1.0, "big_words": false, "button_scale": 1.0}, true)
	Haldighati.start_at = "duel"
	lv = load("res://scenes/side/haldighati.tscn").instantiate()
	add_child(lv)
	h = lv.hero
	for i in 2400:
		await get_tree().physics_frame
		if h.input_enabled:
			Input.action_press("move_right")
		if lv.get("_phase") == "boss" and h.input_enabled:
			break
	await frames(3)                          # his entrance
	while lv._entering:
		await get_tree().physics_frame
	await frames(20)
	b = lv.get("boss")
	lv.hud.caption("A TITLE", "A line beneath it", 3.0)
	lv.hud.toast("AND A WORD BETWEEN", 2.0)
	var apart := true
	for i in 40:
		await get_tree().process_frame
		if lv.hud._toast.modulate.a > 0.05:
			apart = apart and lv.hud._toast.position.y >= lv.hud._caption.position.y + lv.hud._caption.size.y
	check("a word never stands on the title above it", apart)
	b.set_physics_process(false)
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f != b:
			f.queue_free()
	await calm()

	# --- a turned blow of the commander
	Input.action_press("block")
	await frames(4)
	check("a commander's blow is turned", struck() == "parried")
	var slow := 0
	var close := 0.0
	for i in 90:
		await get_tree().process_frame
		slow += int(Engine.time_scale < 0.9)
		close = maxf(close, lv.cam._close)
	check("the moment is held, and the picture goes in", slow > 10 and slow < 40 and close > 0.8, "%d frames, %.2f" % [slow, close])
	check("then the fight goes on at its own pace", Engine.time_scale == 1.0)

	# --- guard help
	await calm()
	check("without help a man who does nothing is hit", struck() == "hit")
	Game.settings.guard_help = true
	await frames(60)
	await calm()
	h.rotation.y = PI * 0.5                      # his back to him
	var r := struck()
	check("with help the dhal comes up, toward him", r == "blocked" and h.forward().x > 0.9, r)
	await frames(3)
	check("it is seen to come up", h.state == Hero3D.S.BLOCK and h.dhal.raised)
	await frames(40)
	check("and goes down again", h.state == Hero3D.S.MOVE)
	await calm()
	h.stamina = 0.0
	check("a tired arm does not help him", struck() == "hit")
	await frames(60)
	await calm()
	check("nor against what no shield stops", struck({"unblockable": true}) == "hit")
	Game.settings.guard_help = false
	await frames(60)
	await calm()

	# --- shake and flashes
	lv.cam._shake = 0.0
	Game.settings.shake = 0.0
	Combat3D.rumble(8.0)
	check("no shaking for whoever wants none", lv.cam._shake == 0.0)
	lv.hud.drawn(h.global_position, 0.2, true)
	check("and no flash", (lv.hud._ink.material as ShaderMaterial).get_shader_parameter("ink") == 0.0)
	Game.settings.shake = 1.0
	Combat3D.rumble(8.0)
	check("else it shakes", lv.cam._shake > 4.0)

	# --- words
	var small: int = lv.hud._toast.get_theme_font_size("font_size")
	Game.set_setting("big_words", true)
	await frames(4)
	check("bigger words", lv.hud._toast.get_theme_font_size("font_size") > small * 1.2)
	var vs := get_viewport().get_visible_rect().size
	var box := lv.hud._boss_box.get_global_rect()
	check("the commander's name stays on the screen", box.end.x <= vs.x and box.position.x > vs.x * 0.5, str(box))
	check("and the pause button clear of his bar", not lv.hud._pause_btn.get_global_rect().intersects(lv.hud._boss_bar.get_global_rect()))
	Game.set_setting("big_words", false)
	# --- clear figures
	var edged := func(m: Node) -> int:
		return m.find_children("*", "MeshInstance3D", true, false).filter(func(x): return x.material_overlay != null).size()
	var none: int = edged.call(lv.hero._model)
	Game.set_setting("clear_figures", true)
	var his: int = edged.call(lv.hero._model)
	var foes := get_tree().get_nodes_in_group("foe3d")
	var theirs: int = edged.call(foes[0]._model) if not foes.is_empty() else -1
	Game.set_setting("clear_figures", false)
	check("clear figures: an edge round Pratap and his enemy, and gone again", none == 0 and his > 0 and theirs != 0 and edged.call(lv.hero._model) == 0, "%d %d %d" % [none, his, theirs])
	lv.cinematic(false)
	lv.hud.caption("THE COURTYARD", "The sun is up. The garrison makes its stand.", 3.0)
	lv.hud.toast("HE IS SPENT.  Give him the FINAL BLOW", 3.0)
	await frames(6)
	var line := lv.hud._toast.get_global_rect()
	var title := lv.hud._caption.get_global_rect()
	check("a message under a title stays on the screen", line.end.y < vs.y * 0.5 and title.size.y < vs.y * 0.3, "%s %s" % [line, title])
	check("below the title, in the middle", line.position.y >= title.end.y and absf(line.get_center().x - vs.x * 0.5) < 3.0, "%s %s" % [line, title])
	await frames(260)

	# --- the buttons where he wants them
	lv.cinematic(false)
	var old: Vector2 = lv.hud._btn["attack"].global_position
	var e := ButtonPlaces.open(self, func(): pass)
	await frames(3)
	check("the editor fills the screen", e.size.distance_to(vs) < 2.0, str(e.size))
	var from: Vector2 = e._parts["attack"][0].position
	get_viewport().push_input(mouse(from, true), true)
	var m := InputEventMouseMotion.new()
	m.position = Vector2(vs.x * 0.62, 330.0)
	get_viewport().push_input(m, true)
	get_viewport().push_input(mouse(m.position, false), true)
	await frames(3)
	var here: Vector2 = lv.hud._btn["attack"].global_position
	check("a button goes where he slides it", here.distance_to(m.position) < 3.0, str(here))
	from = e._parts["jump"][0].position
	get_viewport().push_input(mouse(from, true), true)
	m.position = here
	get_viewport().push_input(m, true)
	get_viewport().push_input(mouse(here, false), true)
	await frames(20)
	check("but not on top of another", (e._parts["jump"][0] as Node2D).position.distance_to(from) < 2.0)
	touch(old, true)
	await frames(1)
	var before := Input.is_action_pressed("attack")
	touch(old, false)
	touch(here, true)
	await frames(1)
	check("it works there, and no longer where it was", Input.is_action_pressed("attack") and not before)
	touch(here, false)
	Game.save_game()
	Game.settings.places = {}
	Game.load_game()
	check("and is still there tomorrow", Game.settings.places.has("attack"))
	e.usual()
	await frames(2)
	check("the usual places are one touch away", lv.hud._btn["attack"].global_position.distance_to(old) < 1.0)
	e.mirror()
	await frames(2)
	check("for the left hand all change sides", lv.hud._btn["attack"].global_position.x < vs.x * 0.3 and lv.hud._stick.home.x > vs.x * 0.7)
	e._done()
	await frames(2)
	var st: TouchStick = lv.hud._stick
	touch(st.home, true, 0)
	var d := InputEventScreenDrag.new()
	d.index = 0
	d.position = st.home + Vector2(st.radius, 0)
	get_viewport().push_input(d, true)
	check("and the pad works there", Input.get_axis("move_left", "move_right") > 0.9)
	touch(st.home, false, 0)
	Game.set_setting("places", {})

	# --- a controller
	await calm()
	var j := InputEventJoypadButton.new()
	j.button_index = JOY_BUTTON_RIGHT_SHOULDER
	j.pressed = true
	Input.parse_input_event(j)
	await frames(3)
	check("a controller: BLOCK blocks, the glass is clear", h.state == Hero3D.S.BLOCK and not lv.hud._btn["attack"].visible and not st.visible, "%s, state %d, %s %s" % [Input.is_action_pressed("block"), h.state, lv.hud._btn["attack"].visible, st.visible])
	check("and the words name its buttons", Game.how("swap", "Touch the SPEAR") == "Press D-PAD UP")
	j = j.duplicate()
	j.pressed = false
	Input.parse_input_event(j)
	await calm()
	await pad(JOY_BUTTON_B)
	check("B slips a blow and does not stop the game", not get_tree().paused and h.state == Hero3D.S.DODGE, str(h.state))
	await pad(JOY_BUTTON_START)
	check("START stops it", get_tree().paused)
	await pad(JOY_BUTTON_DPAD_DOWN)
	var on := get_viewport().gui_get_focus_owner() as Button
	check("the menu goes by the pad", on != null and on.text == "Settings", on.text if on else "nothing")
	await pad(JOY_BUTTON_DPAD_UP)
	await pad(JOY_BUTTON_A)
	check("and A goes on with the fight", not get_tree().paused)
	var t := InputEventScreenTouch.new()
	t.position = Vector2(vs.x * 0.5, 200)
	t.pressed = true
	Input.parse_input_event(t)
	await frames(3)
	check("a touch brings them back", lv.hud._btn["attack"].visible and st.visible)

	# --- the settings, with everything on them, fit a phone (720 high); so does every reward at once
	Game.with_pad = true
	var page := SettingsPanel.new()
	lv.hud._root.add_child(page)
	await frames(4)
	check("the settings page fits the screen, whole", page.size.y <= 690.0 and page.size.x <= 1240.0 and page.find_child("Pad", true, false) != null, str(page.size))
	page.queue_free()
	var card := RewardCard.show_on(lv.hud._root, Gear.ALL.keys().slice(0, 6))
	await frames(4)
	var six: Control = card.find_children("*", "PanelContainer", true, false)[0]
	check("and six rewards on one card", six.size.y <= 690.0, str(six.size))
	card.queue_free()

	Game.settings = keep
	Game.save_game()
	print("RESULT %d/%d passed" % [ok, n])
	get_tree().quit()
