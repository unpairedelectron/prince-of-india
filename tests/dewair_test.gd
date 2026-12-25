extends Node
## Dewair: the runner and the beacon, arrows from the wall, the ram and the
## gate, and the turn in the duel with the Kiladar.
## Run: godot --headless --path . --fixed-fps 60 res://tests/dewair_test.tscn

var _ok := 0
var _bad := 0
var lv: Dewair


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
	if lv:
		lv.queue_free()
		await frames(3)
	Dewair.start_at = at
	lv = load("res://scenes/side/dewair.tscn").instantiate()
	add_child(lv)
	await frames(20)


func foes() -> Array:
	return get_tree().get_nodes_in_group("foe3d").filter(func(f): return f.alive())


func clear() -> void:
	lv._pending.clear()
	for f in foes():
		if f != lv.boss:
			f.queue_free()


## Runs until it is so, or `most` frames have gone by.
func until(f: Callable, most: int) -> bool:
	for i in most:
		if f.call():
			return true
		await get_tree().physics_frame
	return false


func _ready() -> void:
	# --- the runner is let go
	await open("")
	await until(func(): return lv._phase == "road", 400)
	clear()
	var hero := lv.hero
	hero.global_position = Vector3(69.0, lv.y(69.0) + 0.1, 0)
	await frames(10)
	check("a picket runs for the beacon", is_instance_valid(lv.runner) and not is_nan(lv.runner.errand))
	var took := 0
	while not lv.alarm and took < 1500:
		clear_but_runner()
		await get_tree().physics_frame
		took += 1
	check("left alone, he lights it", lv.alarm, "%.1f s" % (took / 60.0))
	check("there is time to run him down", took / 60.0 > (Dewair.BEACON_X - 69.0) / Hero3D.RUN + 2.5)
	check("it burns", lv._beacon_fire.size() == 4)

	# --- arrows from above
	hero.hp = 100.0
	hero.stamina = 100.0
	clear()
	Input.action_press("block")
	await frames(20)
	for side in [-1.0, 1.0]:
		hero.rotation.y = -PI * 0.5 * side
		lv._drop_arrow(hero.global_position + Vector3(3.0, 7.0, -9.0), 0.0, 8.0, lv)
		await frames(50)
	Input.action_release("block")
	check("a raised shield stops them whichever way he faces", hero.hp == 100.0, "hp %.0f" % hero.hp)

	# --- the runner is caught
	await open("")
	await until(func(): return lv._phase == "road", 400)
	clear()
	lv.hero.global_position = Vector3(69.0, lv.y(69.0) + 0.1, 0)
	await frames(10)
	lv.runner.take_hit({"damage": 24.0, "dir": Vector3(1, 0, 0), "source": lv.hero})
	lv.runner.take_hit({"damage": 24.0, "dir": Vector3(1, 0, 0), "source": lv.hero})
	await frames(900)
	check("cut down, he lights nothing", not lv.alarm)

	# --- the ram
	await open("gate")
	hero = lv.hero
	await until(func(): return lv._phase == "ram" and lv.ram != null, 200)
	clear()
	hero.global_position = Vector3(182.0, 0.1, 0)
	var x0 := lv.ram.position.x
	lv.foe("soldier", lv.ram.position.x + 3.0, 0.0).set_physics_process(false)
	await frames(60)
	check("the ram waits while there are Mughals at it", lv.ram.position.x == x0)
	clear()
	await frames(60)
	check("and rolls when the way is clear", lv.ram.position.x > x0 + 1.5)
	check("four men work it, all alive", lv.ram.crew.size() == 4 and lv.ram.crew.all(func(w): return not w.fallen))
	lv.ram.position.x = Dewair.GATE_X - 2.0
	hero.global_position.x = Dewair.GATE_X
	check("it reaches the gate", await until(func(): return lv._phase == "gate" and lv.ram.beating, 400))
	var blows := {"n": 0}
	lv.ram.struck.connect(func(): blows.n += 1)
	await until(func(): return lv._wave == 1, 400)
	var head: float = 0.0
	for i in 300:
		await get_tree().physics_frame
		head = maxf(head, -(lv.ram.position.z - 2.6 + lv.ram._log.position.z))
	check("its head meets the doors", absf(head - absf(Dewair.GATE_Z + 0.3)) < 0.45, "%.2f m" % head)

	# --- he falls at the gate
	hero._iframes = 0.0
	hero.state = Hero3D.S.MOVE
	hero.take_hit({"damage": 999.0, "dir": Vector3(1, 0, 0)})
	await frames(300)
	check("he comes back to the same wave", hero.hp > 0.0 and lv._phase == "gate" and lv._wave <= 1 and lv.ram != null, "wave %d" % lv._wave)
	for k in 3000:
		hero.hp = 100.0
		for f in foes():
			f.take_hit({"damage": 9999.0, "dir": Vector3(1, 0, 0)})
		if lv._phase == "yard":
			break
		await get_tree().physics_frame
	check("the court shows through the broken gate", lv._inner_walls.size() == 3 and lv._inner_walls.all(func(w): return w.visible))
	check("the ram struck on time", blows.n >= 5, str(blows.n))
	check("the gate gives way and he goes in", lv._phase == "yard" and hero.global_position.x > Dewair.YARD.x and hero.is_physics_processing())
	check("on the lane again", absf(hero.global_position.z) < 0.01)
	check("his son and three men are with him", lv.band.men.size() == 4 and lv.band.leader in lv.band.men and lv.band.men.all(func(w): return absf(w.foot.x - hero.global_position.x) < 12.0), str(lv.band.men.size()))
	await frames(120)
	check("he can move", hero.input_enabled)

	# --- the duel
	await open("duel")
	hero = lv.hero
	clear()
	await frames(100)
	hero.global_position.x = Dewair.ARENA.x + 6.0
	check("the Kiladar stands to fight", await until(func(): return lv._phase == "boss" and is_instance_valid(lv.boss), 200))
	var boss := lv.boss
	check("the garrison looks on", lv.garrison.size() == 5)
	hero.input_enabled = false
	var hurt := boss.max_hp - 200.0
	boss.take_hit({"damage": hurt, "heavy": true, "dir": Vector3(1, 0, 0)})
	check("at half strength the duel turns", boss.hp == boss.max_hp * 0.5 and boss.hold_off > 0.0)
	await frames(40)
	var h0 := boss.hp
	hero.hp = 100.0
	var least := 100.0
	var swung := false
	for i in 200:
		await get_tree().physics_frame
		if i % 40 == 0:
			boss.take_hit({"damage": 20.0, "heavy": i % 80 == 0, "dir": Vector3(1, 0, 0), "source": hero})
		swung = swung or boss.state in [Foe3D.S.TELEGRAPH, Foe3D.S.ATTACK]
		least = minf(least, hero.hp)
		hero.hp = 100.0
	check("he keeps his shield up and does not strike", boss.hp == h0 and not swung)
	check("archers come out on the gallery", lv.wall_men.size() == 4 and lv.wall_men.all(func(w): return w.foot.y < -10.0))
	check("the Bhils clear them and he comes on again", await until(func(): hero.hp = 100.0; return boss.hold_off <= 0.0, 900))
	check("nobody is left on the gallery", lv.wall_men.all(func(w): return not is_instance_valid(w) or w.fallen))
	boss.take_hit({"damage": 9999.0, "dir": Vector3(1, 0, 0)})
	var laid := 0
	for i in 2200:
		await get_tree().physics_frame
		laid = maxi(laid, lv.garrison.filter(func(w): return is_instance_valid(w) and w._laid != null).size())
		if lv._won:
			break
	check("the garrison lays down its swords", laid == 5, str(laid))
	check("and is spared", lv.garrison.all(func(w): return is_instance_valid(w) and not w.fallen))
	check("Dewair is won", lv._won and MewarCampaign.won("dewair"))
	check("and the ride after the messengers begins", await until(func(): return lv.chase != null and hero.mount == lv.chase.horse, 600))
	Game.progress.side_done = {}
	CampaignMap.just_won = ""
	Game.save_game()
	print("RESULT %d passed, %d failed" % [_ok, _bad])
	get_tree().quit(1 if _bad else 0)


func clear_but_runner() -> void:
	lv.hero.hp = 100.0
	for f in foes():
		if f != lv.runner:
			f.queue_free()
