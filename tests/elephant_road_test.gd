extends Node
## Kumbhalgarh's ride up the hill on the elephant (ElephantRoad). PART=good, idle, feet or fall runs one part.
## Run: godot --headless --path . --fixed-fps 60 res://tests/elephant_road_test.tscn

var _ok := 0
var _bad := 0
var lv: Kumbhalgarh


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
	Kumbhalgarh.start_at = "elephant"
	lv = load("res://scenes/side/kumbhalgarh.tscn").instantiate()
	add_child(lv)
	await until(func(): return lv.mount_road.going, 1200)


static func let_go() -> void:
	for a in ["attack", "block", "jump", "move_left", "move_right", "dodge"]:
		Input.action_release(a)


## A player's thumbs: they do what the prompt says.
static func ride(level: Kumbhalgarh) -> void:
	let_go()
	if not level.mount_road.going:
		return
	var say: String = level.hud._prompt.text
	var beat := Engine.get_physics_frames() % 9 == 0
	if say.contains("BLOCK"):
		Input.action_press("block")
	elif say.contains("ATTACK") and beat:
		Input.action_press("attack")
	elif say.contains("JUMP") and beat:
		Input.action_press("jump")


func _ready() -> void:
	var part := OS.get_environment("PART")
	if part in ["", "good"]:
		await _good()
	if part in ["", "idle"]:
		await _idle()
	if part in ["", "feet"]:
		await _feet()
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
	var r := lv.mount_road
	var hero := lv.hero
	check("Pratap sits on its neck", hero.mount == r.ele and hero.global_position.y - lv.y(r.ele.x) > 1.4, "%.1f m up" % (hero.global_position.y - lv.y(r.ele.x)))
	var t := 0
	var hung := {}
	while r.going and t < 9000:
		ride(lv)
		await get_tree().physics_frame
		t += 1
	let_go()
	print("  %.0f s, heart %d, done %s, hurts %s, hp %.0f" % [t / 60.0, r.heart, r.done, r.hurts, hero.hp])
	check("it comes to the top of the hill", r.at == ElephantRoad.WAY.size() and r.ele.x > ElephantRoad.TOP - 1.0)
	check("it is a ride and not a moment", t / 60.0 > 50.0 and t / 60.0 < 130.0, "%.0f s" % (t / 60.0))
	check("four bars broken, three rushes and two lines of torches scattered", r.done.bar == 4 and r.done.rush == 3 and r.done.fire == 2, str(r.done))
	check("four flights of fire arrows held off", r.done.bows == 4 and r.rain.turned > 20, "%d turned, %d through" % [r.rain.turned, r.rain.hits])
	check("whoever guards it well comes through without a fall", r.falls == 0 and r.heart >= 5, "heart %d, falls %d" % [r.heart, r.falls])
	check("then he walks the last of the road", await until(func(): return lv._phase == "road" and hero.input_enabled, 900) and hero.mount == null and absf(hero.global_position.x - 383.0) < 1.5, "%.1f" % hero.global_position.x)
	await frames(20)
	check("half of the men at the bend are gone, their standard is not", lv._foes(380.0, 410.0) == 1 and lv._foes(410.0, 430.0) == 3, "%d and %d" % [lv._foes(380.0, 410.0), lv._foes(410.0, 430.0)])
	check("the pad and the buttons are back", lv.hud.only.is_empty() and not lv.hud.riding and not hero.instead_of_cut.is_valid())
	var x := hero.global_position.x
	Input.action_press("move_right")
	await frames(40)
	let_go()
	check("and he can walk", hero.global_position.x > x + 1.5)
	check("nobody of the ride is left behind", lv.find_children("*", "", false, false).filter(func(n): return n is Warrior and n.foot.x > 600.0 and not n.is_queued_for_deletion()).is_empty())
	await _done_with()


## Whoever does nothing at all: it falls, and more than once, but not for ever.
func _idle() -> void:
	await open()
	var r := lv.mount_road
	var t := 0
	while not r.floored and t < 6000:
		await get_tree().physics_frame
		t += 1
	check("nobody guards it: it falls", r.floored and r.ele.down and r.ele.hp <= 0.0, "after %.0f s, %d arrows" % [t / 60.0, r.rain.hits])
	await frames(150)
	check("it lies on its knees and its belly", r.ele.gait.knees > 0.99 and r.ele.gait.haunches > 0.99)
	check("Pratap is clear of it, on his feet and whole", lv.hero.mount == null and lv.hero.is_on_floor() and lv.hero.state != Hero3D.S.DEAD and lv.hero.global_position.x - r.ele.x > 4.6, "%.1f m" % (lv.hero.global_position.x - r.ele.x))
	check("then he is on its neck again and it is fresh", await until(func(): return r.going, 600) and lv.hero.mount == r.ele and r.ele.hp == r.ele.max_hp and not r.ele.down and r.ele.gait.knees == 0.0)
	check("and the controls are his", lv.hero.input_enabled)
	while r.at < ElephantRoad.WAY.size() and t < 24000 or r.going:
		await get_tree().physics_frame
		t += 1
		if t > 24000:
			break
	check("whoever does nothing still comes to the top in the end", r.at == ElephantRoad.WAY.size() and not r.going, "%.0f s, heart %d, falls %d, %s" % [t / 60.0, r.heart, r.falls, r.hurts])
	check("after a few falls, not one and not ten", r.falls >= 2 and r.falls <= 5, str(r.falls))
	check("then he goes on on foot", await until(func(): return lv._phase == "road", 900))
	await _done_with()


## Its feet: they stay where they are put, on the hill as it is.
func _feet() -> void:
	await open()
	var e := lv.mount_road.ele
	var g := e.gait
	var last := {}
	var slid := 0.0
	var off := 0.0
	var most := 0
	var steps := 0
	var tilt := 0.0
	var count := func(_a, _b): steps += 1
	g.trod.connect(count)
	var was := {}
	var jerk := 0.0
	var pace := 1.0
	for i in 900:
		ride(lv)
		if i > 500:                               # and now it stops and starts, at every moment of the step
			if i % 37 == 0:
				pace = [0.0, 1.0, 0.9, 1.0][(i / 37) % 4]
			e.speed = e.speed * pace
		await get_tree().physics_frame
		var up := 0
		for l in ElephantGait.LEGS:
			var at: Vector3 = g.feet[l]
			if was.has(l):
				jerk = maxf(jerk, at.distance_to(was[l]))
			was[l] = at
			if g._air[l] < 0.0:
				if last.has(l):
					slid = maxf(slid, at.distance_to(last[l]))
				last[l] = at
				off = maxf(off, absf(at.y - lv.ground_at(at.x, at.z)))
			else:
				up += 1
				last.erase(l)
		most = maxi(most, up)
		tilt = maxf(tilt, absf(e.rotation.x))
	let_go()
	check("a foot that is down does not slide", slid < 0.005, "%.4f m" % slid)
	check("and stands on the ground", off < 0.02, "%.3f m" % off)
	check("never more than two are in the air", most <= 2, str(most))
	check("no foot jumps", jerk < 0.48, "%.2f m in one step of the world" % jerk)
	check("it leans with the hill", tilt > 0.04, "%.2f" % tilt)
	await _done_with()


func _fall() -> void:
	await open()
	var r := lv.mount_road
	var hero := lv.hero
	var t := 0
	while r.at < 3 and t < 4000:
		ride(lv)
		await get_tree().physics_frame
		t += 1
	let_go()
	hero._iframes = 0.0
	hero.take_hit({"damage": 999.0, "dir": Vector3(-1, 0, 0), "unblockable": true})
	check("he can be struck down up there", hero.state == Hero3D.S.DEAD)
	await until(func(): return hero.state != Hero3D.S.DEAD, 600)
	await frames(5)
	check("and sits on its neck again", hero.mount == r.ele and r.going and hero.hp > 90.0)
	check("the first bar stays broken", r.at >= 2 and r._bars[1].blows == 2)
	t = 0
	while r.going and t < 9000:
		ride(lv)
		await get_tree().physics_frame
		t += 1
	check("and rides on to the end", r.at == ElephantRoad.WAY.size(), "%.0f s more" % (t / 60.0))
	await _done_with()
