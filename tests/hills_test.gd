extends Node
## The Aravalli hills: men on watch, the tall grass, the signal and the ponies,
## the chase to the bridge, and the duel below the falls.
## Run: godot --headless --path . --fixed-fps 60 res://tests/hills_test.tscn
## (PART=watch|road|run|duel|camp runs one part.)

var _ok := 0
var _bad := 0
var lv: Hills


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
	for a in ["attack", "jump", "move_right"]:
		Input.action_release(a)
	if lv:
		lv.queue_free()
		await frames(3)
	Hills.start_at = at
	lv = load("res://scenes/side/hills.tscn").instantiate()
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


## Only the first man on watch is left, and Pratap stands at x, facing him.
func one_watcher(x: float) -> Foe3D:
	await open("")
	await until(func(): return lv._phase == "path", 500)
	lv._pending = lv._pending.filter(func(p): return p[0] < 26.0)
	lv.hero.rotation.y = -PI * 0.5
	put(12.5)
	await until(func(): return foes().size() == 1, 120)
	put(x)
	return foes()[0]


func _ready() -> void:
	var part := OS.get_environment("PART")
	if part in ["", "watch"]:
		await _watch()
	if part in ["", "road"]:
		await _ambush()
	if part in ["", "run"]:
		await _run()
	if part in ["", "duel"]:
		await _duel()
	if part in ["", "camp"]:
		await _camp()
	Game.progress.side_done = {}
	CampaignMap.just_won = ""
	Game.save_game()
	print("RESULT %d passed, %d failed" % [_ok, _bad])
	get_tree().quit(1 if _bad else 0)


func _watch() -> void:
	var f := await one_watcher(20.0)
	check("a man on watch has his back to the path, then looks round", f.watching)
	await frames(620)                                     # two of his rounds
	check("in tall grass he is not seen, 5 m away", f.watching and lv.seen == 0 and lv.hero.hidden)
	put(21.2)
	check("out of it, he is", await until(func(): return not f.watching, 400) and lv.seen == 1)
	await frames(30)
	check("and the man comes at him", f.state != Foe3D.S.IDLE)

	f = await one_watcher(20.0)
	await until(func(): return f.looking_back(), 400)
	await until(func(): return not f.looking_back(), 400)
	put(23.6)
	var full := f.hp
	await frames(4)
	Input.action_press("attack")
	await frames(3)
	Input.action_release("attack")
	check("one cut from behind is enough", await until(func(): return not f.alive(), 60), "he had %.0f" % full)
	check("and nobody has noticed", lv.seen == 0)

	f = await one_watcher(20.0)
	put(22.0)
	await until(func(): return not f.watching, 400)
	lv.hero._iframes = 0.0
	lv.hero.take_hit({"damage": 999.0, "dir": Vector3(-1, 0, 0)})
	await until(func(): return lv.hero.hp > 0.0 and lv.hero.state != Hero3D.S.DEAD, 500)
	put(12.5)
	await frames(60)
	check("after a fall the watch is set again", foes().size() == 1 and foes()[0].watching)

	# the last stretch: a shout wakes the men near by, and nobody can walk past the edge
	await open("")
	await until(func(): return lv._phase == "path", 500)
	put(97.0)
	await until(func(): return foes().filter(func(w): return w.global_position.x > 100.0).size() == 4, 120)
	for w in foes():
		if w.global_position.x < 100.0:
			w.queue_free()
	await frames(2)
	foes()[0].suspicion = 1.1
	await frames(90)
	var awake := foes().filter(func(w): return not w.watching).size()
	check("one shout brings the men near him, and not the one farther on", awake == 3 and foes().size() == 4, str(awake))
	lv.band.may_help = false
	lv._pending.clear()
	for w in foes():
		w.queue_free()
	put(119.0)
	Input.action_press("move_right")
	await until(func(): return lv._phase == "overlook", 400)
	await frames(60)
	Input.action_release("move_right")
	check("he stops at the edge to look", lv._phase == "overlook" and lv.hero.global_position.x < Hills.EDGE + 1.0)


func _ambush() -> void:
	await open("ambush")
	var hero := lv.hero
	Input.action_press("move_right")
	await until(func(): return lv._phase == "overlook", 600)
	Input.action_release("move_right")
	await frames(30)
	check("the column stands on the road", lv.ponies.all(func(g): return g.size() == 3 and g.all(func(p): return p is Pony)))
	check("Bhils wait on the three platforms", lv.bows.size() == 3)
	check("guards stand by the first ponies", foes().size() >= 5, str(foes().size()))
	await frames(330)
	check("nothing begins before his signal", lv._phase == "overlook" and not foes().is_empty() and foes().all(func(f): return f.hp >= f.max_hp))
	var before := foes().size()
	Input.action_press("attack")
	await frames(4)
	Input.action_release("attack")
	check("he gives it", await until(func(): return lv._phase == "road", 600))
	check("the first arrows find the men in front", foes().size() <= before - 1, "%d of %d stand" % [foes().size(), before])
	check("he can move again, and the way down is open", hero.input_enabled and hero.is_physics_processing() and not lv._walls.has(Hills.EDGE + 1.0))

	# one part after the other
	var at := [156.0, 191.0, 228.0]
	for g in 3:
		put(at[g])
		for k in 1500:
			hero.hp = 100.0
			for f in foes():
				f.take_hit({"damage": 9999.0, "heavy": true, "dir": Vector3(1, 0, 0)})
			if lv.freed > g:
				break
			await get_tree().physics_frame
		check("guards down, part %d is led away" % (g + 1), lv.freed == g + 1)
		if g == 1:
			put(247.0)
			await frames(20)
			check("with ponies still held the road ahead stays shut", lv._walls.has(255.0))
	check("then it opens", not lv._walls.has(255.0))
	check("the ponies go off into the trees", await until(func(): return lv.ponies.all(func(g): return g.all(func(p): return not is_instance_valid(p) or p.is_queued_for_deletion())), 1800))


func _run() -> void:
	# standing still
	await open("vanish")
	var hero := lv.hero
	Input.action_press("move_right")
	check("the relief comes up behind him", await until(func(): return lv._phase == "flight", 700) and lv.pursuers.size() == 7)
	Input.action_release("move_right")
	var t := 0
	while lv.caught == 0 and t < 900:
		await get_tree().physics_frame
		t += 1
	check("if he stands they are on him, but not at once", lv.caught == 1 and t > 60, "%.1f s" % (t / 60.0))
	check("one blow, not the end of him", hero.hp > 60.0 and hero.hp < 100.0, "hp %.0f" % hero.hp)
	hero._iframes = 0.0
	hero.take_hit({"damage": 999.0, "dir": Vector3(1, 0, 0), "unblockable": true})
	await until(func(): return hero.hp > 0.0 and hero.state != Hero3D.S.DEAD, 500)
	await frames(10)
	check("after a fall they start well behind him", hero.global_position.x - lv.chase_x > 8.0 and lv._phase == "flight", "%.1f m" % (hero.global_position.x - lv.chase_x))

	# only the stick held to the right: nothing on the road may stop him
	await open("vanish")
	hero = lv.hero
	Input.action_press("move_right")
	await until(func(): return lv._phase == "flight", 700)
	t = 0
	var stuck := 0
	var worst := 0
	var last := hero.global_position.x
	while lv._phase == "flight" and t < 2700:
		hero.hp = 100.0
		for f in foes():
			f.queue_free()
		await get_tree().physics_frame
		t += 1
		stuck = stuck + 1 if hero.global_position.x - last < 0.01 else 0
		last = hero.global_position.x
		worst = maxi(worst, stuck)
	check("he gets over every log and stream without a jump", lv._phase == "bridge", "%.0f s" % (t / 60.0))
	check("and is never held up", worst < 50, "%.2f s at the most" % (worst / 60.0))
	Input.action_release("move_right")
	Projectile3D.fire(lv, "arrow", Vector3(392.0, 8.0, 0), Vector3(1.0, -12.0, 0), 0.0, lv)    # one that sticks in the deck
	await until(func(): return lv.bridge.gone, 600)
	await frames(3)
	check("no arrow is left hanging over the gorge", lv.find_children("*", "Projectile3D", true, false).all(func(a): return a.is_queued_for_deletion() or a.global_position.x < Hills.BRIDGE.x or a.global_position.x > Hills.BRIDGE.y))
	await until(func(): return lv._phase == "clear", 600)
	check("the bridge is cut behind him", lv.bridge.gone and lv.pursuers.all(func(w): return not is_instance_valid(w) or w.foot.x < Hills.BRIDGE.x))
	put(Hills.BRIDGE.y + 3.0)
	Input.action_press("move_left")
	await frames(150)
	Input.action_release("move_left")
	check("and he cannot walk into the gorge", hero.global_position.x > Hills.BRIDGE.y + 0.5 and hero.global_position.y > lv.y(Hills.BRIDGE.y + 1.0) - 0.5)
	check("his men crossed with him", lv.band.men.size() == 4 and lv.band.men.all(func(w): return w.foot.x > Hills.BRIDGE.y), str(lv.band.men.size()))


func _duel() -> void:
	await open("duel")
	var hero := lv.hero
	Input.action_press("move_right")
	check("the captain stands to fight", await until(func(): return lv._phase == "boss", 500))
	Input.action_release("move_right")
	hero.input_enabled = false
	var boss := lv.boss
	check("the duel is his alone", not lv.band.may_help and foes().size() == 1)
	boss.take_hit({"damage": boss.max_hp - 200.0, "heavy": true, "dir": Vector3(1, 0, 0)})
	await frames(70)
	check("at half strength he throws down his shield", is_instance_valid(lv._shield) and boss._model.find_children("*_shield_*", "MeshInstance3D", true, false).all(func(m): return not m.visible))
	if is_instance_valid(lv._shield):
		var mid: Vector3 = lv._shield.global_transform * lv._shield.mesh.get_aabb().get_center()
		check("it lies on the ground", absf(mid.y - lv.y(mid.x)) < 0.3, "%.2f m up" % (mid.y - lv.y(mid.x)))
	hero._iframes = 0.0
	hero.take_hit({"damage": 999.0, "dir": Vector3(1, 0, 0), "unblockable": true})
	await until(func(): return hero.hp > 0.0 and hero.state != Hero3D.S.DEAD, 500)
	check("if Pratap falls the duel begins again, against all his strength", lv._phase == "boss" and boss.alive() and boss.hp >= boss.max_hp - 0.1 and hero.global_position.x > Hills.ARENA.x)
	for i in 900:
		hero.hp = 100.0
		if boss.hold_off <= 0.0:
			break
		await get_tree().physics_frame
	boss.take_hit({"damage": 9999.0, "heavy": true, "dir": Vector3(1, 0, 0)})
	await until(func(): return lv._phase == "camp", 2600)
	check("the hills are won, and his sword is taken", lv._won and MewarCampaign.won("hills") and WarPrizes.owned("salar_shamshir"))
	check("then the road goes on to Dewair", CampaignMap.just_won == "hills")


## The hidden camp, some years on: a walk, and what Bhamashah brings.
func _camp() -> void:
	await open("camp")
	var c := lv.camp
	var hero := lv.hero
	check("the chapter's enemies are gone", foes().is_empty() and lv.band.men.is_empty())
	check("he looks first", not hero.input_enabled)
	check("then he may walk", await until(func(): return hero.input_enabled, 600))
	check("nobody fights at home", hero.at_peace and lv.hud.peace)
	check("the rain has stopped", not lv._rain_card.visible)
	Input.action_press("move_left")
	await frames(240)
	Input.action_release("move_left")
	check("the camp ends behind him", hero.global_position.x > HiddenCamp.WALK.x - 3.0, "x %.1f" % hero.global_position.x)
	Input.action_press("move_right")
	var said := {}
	for i in 3000:
		await get_tree().physics_frame
		if lv.hud._caption.modulate.a > 0.9:
			said[lv.hud._cap_title.text] = true
		if c.given:
			break
	Input.action_release("move_right")
	check("he comes to Bhamashah", c.given)
	check("and has read of the camp on the way", said.has("BREAD OF GRASS SEED") and said.has("NOTHING LEFT TO PAY THEM WITH"), str(said.keys()))
	check("Bhamashah kneels", await until(func(): return c.bhama._anim.current_animation == "kneel", 900))
	check("Pratap stands before him, on the ground", absf(hero.global_position.x - (HiddenCamp.WALK.y - 0.55)) < 0.1 and absf(hero.global_position.y - lv.y(hero.global_position.x)) < 0.15, "%.2f, %.2f against %.2f" % [hero.global_position.x, hero.global_position.y, lv.y(hero.global_position.x)])
	check("he does not kneel long", await until(func(): return c.bhama.rest == "idle", 1200))
	check("fires answer on the hills, and the chapter ends", await until(func(): return lv._done, 1500) and c.lit == HiddenCamp.SIGNAL_FIRES)
	var close := false
	for w in c.men:
		close = close or absf(w.foot.x - hero.global_position.x) < 3.5
	check("his men stand behind him", close and c.men.all(func(w): return w.foot.x < hero.global_position.x))
	check("the chapter is won", MewarCampaign.won("hills") and CampaignMap.just_won == "hills")
