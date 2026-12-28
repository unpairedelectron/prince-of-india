extends Node
## Udaipur: arrows and boarders on the lake, the chained boats, the barred gate,
## the roofs, the court and the duel with the Faujdar.
## Run: godot --headless --path . --fixed-fps 60 res://tests/udaipur_test.tscn
## (PART=lake|boats|ghat|roofs|court|duel runs one part.)

var _ok := 0
var _bad := 0
var lv: Udaipur


func check(what: String, good: bool, note := "") -> void:
	if good:
		_ok += 1
	else:
		_bad += 1
	print(("PASS " if good else "FAIL ") + what + ("" if note == "" else "  (" + note + ")"))


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func open(at: String) -> void:
	for a in ["attack", "jump", "move_right", "move_left", "block", "dodge"]:
		Input.action_release(a)
	if lv:
		lv.queue_free()
		await frames(3)
	Udaipur.start_at = at
	lv = load("res://scenes/side/udaipur.tscn").instantiate()
	add_child(lv)
	await frames(20)


func foes() -> Array:
	return get_tree().get_nodes_in_group("foe3d").filter(func(f): return f.alive())


func until(f: Callable, most: int) -> bool:
	for i in most:
		if f.call():
			return true
		await get_tree().physics_frame
	return false


func put(x: float) -> void:
	lv.hero.global_position = Vector3(x, lv.y(x) + 0.05, 0)
	lv.hero.velocity = Vector3.ZERO


## One of the garrison, as the chapter itself brings him in, awake even with no
## screen to be seen on.
func man(arch: String, x: float) -> Foe3D:
	var f := lv.foe(arch, x, lv.y(x))
	lv.spawned(f)
	for vis in f.find_children("*", "VisibleOnScreenEnabler3D", true, false):
		vis.free()
	f.process_mode = Node.PROCESS_MODE_INHERIT
	return f


func clear(from: float, to: float) -> void:
	lv._pending = lv._pending.filter(func(p): return p[0] < from or p[0] > to)
	for f in foes():
		if f.global_position.x > from and f.global_position.x < to and f != lv.boss:
			f.queue_free()


func swing() -> void:
	Input.action_press("attack")
	await frames(3)
	Input.action_release("attack")
	await frames(24)


func ready_part(p: String) -> bool:
	return OS.get_environment("PART") in ["", p]


func _ready() -> void:
	if ready_part("lake"):
		await _lake()
	if ready_part("boats"):
		await _boats()
	if ready_part("ghat"):
		await _ghat()
	if ready_part("roofs"):
		await _roofs()
	if ready_part("court"):
		await _court()
	if ready_part("duel"):
		await _duel()
	print("RESULT %d/%d passed" % [_ok, _ok + _bad])
	get_tree().quit()


func _lake() -> void:
	await open("")
	check("the shore is far off at first", lv.slide > 60.0)
	check("his son and his men are in the boat with him", lv.band.men.size() >= 3 and lv.band.men.all(func(w): return w.foot.x > 0.5 and w.foot.x < 12.5))
	await until(func(): return lv._phase == "lake", 900)
	var far := lv.slide
	await frames(120)
	check("the shore comes nearer", lv.slide < far - 1.0)
	check("he is told to raise his shield before the arrows come", await until(func(): return lv.hud._prompt.text.begins_with("SHIELD"), 900) and lv._shafts.is_empty())
	Input.action_press("block")
	lv.hero.hp = 100.0
	await until(func(): return lv._shafts.size() > 3, 200)
	await frames(200)
	check("behind his shield he is not hurt", lv.hero.hp >= 99.0, "%.0f" % lv.hero.hp)
	Input.action_release("block")
	check("arrows that miss go into the water, none stay", await until(func(): return lv._shafts.all(func(s): return not is_instance_valid(s) or s.has_meta("spent")), 400))
	check("a boat comes alongside", await until(func(): return is_instance_valid(lv._raider), 900))
	var boat: Node3D = lv._raider
	check("her men stay aboard until she is there", foes().size() == 3 and foes().all(func(f): return not f.is_physics_processing()))
	var leapt := await until(func(): return foes().any(func(f): return f.is_physics_processing() and f.global_position.x < 12.5), 900)
	check("then they leap across, one after another", leapt and boat.position.x < 19.5, "%.1f" % boat.position.x)
	var crossed := func(): return lv._riders.is_empty() and foes().all(func(f): return f.is_physics_processing())
	lv.hero._iframes = 99.0
	await until(crossed, 900)
	check("all of them", crossed.call())
	check("nobody walks off the deck", foes().all(func(f): return f.global_position.x > 0.5 and f.global_position.x < 12.9 and f.global_position.y > 0.7))
	for f in foes():
		f.take_hit({"damage": 500.0, "dir": Vector3.LEFT})
	check("when they are beaten she drifts away", await until(func(): return not is_instance_valid(boat) or boat.position.x < 0.0, 1200))


func _boats() -> void:
	await open("boats")
	check("three boats are chained across the landing", lv._naya.size() == 3 and lv._phase == "boats")
	await until(func(): return foes().size() >= 2, 300)
	clear(0, 48)
	await frames(5)
	put(11.0)
	lv.hero.hp = 100.0
	Input.action_press("move_right")
	var jumped := false
	for i in 200:
		if lv.hero.global_position.x > 12.1 and not jumped:
			jumped = true
			Input.action_press("jump")
		await frames(1)
		if lv.hero.global_position.x > 16.0:
			break
	Input.action_release("jump")
	check("he can jump the gap", lv.falls == 0 and lv.hero.global_position.x >= 16.0 and lv.hero.global_position.y > 0.8, "%.1f" % lv.hero.global_position.x)
	Input.action_release("move_right")
	clear(0, 48)
	put(23.0)
	await frames(3)
	Input.action_press("move_right")
	var wet := await until(func(): return lv.falls == 1, 200)
	Input.action_release("move_right")
	check("if he walks off the end he falls in", wet)
	await until(func(): return not lv._wet, 300)
	check("his men pull him out: he loses a little and goes on", lv.hero.hp >= 85.0 and lv.hero.hp < 100.0 and lv.hero.global_position.y > 0.7 and lv.hero.global_position.x < 23.8 and lv.hero._model.visible, "%.0f hp at %.1f" % [lv.hero.hp, lv.hero.global_position.x])
	var f := man("minion", 33.5)
	await frames(4)
	put(31.8)
	f.take_hit({"damage": 500.0, "dir": Vector3.RIGHT, "heavy": true})
	check("a man struck down at the edge goes overboard", await until(func(): return lv.overboard == 1, 240))
	var g := man("minion", 30.0)
	await frames(4)
	put(40.0)
	await frames(240)
	check("a man does not walk off his own boat after him", not is_instance_valid(g) or (g.global_position.x < 35.1 and g.global_position.y > 0.7))
	clear(0, 48)
	await until(func(): return lv.band.men.all(func(w): return w.foot.x > 26.0), 900)
	check("his men come over the gaps with him", lv.band.men.all(func(w): return w.foot.x > 26.0))
	put(lv.CHAIN_X)
	check("he is told to cut the chain", await until(func(): return lv.hud._prompt.text.begins_with("ATTACK"), 400))
	var before := lv.band.men.size()
	for i in 12:
		if lv.cuts < 3:
			put(lv.CHAIN_X)
			await swing()
	check("three cuts and it parts", lv.cuts == 3 and lv._phase == "landing", str(lv.cuts))
	check("the other boats land and their men join him", await until(func(): return lv.band.men.size() >= before + 6, 700), "%d, then %d" % [before, lv.band.men.size()])


func _ghat() -> void:
	await open("ghat")
	check("more of them than of his", lv._foes(49.0, 92.0) + lv.band._rivals.filter(func(r): return not r[4]).size() > lv.band.men.size() + 1,
		"%d against %d" % [lv._foes(49.0, 92.0) + lv.band._rivals.filter(func(r): return not r[4]).size(), lv.band.men.size() + 1])
	clear(48, 92)
	for r in lv.band._rivals:
		r[4] = true
	put(70.0)
	await until(func(): return lv._foes(50.0, 92.0) == 0, 200)
	put(Udaipur.GATE.x)
	check("the gate is barred, and his son goes to it", await until(func(): return lv._phase == "gate", 400))
	check("he is sent by the roofs", await until(func(): return lv._phase == "roofs", 900) and lv.hero.is_physics_processing())
	check("two of his men go with him, the rest stay", lv.band.men.size() == 2 and lv._gaters.size() >= 3, "%d and %d" % [lv.band.men.size(), lv._gaters.size()])
	check("nobody stands idle at the gate", lv._gaters.all(func(w): return w.posed))


func _roofs() -> void:
	await open("awning")
	check("men rest under the awning and do not see him", await until(func(): return lv._under.size() == 4, 200) and lv._under.all(func(f): return not f.is_physics_processing()))
	clear(120, 134)
	put(Udaipur.ROPE_X)
	check("he is told to cut the rope", await until(func(): return lv.hud._prompt.text.begins_with("ATTACK"), 300))
	for i in 5:
		if not lv.cut_rope:
			put(Udaipur.ROPE_X)
			await swing()
	check("the awning comes down on them", lv.cut_rope and lv._under.all(func(f): return f.state == Foe3D.S.STAGGER and f.is_physics_processing()))
	await frames(40)
	check("and lies on the floor with them under it", lv._awning.material_override.get_shader_parameter("drop") > 0.99 and lv._under.any(func(f): return not f._model.visible))
	for f in lv._under:
		for vis in f.find_children("*", "VisibleOnScreenEnabler3D", true, false):
			vis.free()
		f.process_mode = Node.PROCESS_MODE_INHERIT
	lv.hero._iframes = 99.0
	check("they get out from under it in the end", await until(func(): return lv._under.all(func(f): return not is_instance_valid(f) or not f.alive() or f._model.visible), 900))
	await open("awning")
	await until(func(): return lv._under.size() == 4, 200)
	put(136.0)
	await frames(30)
	check("without the trick they simply fight him", lv._under.all(func(f): return f.is_physics_processing()))
	Champion.dismiss(lv)
	for x in [110.0, 122.4, 169.6, 182.0]:
		clear(100, 200)
		put(x)
		lv.hero.hp = 100.0
		var was := lv.falls
		Input.action_press("move_right")
		for i in 120:
			if lv.over_gap(lv.hero.global_position.x + 0.45):
				Input.action_press("jump")
			await frames(1)
			if lv.hero.global_position.x > x + 4.6:
				break
		Input.action_release("move_right")
		Input.action_release("jump")
		check("the gap after %.0f can be jumped" % x, lv.falls == was and lv.hero.global_position.x > x + 4.0, "%.1f" % lv.hero.global_position.x)
	put(122.9)
	await frames(2)
	Input.action_press("move_right")
	var fell := await until(func(): return lv._wet, 200)
	Input.action_release("move_right")
	await until(func(): return not lv._wet, 300)
	check("a fall between the houses costs him little", fell and lv.hero.hp > 80.0 and lv.hero.global_position.y > 8.0, "%.0f" % lv.hero.hp)


func _court() -> void:
	await open("court")
	put(204.0)
	check("he holds the court with two men at first", await until(func(): return lv._phase == "court", 100) and lv.band.men.size() <= 2 and lv._foes(Udaipur.COURT.x, Udaipur.COURT.y) >= 5)
	lv.hero._iframes = 99.0
	await frames(330)
	clear(200, 236)
	check("then the gate goes down", await until(func(): return lv._phase == "together", 700) and lv._doors.all(func(d): return is_instance_valid(d)))
	await frames(60)
	check("the doors stand open and his son comes through", absf(lv._doors[0].rotation.y) > 1.5 and is_instance_valid(lv.band.leader) and lv.band.leader.who == "amar")
	check("still more of them than of his", lv._foes(200.0, 236.0) > lv.band.men.size() + 1, "%d against %d" % [lv._foes(200.0, 236.0), lv.band.men.size() + 1])
	clear(200, 236)
	check("with the court clear a man is off over the roofs with a torch", await until(func(): return lv._phase == "chase", 200) and lv._walls.is_empty())
	check("and Pratap after him (tests/chase_test has the rest)", await until(func(): return lv.chase.going, 600) and lv.hero.global_position.x > 470.0)


func _duel() -> void:
	await open("duel")
	put(Udaipur.ARENA.x + 5.0)
	check("the Faujdar waits on the terrace", await until(func(): return lv._phase == "boss", 200) and is_instance_valid(lv.boss))
	var boss := lv.boss
	check("the duel is his alone", not lv.band.may_help)
	check("a broad steel shield, and no second sword yet", boss._model.find_children("*_twin_*", "MeshInstance3D", true, false).all(func(m): return not m.visible) and boss.guards == 5)
	boss.set_physics_process(false)
	var hero := lv.hero
	boss.state = Foe3D.S.CHASE
	var had: float = boss.hp
	var word: String = boss.take_hit({"damage": 10.0, "dir": Vector3.RIGHT, "source": hero})
	check("a light cut rings on the shield", word in ["guarded", "absorbed"] and boss.hp > had - 6.0, word)
	boss.state = Foe3D.S.CHASE
	boss.hp = 262.0
	boss.take_hit({"damage": 30.0, "heavy": true, "dir": Vector3.RIGHT})
	await frames(5)
	check("half beaten, he throws the shield down", is_instance_valid(lv._shield) and boss.guards == 1)
	check("and draws a second sword", boss._model.find_children("*_twin_*", "MeshInstance3D", true, false).any(func(m): return m.visible))
	boss.set_physics_process(true)
	hero.hp = 0.0
	hero._die() if hero.has_method("_die") else hero.take_hit({"damage": 999.0, "dir": Vector3.LEFT, "unblockable": true})
	await until(func(): return hero.state != Hero3D.S.DEAD and hero.hp > 0.0, 900)
	check("if Pratap falls the duel begins again, against all his strength", lv._phase == "boss" and boss.alive() and boss.hp >= boss.max_hp - 0.1 and hero.global_position.x > Udaipur.ARENA.x)
	hero._iframes = 99.0
	boss.take_hit({"damage": 9999.0, "heavy": true, "dir": Vector3.RIGHT})
	check("he is beaten", await until(func(): return lv._phase == "won", 60))
	check("the shield is taken up from where it lies", await until(func(): return WarPrizes.owned("faujdar_dhal"), 1500))
	check("the garrison gives up its swords and is let go", await until(func(): return lv.garrison.all(func(w): return not is_instance_valid(w) or w.foot.x > Udaipur.ARENA.y + 2.0), 1500))
	check("then the lamps are lit on the lake", await until(func(): return lv._lamps.get_shader_parameter("lit") != null and lv._lamps.get_shader_parameter("lit") > 0.99, 1500) and lv.get_node("Lamps").visible)
	check("his banners fly", lv._flags.back().get_shader_parameter("ours") == 1.0)
	check("the city is won", await until(func(): return lv._done, 900) and MewarCampaign.won("udaipur"))
	check("then the road goes on", CampaignMap.just_won == "udaipur")
