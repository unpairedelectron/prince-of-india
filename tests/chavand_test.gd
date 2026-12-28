extends Node
## Chavand: the beacons, the palisade with its ropes and torches, the camp, the
## commander on horseback and on foot, and the walk at the end.
## Run: godot --headless --path . --fixed-fps 60 res://tests/chavand_test.tscn
## (PART=ride|log|rope|torch|waves|camp|joust|duel|after runs one part.)

var _ok := 0
var _bad := 0
var lv: Chavand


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
	Chavand.start_at = at
	lv = load("res://scenes/side/chavand.tscn").instantiate()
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


## Awake even with no screen to be seen on.
func wake(f: Foe3D) -> Foe3D:
	for vis in f.find_children("*", "VisibleOnScreenEnabler3D", true, false):
		vis.free()
	f.process_mode = Node.PROCESS_MODE_INHERIT
	return f


func man(arch: String, x: float) -> Foe3D:
	return wake(lv.foe(arch, x, lv.y(x)))


func swing() -> void:
	Input.action_press("attack")
	await frames(3)
	Input.action_release("attack")


## No attack running, nobody about, only what the test puts there.
func quiet(archers := false) -> void:
	lv._token += 1
	if not archers:                 # they shoot the man with the torch first of all
		for w in lv.bows:
			w.queue_free()
		lv.bows.clear()
	for f in foes():
		f.queue_free()
	for w in lv.band.men:
		w.queue_free()
	lv.band.men.clear()
	lv.band.may_help = false
	await frames(3)


func _ready() -> void:
	seed(5)
	var parts := {"ride": ride, "log": log_, "rope": rope, "torch": torch, "waves": waves, "camp": camp, "joust": joust, "duel": duel, "after": after}
	var only := OS.get_environment("PART")
	for p in parts:
		if only == "" or only == p:
			await (parts[p] as Callable).call()
	print("RESULT %d passed, %d failed" % [_ok, _bad])
	get_tree().quit()


func ride() -> void:
	await open("")
	check("it is not Chetak that he rides", lv.bay != null and lv.bay.coat == "bay" and lv.hero.mount == lv.bay)
	check("the ride starts by itself", await until(func(): return lv._phase == "ride" and lv.bay.speed > 5.0, 500))
	var sk: Skeleton3D = lv.hero._model.find_child("Skeleton3D", true, false)
	check("the torch is in his hand, not in the air", lv._torch != null and lv._torch.get_parent() == sk and lv._torch.gap < 0.01, "%.3f m" % lv._torch.gap)
	check("and burns over his shoulder, clear of the horse", lv._torch.tip().y > lv.hero.global_position.y + 1.8 and lv._torch.tip().x - lv.hero.global_position.x < 0.9, str(lv._torch.tip() - lv.hero.global_position))
	lv._pending.clear()
	lv.bay.obstacles.clear()
	for x in lv.LOGS:
		lv._logs[x].collision_layer = 0
	await until(func(): return lv.bay.global_position.x > lv.BEACONS[0] - 5.0, 900)
	check("near a beacon he is told how to light it", lv._hint.contains("beacon"))
	await swing()
	check("a swing beside it lights it", lv.lit == 1 and lv._beacons[lv.BEACONS[0]])
	await until(func(): return lv.bay.global_position.x > lv.BEACONS[1] + 8.0, 1200)
	check("ridden past, the watchman lights it instead", lv.lit == 1 and lv._beacons[lv.BEACONS[1]])
	check("the ride ends at the pass", await until(func(): return lv._phase == "arrive", 1800))
	check("each beacon brings an archer to the palisade", lv.bows.size() == 1 + lv.lit, "%d" % lv.bows.size())
	check("he goes on foot from here", await until(func(): return lv.hero.mount == null and lv._phase == "hold", 700))
	check("with Amar Singh and three men", lv.band.men.size() == 4 and lv.band.men[0].who == "amar")


func log_() -> void:
	await open("")
	await until(func(): return lv._phase == "ride", 500)
	lv._pending.clear()
	var x: float = lv.LOGS[0]
	check("a fallen tree stops a horse that does not jump", await until(func(): return lv.bay.global_position.x > x - 6.0 and lv.bay.speed < 1.0, 700) and lv.bay.global_position.x < x)
	check("after the third time it is dragged aside", await until(func(): return not lv.bay.obstacles.has(x), 2400))
	check("and he gets by", await until(func(): return lv.bay.global_position.x > x + 6.0, 900))
	await until(func(): return lv.bay.global_position.x > lv.LOGS[1] - 5.2, 1500)
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	check("the next one he clears with a jump", await until(func(): return lv.bay.global_position.x > lv.LOGS[1] + 4.0, 200) and lv.bay.obstacles.has(lv.LOGS[1]))


func rope() -> void:
	await open("pass")
	await quiet()
	var c: Dictionary = lv._cribs[0]
	put(lv.POSTS[0])
	await frames(5)
	check("with nobody below he is told to wait", lv._hint.contains("Wait"))
	await swing()
	await frames(20)
	check("and the rope holds", not c.cut)
	await frames(40)
	var under: Array = [man("minion", c.x - 1.0), man("minion", c.x + 1.5), man("soldier", c.x + 0.4)]
	var away := man("soldier", c.x + 9.0)
	for f in under + [away]:
		f.hold_off = 9.0
		f.set_physics_process(false)
	await frames(40)
	put(lv.POSTS[0])
	lv.hero.rotation.y = PI * 0.5
	check("with men below he may cut it", await until(func(): return lv._hint.contains("cut the rope"), 60))
	await swing()
	await frames(12)
	check("a blow cuts the rope", c.cut and not c.rope.visible)
	await frames(100)
	check("the rocks catch those below and nobody else", under.all(func(f): return not is_instance_valid(f) or not f.alive()) and away.alive(), "%d" % lv.under_rocks)
	check("he was not under them", lv.hero.hp >= lv.hero.MAX_HP - 0.1)
	var at := []
	for r in c.rocks:
		at.append(r[0].position.y)
	check("the rocks lie on the ground", at.max() < 1.0, "%.2f" % at.max())
	lv._pile_up()
	check("they are piled up again for the next attack", not c.cut and c.rope.visible and c.rocks.all(func(r): return r[0].transform.is_equal_approx(r[1])))


func torch() -> void:
	await open("pass")
	await quiet(true)
	put(488.0)
	lv._phase = "hold"
	lv._send("minion", true)
	var first: Foe3D = wake(foes()[0])
	first.global_position.x = 456.0
	var whole := first.hp
	check("the archers on the palisade shoot at a man with a torch", await until(func(): return not is_instance_valid(first) or first.hp < whole, 700))
	await open("pass")
	await quiet()
	put(488.0)
	lv._phase = "hold"
	lv._send("minion", true)
	var t: Foe3D = wake(foes()[0])
	check("a man with a torch runs for the gate", t.has_meta("torch") and not is_nan(t.errand))
	t.global_position.x = 452.0
	check("he sets the palisade on fire", await until(func(): return lv.burnt == 1, 700) and lv._gate_fires.size() == 3)
	check("and then he fights like the rest", is_nan(t.errand))
	t.take_hit({"damage": 999.0, "dir": Vector3(1, 0, 0)})
	lv._send("minion", true)
	var u: Foe3D = wake(foes()[0])
	u.global_position.x = 470.0
	await frames(5)
	u.take_hit({"damage": 999.0, "dir": Vector3(1, 0, 0)})
	await frames(200)
	check("cut down on the way, he burns nothing", lv.burnt == 1)
	lv._wave_n = 1
	lv.burnt = 2
	lv._send("minion", true)
	var w: Foe3D = wake(foes()[0])
	w.global_position.x = 445.0
	check("at the third fire the gate is lost", await until(func(): return lv.gate_lost == 1, 600))
	check("and that attack begins again", await until(func(): return lv.burnt == 0 and lv._gate_fires.is_empty() and lv._wave_n == 1 and lv.hero.hp == lv.hero.MAX_HP and not lv.hud._cine, 400) and lv.inside == 0)


func waves() -> void:
	await open("pass")
	check("a village is on the road", lv.villagers.size() == 5)
	lv.band.may_help = false
	Engine.time_scale = 3.0
	var most := 0
	for i in 5200:
		lv.hero.hp = lv.hero.MAX_HP
		lv.hero._iframes = 1.0
		most = maxi(most, foes().size())
		if i % 90 == 0:
			for f in foes():
				f.take_hit({"damage": 999.0, "dir": Vector3(1, 0, 0)})
		if lv._phase == "ford":
			break
		await get_tree().physics_frame
	Engine.time_scale = 1.0
	check("three attacks beaten off, three villages inside", lv.inside == 3 and lv._phase == "ford", "%d %s" % [lv.inside, lv._phase])
	check("the gate is shut", await until(func(): return absf(lv._leaves[0][0].rotation.y) < 0.02, 200))
	check("the villagers are in", await until(func(): return not lv.villagers.any(func(v): return is_instance_valid(v)), 900))
	check("the way down is open", not lv._walls.has(lv.HOLD.x - 1.0))


func camp() -> void:
	await open("camp")
	check("the camp has its men", lv._pending.size() >= 15, "%d" % lv._pending.size())
	lv._pending.clear()
	Champion.dismiss(lv)
	put(lv.ARENA.x + 6.0)
	Input.action_press("move_right")
	check("at the far end the commander comes on horseback", await until(func(): return lv._phase == "mounting" and lv.rider != null, 300))
	Input.action_release("move_right")
	check("on a black horse", lv.rider != null and not lv.rider.empty)
	check("his men stay behind", lv.band.limit < lv.ARENA.x + 2.0 and not lv.band.may_help)


func _to_joust() -> void:
	await open("duel")
	lv._pending.clear()
	put(lv.ARENA.x + 6.6)
	Input.action_press("move_right")
	await until(func(): return lv._phase == "mounting", 300)
	Input.action_release("move_right")
	await until(func(): return lv._phase == "joust", 900)


func joust() -> void:
	await _to_joust()
	var h := lv.hero
	var hp := h.hp
	check("standing still he is ridden down", await until(func(): return h.hp < hp, 400) and h.hp > hp - 30.0, "%.0f" % h.hp)
	await until(func(): return lv.passes == 2, 500)
	hp = h.hp
	await until(func(): return absf(lv.rider.x - h.global_position.x) < 2.6, 400)
	Input.action_press("dodge")
	await frames(3)
	Input.action_release("dodge")
	await until(func(): return lv.passes == 3, 500)
	check("a dodge lets him go by", h.hp >= hp)
	check("he keeps his eyes on the rider", await until(func(): return signf(h.forward().x) == signf(lv.rider.x - h.global_position.x), 60))
	for k in 2:
		await until(func(): return not is_instance_valid(lv.rider) or (absf(lv.rider.x - h.global_position.x) < 4.2 and signf(h.global_position.x - lv.rider.x) == lv.rider.dir), 600)
		await swing()
		await frames(50)
	check("two cuts and he is out of the saddle", lv.unhorsed and lv.passes <= 5, "%d rides" % lv.passes)
	check("he gets up, and the duel begins", await until(func(): return lv._phase == "boss" and lv.boss.state != Foe3D.S.DEAD and lv.boss.is_physics_processing(), 600))
	check("both on the ground inside the ring", absf(lv.boss.global_position.y - lv.y(lv.boss.global_position.x)) < 0.4 and lv.boss.global_position.x > lv.ARENA.x and lv.boss.global_position.x < lv.ARENA.y)
	await _to_joust()
	h = lv.hero
	h.hp = 1.0
	await until(func(): return h.hp <= 0.0, 500)
	check("ridden down for good, he starts this ride again", await until(func(): return h.hp == h.MAX_HP and lv._phase == "joust" and lv.passes == 1 and lv.rider.speed > 1.0, 900))
	h._iframes = 99.0
	check("missed every time, the horse still tires after five", await until(func(): h._iframes = 9.0; return lv.unhorsed, 3000) and lv.passes == 5, "%d rides, %s" % [lv.passes, lv._phase])


func duel() -> void:
	Game.progress.arms_won = []
	await _to_joust()
	lv._joust_token += 1
	lv._unhorse(-1.0)
	await until(func(): return lv._phase == "boss", 600)
	var b := lv.boss
	wake(b)
	check("he fights with an axe on a long shaft", b.reach > 2.3 and b.display_name == "The Harawal-Sardar")
	var h := lv.hero
	h._iframes = 999.0
	b.hold_off = 0.0
	b.hp = b.turning + 4.0
	b.state = Foe3D.S.CHASE
	b.take_hit({"damage": 30.0, "dir": Vector3(1, 0, 0), "heavy": true})
	check("half beaten, he throws off his cloak and comes faster", await until(func(): return b.speed > 3.5, 200) and b._model.find_children("*_cloak", "MeshInstance3D", true, false).all(func(m): return not m.visible))
	await frames(100)
	b.take_hit({"damage": 9999.0, "dir": Vector3(1, 0, 0)})
	check("then he yields", await until(func(): return lv._phase == "won", 60))
	var axe := func(): return lv.get_children().filter(func(c): return c is WarPrize)
	check("his axe lies on the ground", await until(func(): return not axe.call().is_empty(), 900))
	for i in 1500:
		if WarPrizes.owned("sardar_tabar") or axe.call().is_empty():
			break
		var dx: float = axe.call()[0].global_position.x - h.global_position.x
		for a in ["move_left", "move_right"]:
			Input.action_release(a)
		Input.action_press("move_right" if dx > 0.0 else "move_left")
		await get_tree().physics_frame
	Input.action_release("move_right")
	Input.action_release("move_left")
	check("and is his", WarPrizes.owned("sardar_tabar"))
	Game.progress.sword = "sardar_tabar"
	h.arm()
	check("Attack +12, and nothing the worse for it", is_equal_approx(h._cut_k, 1.12) and h._taken_k <= 1.0 and h._tire_k <= 0.9 and not h._model.find_children("*_tabar_*", "MeshInstance3D", true, false).is_empty())
	Game.progress.sword = "talwar"


func after() -> void:
	Game.progress.side_done = {}
	await open("after")
	await until(func(): return not lv.hud._cine, 600)
	var h := lv.hero
	check("years later nobody is left to fight", foes().is_empty() and lv.band.men.is_empty())
	check("his hands are empty", h.at_peace and not h._model.find_children("*_weapon_*", "MeshInstance3D", true, false).any(func(m): return m.visible))
	check("only the pad is on the screen", not lv.hud._btn.is_empty() and lv.hud._btn.values().all(func(b): return not b.visible) if not lv.hud._btn.is_empty() else true)
	check("the village is full of people", lv.villagers.size() >= 14)
	await swing()
	await frames(10)
	check("he does not draw his sword", h.state == Hero3D.S.MOVE)
	Input.action_press("move_right")
	await frames(60)
	check("he walks", h.velocity.x > 1.0 and h.velocity.x < 3.0, "%.1f" % h.velocity.x)
	check("the walk ends the story", await until(func(): return lv._done, 4200))
	Input.action_release("move_right")
	check("Chavand is won, and the last page follows", MewarCampaign.won("chavand") and lv.hud.last_page == "epilogue")
