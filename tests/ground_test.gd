extends Node
## 0.19.0: his bowmen answer the war cry, and the army takes ground.
var good := 0
var all := 0
var lv: SideLevel
var h: Hero3D

func check(t: String, ok: bool) -> void:
	all += 1
	good += int(ok)
	print(("PASS " if ok else "FAIL ") + t)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func sweep(r: float) -> void:
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f.alive() and absf(f.global_position.x - h.global_position.x) < r:
			f.take_hit({"damage": 999.0, "dir": Vector3.RIGHT, "source": h, "heavy": true})

func _ready() -> void:
	get_window().size = Vector2i(320, 180)
	lv = load("res://scenes/side/dewair.tscn").instantiate()
	add_child(lv)
	for i in 500:
		await get_tree().physics_frame
		if lv.hero.input_enabled and lv._phase == "road":
			break
	h = lv.hero
	Input.action_press("move_right")
	for i in 1500:
		await get_tree().physics_frame
		h.hp = 100.0
		sweep(12.0)
		if h.global_position.x > 62.0:
			break
	Input.action_release("move_right")
	await frames(60)
	check("the band is with him", lv._may_advance())

	# ---- the cry is answered
	sweep(30.0)
	await frames(60)
	var line: Array = []
	for k in 3:
		var m := Foe3D.new()
		m.archetype = "minion"
		m.quiet = true
		m.model_path = "res://assets/3d/cast/paidal.glb"
		lv.add_child(m)
		m.global_position = h.global_position + Vector3(6.0 + k * 1.2, 0.05, 0)
		m.hero = h
		line.append(m)
	await frames(5)
	h.veer = Hero3D.MAX_VEER
	Input.action_press("special")
	await frames(2)
	Input.action_release("special")
	await frames(30)
	var rains := lv.get_children().filter(func(c): return c is ArrowRain)
	check("arrows are called on the men further off (%d)" % rains.size(), rains.size() > 0 and rains.all(func(a): return a.ours))
	var hp := h.hp
	await frames(110)
	var hurt := line.filter(func(m): return not is_instance_valid(m) or not m.alive() or m.hp < m.max_hp).size()
	check("and they strike (%d of 3)" % hurt, hurt > 0)
	check("but not him", h.hp >= hp - 0.1 or hurt == 3)
	await frames(200)
	check("the arrows do not stay", lv.get_children().filter(func(c): return c is ArrowRain).is_empty())

	# ---- ground
	lv._planted.clear()
	for c in lv.get_children():
		if c is GroundTaken:                      # from a checkpoint on the way here
			c.free()
	h.hp = 50.0
	var far := Foe3D.new()
	far.archetype = "minion"
	far.quiet = true
	far.model_path = "res://assets/3d/cast/paidal.glb"
	lv.add_child(far)
	far.global_position = h.global_position + Vector3(5.0, 0.05, 0)
	far.hero = h
	await frames(3)
	far._go(Foe3D.S.CHASE)
	far.set_physics_process(false)
	lv._ground_due = h.global_position.x
	await frames(40)
	check("no standard while they still fight for it", lv._planted.is_empty())
	far.set_physics_process(true)
	sweep(14.0)
	for i in 400:
		await get_tree().physics_frame
		sweep(14.0)
		if not lv._planted.is_empty():
			break
	check("when it is quiet it is planted", lv._planted.size() == 1)
	h.hp = 50.0
	await frames(230)
	var poles := lv.get_children().filter(func(c): return c is GroundTaken)
	check("it stands upright on the ground", poles.size() == 1 and poles[0].visible and absf(poles[0].rotation.z) < 0.01 \
		and absf(poles[0].position.y - lv.ground_at(poles[0].position.x, poles[0].position.z)) < 0.06)
	check("he has his breath back (%.0f)" % h.hp, h.hp > 55.0)
	lv._ground_due = h.global_position.x
	await frames(60)
	check("not two of them side by side", lv._planted.size() == 1)
	var was: String = lv._phase
	lv._phase = "boss"
	check("and none in a duel", not lv._may_advance())
	lv._phase = was
	print("RESULT %d/%d passed" % [good, all])
	get_tree().quit()
