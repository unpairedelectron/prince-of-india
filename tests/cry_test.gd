extends Node
## The war cry: what it needs, whom it shakes, what it does for his men and that
## the blade falls after it. Run: godot --headless --fixed-fps 60 res://tests/cry_test.tscn

var passed := 0
var total := 0
var lv: Dewair


func check(what: String, ok: bool) -> void:
	total += 1
	passed += int(ok)
	print(("PASS " if ok else "FAIL ") + what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func press(a: String) -> void:
	Input.action_press(a)
	await frames(3)
	Input.action_release(a)


func foe(kind: String, dx: float) -> Foe3D:
	var f := Foe3D.new()
	f.archetype = kind
	f.quiet = true
	f.model_path = "res://assets/3d/cast/%s.glb" % ("paidal" if kind == "minion" else "sipahi")
	lv.add_child(f)
	f.global_position = lv.hero.global_position + Vector3(dx, 0.05, 0)
	f.hero = lv.hero
	return f


func clear() -> void:
	for f in get_tree().get_nodes_in_group("foe3d"):
		f.remove_from_group("foe3d")
		f.queue_free()
	await frames(4)


func _ready() -> void:
	get_window().size = Vector2i(320, 180)
	lv = load("res://scenes/side/dewair.tscn").instantiate()
	add_child(lv)
	for i in 500:
		await get_tree().physics_frame
		if lv.hero.input_enabled and lv._phase == "road":
			break
	var h := lv.hero
	lv._pending.clear()
	await clear()
	h.global_position = Vector3(69.0, lv.y(69.0) + 0.1, 0)
	h.rotation.y = -PI * 0.5
	await frames(20)
	h.veer = 60.0
	await press("special")
	check("nothing happens while his courage is not full", h.state == Hero3D.S.MOVE and h.veer == 60.0)

	var near := foe("soldier", 1.7)
	var far := foe("minion", 5.0)
	var gone := foe("minion", 11.0)
	var chief := foe("captain", 4.0)
	await frames(3)
	var heard := [0]
	h.cried.connect(func(): heard[0] += 1)
	h.veer = Hero3D.MAX_VEER
	h.stamina = 12.0
	var x := h.global_position.x
	await press("special")
	check("the cry is given once and spends his courage", heard[0] == 1 and h.veer == 0.0 and h.state == Hero3D.S.SPECIAL)
	check("he has his breath back (%.0f)" % h.stamina, h.stamina >= 99.0)
	await frames(12)
	check("the man in front of him wavers", near.state == Foe3D.S.STAGGER)
	check("so does the one behind", far.state == Foe3D.S.STAGGER)
	check("a man far off does not", gone.state != Foe3D.S.STAGGER)
	check("the commander stands, shield up, a little shaken (%.0f)" % chief.posture, chief.state != Foe3D.S.STAGGER and chief.hold_off > 0.5 and chief.posture > 0.0 and chief.hp == chief.max_hp)
	await frames(5)
	check("the sword is held up", h._anim.speed_scale == 0.0 and h._anim.current_animation == "cleave")
	var tip: Vector3 = h._blade_now()[1]
	check("above his head (%.2f m)" % (tip.y - h.global_position.y), tip.y > h.global_position.y + 1.9)
	check("nobody can cut him down meanwhile", h.take_hit({"damage": 20.0, "source": near, "dir": Vector3.LEFT}) == "ignored")
	var hp := near.hp
	await frames(50)
	check("then the blade falls on the man in front (%.0f -> %.0f)" % [hp, near.hp], near.hp < hp - 20.0 or not near.alive())
	check("he does not fly through them (%.2f m)" % (h.global_position.x - x), absf(h.global_position.x - x) < 1.2)
	await frames(60)
	check("and he is free to move again", h.state in [Hero3D.S.MOVE, Hero3D.S.HURT])

	await clear()
	var band: WarBand = get_tree().get_first_node_in_group("war_band")
	check("his men heard it", band != null and band._eager > 0.0)
	h.veer = Hero3D.MAX_VEER
	var one := foe("minion", 4.0)
	await press("special")
	await frames(14)
	h.global_position.x = one.global_position.x - 1.4
	check("a man who wavers can be finished with one blow", one.can_be_finished())

	# what decides a duel is seen from close by
	await clear()
	var lord := foe("captain", 1.7)
	await frames(3)
	lv.hud.show_boss(lord)
	var broke := h.guards_broken
	lord.add_posture(60.0)
	await frames(2)
	check("his guard is shown wearing down (%.0f)" % lv.hud._guard.value, lv.hud._guard.value > 50.0 and h.guards_broken == broke)
	lord.add_posture(200.0)
	await frames(12)
	check("when it breaks the camera goes in and the hero is credited", h.guards_broken == broke + 1 and lv.cam._close > 0.2)
	for i in 200:
		await get_tree().process_frame
	check("and comes out again", lv.cam._close == 0.0 and Engine.time_scale == 1.0)
	lord.take_hit({"damage": 9999.0, "source": h, "dir": Vector3.RIGHT})
	for i in 40:
		await get_tree().process_frame
	check("the last blow: close, and nothing over the picture (%.2f)" % lv.hud._vitals.modulate.a, lv.cam._close > 0.9 and lv.hud._vitals.modulate.a < 0.1)
	var wait_until := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < wait_until and lv.hud._vitals.modulate.a < 1.0:
		await get_tree().process_frame
	check("then everything is back (%.2f)" % lv.hud._vitals.modulate.a, lv.hud._vitals.modulate.a > 0.99 and lv.hud._pads.modulate.a > 0.99 if lv.hud._pads else lv.hud._vitals.modulate.a > 0.99)
	print("RESULT %d/%d passed" % [passed, total])
	get_tree().quit()
