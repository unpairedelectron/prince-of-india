extends Node
## The son's battle: the three standards, the charge, the spear, the duel with
## its horsemen, and what a fall does in each.
## Run: godot --headless --path . --fixed-fps 60 res://tests/heir_test.tscn
## (PART=ground|storm|charge|spear|duel runs one part.)

var _ok := 0
var _bad := 0
var lv: Heir


func check(what: String, good: bool, note := "") -> void:
	_ok += int(good)
	_bad += int(not good)
	print(("PASS " if good else "FAIL ") + what + ("" if note == "" else "  (" + note + ")"))


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func let_go() -> void:
	for a in ["attack", "jump", "move_right", "move_left", "block", "dodge", "special"]:
		Input.action_release(a)


func open(at: String) -> void:
	let_go()
	if lv:
		lv.queue_free()
		await frames(3)
	Engine.time_scale = 1.0
	Heir.start_at = at
	lv = load("res://scenes/side/heir.tscn").instantiate()
	add_child(lv)
	await frames(20)


func until(f: Callable, most: int) -> bool:
	for i in most:
		if f.call():
			return true
		await get_tree().physics_frame
	return false


func die() -> void:
	lv.hero.take_hit({"damage": 9999.0, "dir": Vector3.LEFT, "unblockable": true})
	await until(func(): return lv.hero.state == Hero3D.S.DEAD, 30)
	await until(func(): return lv.hero.state != Hero3D.S.DEAD, 600)
	await frames(10)


func nobody() -> void:
	lv._pending.clear()
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f != lv.boss:
			f.queue_free()


func _ready() -> void:
	Game.progress["side_done"] = {}
	Game.settings["difficulty"] = "normal"
	var part := OS.get_environment("PART")
	for p in ["ground", "storm", "charge", "spear", "duel"]:
		if part == "" or part == p:
			await call(p)
	let_go()
	print("RESULT %d passed, %d failed" % [_ok, _bad])
	get_tree().quit(0 if _bad == 0 else 1)


func ground() -> void:
	await open("second")
	var h := lv.hero
	check("he is Amar Singh, with his father's shield", h.model_path.ends_with("amar.glb") and h._model.find_children("*_shield_*", "MeshInstance3D", true, false).any(func(m): return m.visible))
	var kneel := h._anim.get_animation("kneel")
	check("and can kneel as he did", kneel != null and h._model.get_node_or_null(NodePath(str(kneel.track_get_path(0)).get_slice(":", 0))) != null)
	var g: GroundHold = lv.holds[1]
	h.global_position = Vector3(g.x - 1.0, lv.y(g.x) + 0.1, 0)
	nobody()
	for i in 400:
		await get_tree().physics_frame
		nobody()
		h.hp = 100.0
		if g.k > 0.35:
			break
	check("beside their standard it comes down", g.k > 0.35 and g._sent == 1, "%.2f" % g.k)
	await die()
	check("after a fall the ground is all theirs again", g.k < 0.05 and not g.done)
	check("and he is whole at the last place to begin", h.hp == h.MAX_HP and h.global_position.x < g.x - 4.0)
	h.global_position = Vector3(g.x - 1.0, lv.y(g.x) + 0.1, 0)
	for i in 900:
		await get_tree().physics_frame
		if i % 5 == 0:
			nobody()
		h.hp = 100.0
		if g.done:
			break
	check("held to the end, his own flies there", g.done and g._sent == 2)
	Input.action_press("move_right")
	await frames(150)
	check("and the way is open", h.global_position.x > g.x + 5.5, "%.0f of %.0f" % [h.global_position.x, g.x])
	let_go()


func storm() -> void:
	await open("storm")
	var h := lv.hero
	var st := lv.storm
	Input.action_press("move_right")
	await until(func(): return st.on, 600)
	await frames(30)
	await die()
	check("a fall under the arrows: from the start of the open ground, whole", h.global_position.x < Heir.OPEN.x + 1.0 and h.hp == h.MAX_HP and st.flights == 0, "x %.0f" % h.global_position.x)
	# with the shield up whenever they come down
	Input.action_press("move_right")
	var t := 0
	for i in 5000:
		await get_tree().physics_frame
		nobody()
		t = i
		if get_tree().get_nodes_in_group("arrow_rain").any(func(r): return r.falling()):
			Input.action_press("block")
		else:
			Input.action_release("block")
		if st.done:
			break
	check("beneath the shield he comes through", st.done and st.hits == 0, "%d s, %d flights, %d hits, hp %.0f" % [t / 60, st.flights, st.hits, h.hp])
	check("it was a real walk", st.flights >= 4)
	let_go()
	# running, with no shield
	await open("storm")
	h = lv.hero
	st = lv.storm
	Input.action_press("move_right")
	for i in 3000:
		await get_tree().physics_frame
		nobody()
		if st.done or h.state == Hero3D.S.DEAD:
			break
	check("without it, they find him", st.hits >= 2, "%d hits, hp %.0f" % [st.hits, h.hp])
	let_go()


func charge() -> void:
	await open("charge")
	Input.action_press("move_right")
	check("he gets to his horse", await until(func(): return lv._phase == "charge", 1200))
	let_go()
	check("riders go with him", lv.mates.size() == 3)
	for i in 2400:
		await get_tree().physics_frame
		lv.hero.hp = 100.0
		var x := lv.horse.global_position.x
		var near := Heir.STAKES.any(func(s): return s > x and s - x < 5.2)
		if near and i % 6 == 0:
			Input.action_press("jump")
		else:
			Input.action_release("jump")
		if lv._phase != "charge":
			break
	check("over the stakes and through them, to the commander", lv._phase == "meeting", "x %.0f %s" % [lv.horse.global_position.x, lv._phase])
	check("he waits on horseback", await until(func(): return lv._phase == "spear", 1200) and is_instance_valid(lv.ride.foe))


func spear() -> void:
	await open("spear")
	check("they face each other", await until(func(): return lv._phase == "spear", 1500))
	var r := lv.ride
	var throw := func():
		await until(func(): return r._near and not r._cutting and not r._flew, 1500)
		await frames(6)
		Input.action_press("attack")
		await frames(3)
		Input.action_release("attack")
	await throw.call()
	check("the first spear breaks his shield", await until(func(): return r.hits == 1, 200))
	await die()
	check("a fall begins it again: his shield is whole", r.hits == 0 and lv._phase == "spear" and lv.hero.hp == lv.hero.MAX_HP and r.foe._man.find_children("*_LeftForeArm", "MeshInstance3D", true, false).any(func(m): return m.visible))
	await throw.call()
	await until(func(): return r.hits == 1, 200)
	await throw.call()
	check("the second takes him out of the saddle", await until(func(): return lv._phase == "falling", 300))
	check("and they meet on foot", await until(func(): return lv._phase == "boss", 1500) and lv.hero.mount == null and is_instance_valid(lv.boss))
	check("two rides are the deed", lv.deed_done())
	check("he begins the duel whole", lv.hero.hp == lv.hero.MAX_HP)


func duel() -> void:
	await open("duel")
	check("the duel is on", lv._phase == "boss")
	var b := lv.boss
	var h := lv.hero
	check("his own element and style", b.element == "night" and SideHud.style_of(b).contains("Eclipse"))
	b.hold_off = 0.0
	b._cool = 99.0
	b.hp = b.max_hp * 0.5
	b.tricks.wait = 99.0
	h.global_position.x = b.global_position.x - 5.0
	b.tricks.begin("riders")
	var saw := [0]
	var caught := [0]
	b.tricks.caught.connect(func(k): caught[0] += int(k == "riders"))
	for i in 500:
		await get_tree().physics_frame
		b._cool = 99.0
		h.hp = 100.0
		saw[0] = maxi(saw[0], b.tricks._riders.size())
	check("horsemen come through, and hit a man who stands there", saw[0] > 0 and caught[0] > 0, "%d, %d" % [saw[0], caught[0]])
	b.hp = 200.0
	await die()
	check("after a fall he is whole", is_instance_valid(b) and b.hp == b.max_hp and h.hp == h.MAX_HP and lv._phase == "boss", "%.0f of %.0f" % [b.hp, b.max_hp])
	h.global_position.x = b.global_position.x - 2.0
	b.hp = b.max_hp * 0.05
	b._told_end = true
	await frames(5)
	Input.action_press("special")
	await frames(3)
	Input.action_release("special")
	check("Sunset ends it for the son too", await until(func(): return lv._phase == "won", 600))
	check("the chapter is won, and a last page follows", await until(func(): return lv._done, 2400) and MewarCampaign.won("heir") and lv.hud.last_page == "next")
