extends Node
## The hills' ride down the river (RaftRide). PART=good, idle or fall runs one part.
## Run: godot --headless --path . --fixed-fps 60 res://tests/raft_test.tscn

var _ok := 0
var _bad := 0
var lv: Hills
static var _was := 0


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


func open() -> void:
	Hills.start_at = "raft"
	lv = load("res://scenes/side/hills.tscn").instantiate()
	add_child(lv)
	await until(func(): return lv.raft.going, 900)


static func let_go() -> void:
	for a in ["attack", "block", "jump", "move_left", "move_right", "dodge"]:
		Input.action_release(a)


## Plays the river as a player would: what the prompt says, when it says it.
static func ride(level: Hills) -> void:
	let_go()
	var r := level.raft
	var hx := level.hero.global_position.x
	var fr := Engine.get_physics_frames()
	if not r.going:
		return
	if r.aground:
		var f := level.hero._nearest_foe(6.0)
		if f:
			if f.global_position.distance_to(level.hero.global_position) > 1.9:
				Input.action_press("move_right" if f.global_position.x > hx else "move_left")
			elif f.state == Foe3D.S.TELEGRAPH:
				Input.action_press("block")
			elif fr % 12 == 0:
				Input.action_press("attack")
		return
	if r._raining:
		Input.action_press("block")
		return
	for t: float in RaftRide.TREES:
		if t - hx > 0.0 and t - hx < 2.4 and fr % 3 == 0:
			Input.action_press("jump")
	for q: float in RaftRide.ROPES:
		if not r._passed.has(q) and q - hx > 0.0 and q - hx < 3.6 and fr % 9 == 0:
			Input.action_press("attack")


func _ready() -> void:
	var part := OS.get_environment("PART")
	if part in ["", "good"]:
		await _good()
	if part in ["", "idle"]:
		await _idle()
	if part in ["", "fall"]:
		await _fall()
	print("RESULT %d passed, %d failed" % [_ok, _bad])
	get_tree().quit(0 if _bad == 0 else 1)


func _done_with() -> void:
	let_go()
	lv.queue_free()
	await frames(3)


func _good() -> void:
	await open()
	var r := lv.raft
	var hero := lv.hero
	check("he stands on the raft", absf(hero.global_position.x - r.x) < 2.0 and absf(hero.global_position.y - lv.y(r.x)) < 0.2)
	check("nobody of the raid is left", lv.band.men.is_empty() and get_tree().get_nodes_in_group("foe3d").is_empty())
	var t := 0
	var off := 0.0
	var hung := {}
	var high := 0.0
	var boarded := 0
	var slid := 0.0
	var pushes := 0
	var foot := Vector3.INF
	var apart := 0.0
	while r.going and t < 9000:
		ride(lv)
		await get_tree().physics_frame
		t += 1
		if r._planted:
			if foot == Vector3.INF:
				pushes += 1
			else:
				slid = maxf(slid, r._tip.distance_to(foot))
			foot = r._tip
		else:
			foot = Vector3.INF
		if hero.is_on_floor():
			var on: Vector3 = r._raft.global_transform.affine_inverse() * hero._model.global_position
			apart = maxf(apart, maxf(absf(on.y), absf(on.z)))
		off = maxf(off, absf(hero.global_position.x - r.x))
		high = maxf(high, hero.global_position.y - lv.y(hero.global_position.x))
		boarded = maxi(boarded, r.boarders.size())
		for a in lv.find_children("*", "Projectile3D", true, false):
			if a._done and not a.is_queued_for_deletion() and a.get_parent() == lv:
				hung[a.get_instance_id()] = int(hung.get(a.get_instance_id(), 0)) + 1
	let_go()
	print("  %.0f s, trees %s, ropes %s, sacks %d, hp %.0f, falls %d" % [t / 60.0, [r.cleared.tree, r.hurts.tree], [r.cleared.rope, r.hurts.rope], r.sacks, hero.hp, r.falls])
	check("the boatman's pole stands where he sets it", pushes > 15 and slid < 0.01, "%d pushes, %.3f m" % [pushes, slid])
	check("his feet stay on her, down the rapids and in to the bank", apart < 0.16, "%.2f m" % apart)
	check("he comes to the landing", not r.going and r.x > RaftRide.LANDING - 1.0)
	check("it is a ride and not a moment", t / 60.0 > 60.0 and t / 60.0 < 150.0, "%.0f s" % (t / 60.0))
	check("good hands bring nearly all of it", r.sacks >= 7 and r.falls == 0, "%d sacks" % r.sacks)
	check("he never leaves the raft", off < 3.0 and high < 1.6 and high > 0.6, "%.1f m along, %.1f m up" % [off, high])
	check("men came aboard, and all are gone", boarded > 0 and r.boarders.is_empty() and get_tree().get_nodes_in_group("foe3d").is_empty())
	check("no arrow is left hanging", hung.values().all(func(k): return k <= 2), str(hung.values()))
	check("the camp follows", await until(func(): return lv._phase == "camp" and not r.visible, 900))
	check("and he stands in it", await until(func(): return lv.hero.input_enabled, 900) and absf(hero.global_position.x - HiddenCamp.WALK.x) < 3.0 and lv.cam.target == hero)
	await _done_with()


## He touches nothing at all.
func _idle() -> void:
	await open()
	var r := lv.raft
	var t := 0
	var kept := false
	while r.going and t < 18000:
		await get_tree().physics_frame
		t += 1
		if r.aground:                       # (fighting is not what is looked at here)
			for f in r.boarders:
				if is_instance_valid(f) and f.alive() and f.is_physics_processing():
					f.take_hit({"damage": 999.0, "dir": Vector3(1, 0, 0), "heavy": true})
	kept = r.x > RaftRide.LANDING - 1.0
	check("whoever does nothing still arrives", kept, "%.0f s, falls %d, sacks %d" % [t / 60.0, r.falls, r.sacks])
	check("with less grain", r.sacks <= 1 and r.sacks >= 0)
	check("no more than two falls", r.falls <= 2)
	await _done_with()


func _fall() -> void:
	await open()
	var r := lv.raft
	var hero := lv.hero
	hero._iframes = 0.0
	await until(func(): return r.x > 800.0, 1800)
	hero._iframes = 0.0
	hero.take_hit({"damage": 999.0, "dir": Vector3(-1, 0, 0), "unblockable": true})
	var left := r.sacks
	await until(func(): return hero.state != Hero3D.S.DEAD and hero.hp > 0.0, 600)
	check("after a fall he is at the start of that stretch", r.going and r.x < RaftRide.START + 6.0 and hero.hp == 100.0 and absf(hero.global_position.x - r.x) < 2.5)
	check("with the grain that was left", r.sacks == left)
	check("and the trees and ropes wait again", not r._passed.has(RaftRide.TREES[0]) and not r._passed.has(RaftRide.ROPES[0]))
	r.x = RaftRide.SHOAL - 2.0
	hero.global_position = Vector3(r.x, lv.y(r.x) + 0.1, 0)
	check("he runs aground", await until(func(): return r.aground and r.boarders.size() > 0, 600))
	await frames(60)
	hero._iframes = 0.0
	hero.take_hit({"damage": 999.0, "dir": Vector3(-1, 0, 0), "unblockable": true})
	await until(func(): return hero.state != Hero3D.S.DEAD and hero.hp > 0.0, 600)
	check("a fall there sends him back too, and no boarder stays behind", not r.aground and r.boarders.is_empty() and r.x < RaftRide.SHOAL - 5.0)
	r.x = RaftRide.SHOAL - 2.0
	hero.global_position = Vector3(r.x, lv.y(r.x) + 0.1, 0)
	var seen := 0
	for i in 2400:
		hero.hp = 100.0
		for f in r.boarders:
			if is_instance_valid(f) and f.alive() and f.is_physics_processing():
				f.take_hit({"damage": 999.0, "dir": Vector3(1, 0, 0), "heavy": true})
				seen += 1
		if seen >= 3 and not r.aground:
			break
		await get_tree().physics_frame
	check("the second time three men come, and she floats again", seen == 3 and not r.aground and r._from > RaftRide.SHOAL - 1.0, "%d men" % seen)
	await _done_with()
