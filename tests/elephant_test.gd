extends Node
## Man Singh's elephant at Haldighati: how it comes, the lash of its trunk, the
## leap onto its brow, the two spears, and what follows.
## Run: godot --headless --path . --fixed-fps 60 res://tests/elephant_test.tscn
## (PART=come|shield|brow|after|fall runs one part.)

var _ok := 0
var _bad := 0
var lv: Haldighati


func check(what: String, good: bool, note := "") -> void:
	if good:
		_ok += 1
	else:
		_bad += 1
	print(("PASS " if good else "FAIL ") + what + ("" if note == "" else "  (" + note + ")"))


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func until(f: Callable, most: int) -> bool:
	for i in most:
		if f.call():
			return true
		await get_tree().physics_frame
	return false


func let_go() -> void:
	for a in ["attack", "jump", "move_right", "move_left", "block", "dodge", "interact"]:
		Input.action_release(a)


func tap(a: String) -> void:
	Input.action_press(a)
	await frames(3)
	Input.action_release(a)


## The chapter, as far as the first ride at the elephant.
func open(ride := true) -> void:
	let_go()
	if lv:
		lv.queue_free()
		await frames(3)
	Haldighati.start_at = "elephant"
	WarPrizes.win("khan_tegha")                    # taken before: no walk to it
	lv = load("res://scenes/side/haldighati.tscn").instantiate()
	add_child(lv)
	await until(func(): return lv._phase == "elephant", 1500)
	if ride:
		await until(func(): return lv.bout != null, 1500)


## Rides until the elephant does `what`; false if it never comes to it.
func pass_of(what: String) -> bool:
	return await until(func(): return lv.bout.state == ElephantDuel.RIDE and lv.bout.plan() == what, 3000)


func prompt() -> String:
	return lv.hud._prompt.text


func _come() -> void:
	await open(false)
	var e := lv.elephant
	check("it comes when the Khan's men have come over", e != null and e.x > 485.0 and lv.khan_men.all(func(w): return w.side == "mewar"))
	check("a driver on its neck, Man Singh in the howdah", e.driver != null and e.lord != null
		and absf(e.driver.global_position.x - e.x + 1.6) < 0.4 and absf(e.lord.global_position.y - lv.y(e.x) - 2.95) < 0.35,
		"driver %.2f m ahead, floor of the howdah %.2f m up" % [e.x - e.driver.global_position.x, e.lord.global_position.y])
	check("the player looks on", not lv.hero.input_enabled)
	check("Chetak comes and Pratap mounts", await until(func(): return lv.hero.mount == lv.chetak, 700))
	check("the picture goes to the elephant", await until(func(): return absf(lv.cam.global_position.x - e.x) < 8.0, 400))
	check("it stops and bars the way", await until(func(): return lv.bout != null, 900) and absf(e.x - Haldighati.STAND) < 1.2 and e.speed < 0.1, "x %.1f" % e.x)
	check("then the player rides", lv.hero.input_enabled and lv.chetak.global_position.x < 452.0)
	check("no sword is bound to its trunk", e._model.find_child("Blade", true, false) == null and e._tip != null)
	check("its strength is shown, all of it", lv.hud._boss == e and lv.hud._boss_box.visible and e.hp == e.max_hp)
	check("a spear is in his hand, his sword is not", lv.bout.spear != null and not lv.hero._model.find_children("*_tegha_*", "MeshInstance3D", true, false)[0].visible)
	await frames(20)
	var hand := lv.bout.spear.global_position.distance_to(lv.hero.global_position + Vector3(0, 1.2, 0))
	check("and it goes with his hand", hand < 1.0, "%.2f m from his middle" % hand)
	check("his men stay back", lv.band.men.size() >= 7 and lv.band.men.all(func(w): return w.foot.x < 456.0) and not lv.band.may_help)
	check("no foot soldier is in the way", get_tree().get_nodes_in_group("foe3d").filter(func(f): return f.alive()).is_empty())


func _shield() -> void:
	await open()
	var b := lv.bout
	var hero := lv.hero
	check("he is warned in time", await until(func(): return prompt() == "RAISE SHIELD!", 600) and b.gap() > 9.0, "%.1f m away" % b.gap())
	Input.action_press("block")
	check("the trunk meets the shield", await until(func(): return b.blocked == 1, 200))
	Input.action_release("block")
	check("and he is unhurt, the elephant is not", hero.hp == hero.MAX_HP and lv.elephant.hp == lv.elephant.max_hp - ElephantDuel.BOSS, "%.0f, %.0f" % [hero.hp, lv.elephant.hp])
	var reach: float = lv.elephant.x - lv.elephant.tip().x
	check("the trunk itself reaches him", reach > 4.0, "%.1f m" % reach)
	check("Chetak backs off for another run", await until(func(): return lv.chetak.speed < -2.0, 200))
	check("not out of the picture", await until(func(): return b.state == ElephantDuel.RIDE, 500) and lv.chetak.global_position.x > 445.0, "x %.1f" % lv.chetak.global_position.x)
	# the next one is open; let it pass, and meet the trunk without the shield
	check("it comes round to the trunk again", await pass_of("open") and await pass_of("sweep"))
	var hp := hero.hp
	check("without the shield it hurts", await until(func(): return hero.hp < hp, 600), "-%.0f" % (hp - hero.hp))
	check("but does not end him", hero.hp > 55.0)
	check("the shield is never needed when it trumpets", b.missed == 1 and hp == hero.MAX_HP)


func _brow() -> void:
	await open()
	var b := lv.bout
	var hero := lv.hero
	var tapped := lv.chetak.global_position.y
	await tap("jump")
	check("JUMP too soon does nothing", b.state == ElephantDuel.RIDE and absf(lv.chetak.global_position.y - tapped) < 0.4)
	await tap("attack")
	check("nor does ATTACK", hero.state != Hero3D.S.ATTACK and not b.thrown)
	Input.action_press("block")
	await pass_of("open")
	Input.action_release("block")
	check("it trumpets, and he is told", await until(func(): return prompt().begins_with("JUMP"), 600), "%.1f m away, time x%.2f" % [b.gap(), Engine.time_scale])
	check("time slows for it", Engine.time_scale < 0.5)
	check("no jump: Chetak shies, unhurt", await until(func(): return b.missed == 1, 300) and hero.hp == hero.MAX_HP and Engine.time_scale == 1.0)
	# round again, and up
	Input.action_press("block")
	await until(func(): return b.passes == 4, 3000)
	Input.action_release("block")
	await until(func(): return prompt().begins_with("JUMP"), 600)
	await tap("jump")
	check("JUMP: up he goes", await until(func(): return prompt().begins_with("ATTACK"), 400))
	var c := lv.chetak
	var hoof: float = lv.elephant.brow().x - c.global_position.x
	check("his hooves are on its brow", hoof > 0.35 and hoof < 0.9 and c.global_position.y > lv.y(c.global_position.x) + 0.2 and lv.elephant.brow().y < 2.1,
		"%.2f m before him, %.2f m up" % [hoof, lv.elephant.brow().y])
	check("the spear is raised", await until(func(): return b.spear.aim > 0.95, 60))
	check("no throw: he is shaken off, unhurt", await until(func(): return b.state == ElephantDuel.BACK, 500) and hero.hp == hero.MAX_HP and not c.held)
	check("he stands on the ground again, level", await until(func(): return c.is_on_floor(), 60) and absf(c._model.rotation.x) < 0.01)
	# the next open one
	Input.action_press("block")
	await until(func(): return b.passes == 6, 4000)
	Input.action_release("block")
	await until(func(): return prompt().begins_with("JUMP"), 900)
	await tap("jump")
	await until(func(): return prompt().begins_with("ATTACK"), 400)
	var driver := lv.elephant.driver
	await tap("attack")
	check("ATTACK: the first spear flies", await until(func(): return b.spear.flying, 60))
	check("it stops in the howdah: the driver still sits", await until(func(): return b.state == ElephantDuel.BACK, 500) and lv.elephant.driver == driver and b.ups == 1)
	check("it has cost the elephant much", lv.elephant.hp < 80.0, "%.0f of 200" % lv.elephant.hp)
	check("he takes another spear", await until(func(): return b.state == ElephantDuel.RIDE and is_instance_valid(b.spear) and not b.spear.flying, 500) and hero._ride.spear == 1.0)
	Input.action_press("block")
	await until(func(): return b.passes == 9, 4000)
	Input.action_release("block")
	await until(func(): return prompt().begins_with("JUMP"), 900)
	await tap("jump")
	await until(func(): return prompt().begins_with("ATTACK"), 400)
	await tap("attack")
	check("ATTACK: the second spear flies", await until(func(): return b.spear.flying, 60))
	check("Man Singh ducks", lv.elephant.ducked)
	check("the driver falls", await until(func(): return lv.elephant.driver == null, 120) and is_instance_valid(driver))
	check("to the ground, on the far side", await until(func(): return is_instance_valid(driver) and driver.global_position.y < lv.gy(driver.global_position.x, -2.3) + 0.05, 200) and driver.global_position.z < -2.0)
	check("Man Singh lives", is_instance_valid(lv.elephant.lord))


func _after() -> void:
	await open()
	var b := lv.bout
	b.passes = 1                                   # straight to the open one, and the last spear
	b.ups = 1
	await until(func(): return prompt().begins_with("JUMP"), 900)
	await tap("jump")
	await until(func(): return prompt().begins_with("ATTACK"), 400)
	await tap("attack")
	check("a tusk wounds Chetak", await until(func(): return lv.chetak.wounded, 300))
	check("time runs as before", Engine.time_scale == 1.0)
	check("his sword is back in his hand", lv.hero._model.find_children("*_tegha_*", "MeshInstance3D", true, false)[0].visible and lv.hero._ride.spear == 0.0)
	var e := lv.elephant
	check("the elephant turns and goes", await until(func(): return not is_instance_valid(e) or e.leaving, 300))
	# then the last stand: ring_test looks at it closely, here it is only gone through
	check("they close in on him", await until(func(): return lv._phase == "ring" and lv.ring != null and lv.ring.fighting, 1800))
	check("on foot, for the last stand", lv.hero.mount == null)
	for i in 9000:
		lv.hero.hp = lv.hero.MAX_HP
		for f in get_tree().get_nodes_in_group("foe3d"):
			if f.alive() and f.get_meta("age", 0) > 40:
				f.take_hit({"damage": 200.0, "dir": Vector3(1, 0, 0)})
			f.set_meta("age", f.get_meta("age", 0) + 1)
		await get_tree().physics_frame
		if lv._phase == "escape":
			break
	check("the way out is open", await until(func(): return lv._phase == "escape" and lv.hero.input_enabled, 900))
	check("the elephant is off the lane", not is_instance_valid(e) or e.z < -4.0, "gone" if not is_instance_valid(e) else "z %.1f" % e.z)
	check("he is still in the saddle, and whole", lv.hero.mount == lv.chetak and lv.hero.hp == lv.hero.MAX_HP)
	check("ATTACK is the sword again", not lv.hero.instead_of_cut.is_valid() and not lv.chetak.instead_of_jump.is_valid())
	check("his men hold the pass", lv.band.men.is_empty() and lv.get_children().filter(func(n): return n is Clash).size() >= 3)
	var worst := 0.0
	var seen := 0
	for i in 2400:
		await get_tree().physics_frame
		if is_instance_valid(e):
			seen = i
			worst = maxf(worst, 1.6 - absf(e.z - lv.chetak.global_position.z)) if absf(e.x - lv.chetak.global_position.x) < 3.5 else worst
		Input.action_release("attack")
		if i % 12 < 3:
			Input.action_press("attack")
		if lv._leap_window:
			Input.action_press("jump")
		if lv._done:
			break
	check("they never ride into the elephant", worst <= 0.0)
	check("it is gone when it is out of sight", not is_instance_valid(e), "after %.1f s" % (seen / 60.0))
	check("he leaps the stream and the chapter ends", lv._done and lv.chetak.global_position.x > Haldighati.STREAM.y)
	let_go()


func _fall() -> void:
	await open()
	var hero := lv.hero
	hero.hp = 10.0
	lv.elephant.hp = 60.0
	lv.bout.ups = 1
	check("a blow can end him", await until(func(): return hero.state == Hero3D.S.DEAD, 900))
	check("he is back before it, in the saddle", await until(func(): return hero.state != Hero3D.S.DEAD and hero.mount == lv.chetak, 600))
	await frames(40)
	check("whole, the spear in his hand", hero.hp == hero.MAX_HP and hero._ride.spear == 1.0 and is_instance_valid(lv.bout.spear))
	check("and the elephant is as strong as at the beginning", lv.elephant.hp == lv.elephant.max_hp and lv.bout.ups == 0 and lv.bout.passes == 0)
	check("and rides again", lv.bout.state == ElephantDuel.RIDE and Engine.time_scale == 1.0 and await until(func(): return lv.chetak.speed > 8.0, 200))
	# a fall while time is slowed must not leave it so
	hero.hp = hero.MAX_HP
	lv.bout.passes = 1
	await until(func(): return prompt().begins_with("JUMP"), 900)
	hero.take_hit({"damage": 999.0, "dir": Vector3(-1, 0, 0), "unblockable": true})
	check("a fall in the slow moment: time runs again", await until(func(): return hero.state != Hero3D.S.DEAD and hero.mount == lv.chetak, 900) and Engine.time_scale == 1.0)
	check("and the scene can still be won", await until(func(): return prompt().begins_with("JUMP") or prompt().begins_with("RAISE"), 900))


func _ready() -> void:
	var part := OS.get_environment("PART")
	for p in {"come": _come, "shield": _shield, "brow": _brow, "after": _after, "fall": _fall}:
		if part == "" or part == p:
			print("-- ", p)
			await {"come": _come, "shield": _shield, "brow": _brow, "after": _after, "fall": _fall}[p].call()
	let_go()
	Haldighati.start_at = ""
	Engine.time_scale = 1.0
	print("RESULT %d passed, %d failed" % [_ok, _bad])
	get_tree().quit(1 if _bad else 0)
