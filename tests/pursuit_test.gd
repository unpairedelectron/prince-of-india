extends Node
## Dewair's last act: the ride after the three messengers (Pursuit).
## Run: godot --headless --path . --fixed-fps 60 res://tests/pursuit_test.tscn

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


func until(f: Callable, most: int) -> bool:
	for i in most:
		if f.call():
			return true
		await get_tree().physics_frame
	return false


func open() -> void:
	if lv:
		lv.queue_free()
		await frames(3)
	Dewair.start_at = "road"
	lv = load("res://scenes/side/dewair.tscn").instantiate()
	add_child(lv)
	await until(func(): return lv.chase != null and lv.chase.going, 900)


func let_go() -> void:
	for a in ["attack", "block", "jump", "move_left", "move_right"]:
		Input.action_release(a)


## Rides like a player: jumps what comes, cuts when he is beside a man.
func ride(cut := true, leap := true) -> void:
	let_go()
	var c := lv.chase
	if c.going and leap and not c.horse._air:
		var o := c.horse._next_obstacle()
		if not is_nan(o) and o - c.horse.global_position.x < c.horse.speed * Chetak.RISE + 0.6 and c.horse.speed > 5.0 and Engine.get_physics_frames() % 3 == 0:
			Input.action_press("jump")
	if cut and c.going and is_instance_valid(c.quarry) and c.quarry.x - c.horse.global_position.x < 2.0 and Engine.get_physics_frames() % 8 == 0:
		Input.action_press("attack")


func _ready() -> void:
	# --- a good rider
	await open()
	var c := lv.chase
	var hero := lv.hero
	check("he is in the saddle, and it is not Chetak", hero.mount == c.horse and c.horse.coat == "bay")
	check("Amar Singh rides with him", is_instance_valid(c.amar) and c.amar.x < c.horse.global_position.x)
	check("the first man is ahead", c.quarry.x > c.horse.global_position.x + 8.0)
	var t := 0
	var hops := [0]
	var was := false
	var worst := 0.0
	var amar_off := 0.0
	var caught := []
	var before := 0
	while c.going or c.n < 3:
		ride()
		await get_tree().physics_frame
		t += 1
		if is_instance_valid(c.quarry):
			var up: bool = c.quarry._hop >= 0.0
			if up and not was:
				hops[0] += 1
			was = up
			worst = maxf(worst, c.quarry.x - c.horse.global_position.x)
			for h in Pursuit.HURDLES:
				if absf(h - c.quarry.x) < 0.3 and c.quarry.x - c.horse.global_position.x < 20.0 and c.quarry.position.y - lv.ground_at(c.quarry.x, 0.0) < 0.6:
					caught.append(h)
		amar_off = maxf(amar_off, absf(c.horse.global_position.x - 4.4 - c.amar.x))
		if c.down != before:
			before = c.down
			print("  man %d out of the saddle after %.1f s at x %.0f, hp %.0f" % [before, t / 60.0, c.horse.global_position.x, hero.hp])
		if t > 7200:
			break
	let_go()
	check("all three are caught", c.down == 3, "%.0f s" % (t / 60.0))
	check("it is a ride and not a moment", t / 60.0 > 25.0 and t / 60.0 < 90.0)
	check("they jump what lies across the road", hops[0] >= 3 and caught.is_empty(), "%d jumps, through %s" % [hops[0], str(caught)])
	check("Amar Singh keeps up", amar_off < 14.0, "%.1f m" % amar_off)
	check("never out of reach", worst < 50.0, "%.0f m" % worst)
	check("the chapter ends", await until(func(): return lv._done, 1200))
	check("a line about the ride is among the invented things", "ride after the messengers" in FileAccess.get_file_as_string("res://scripts/side/dewair.gd"))

	# --- one who never jumps
	await open()
	c = lv.chase
	t = 0
	while c.down < 3 and t < 9000:
		ride(true, false)
		await get_tree().physics_frame
		t += 1
	let_go()
	check("whoever never jumps still gets there", c.down == 3 and c.horse.wise, "%.0f s" % (t / 60.0))

	# --- one who never strikes
	await open()
	c = lv.chase
	t = 0
	var lost := [0]
	while c.down < 1 and t < 14000:
		ride(false, true)
		lost[0] = maxi(lost[0], c.losses)
		await get_tree().physics_frame
		t += 1
		lv.hero.hp = 100.0
	let_go()
	check("who never strikes loses him twice, then his son takes the man", c.down == 1 and lost[0] == 2, "%.0f s, lost %d" % [t / 60.0, lost[0]])

	# --- the second man strikes back
	await until(func(): return is_instance_valid(c.quarry) and c.n == 1, 400)
	c.quarry.x = c.horse.global_position.x + 2.0
	lv.hero.hp = 100.0
	c.losses = 0
	await until(func(): ride(false, true); return lv.hero.hp < 100.0, 600)
	check("the second man strikes back", lv.hero.hp < 100.0 and lv.hero.hp > 80.0, "%.0f" % lv.hero.hp)
	await until(func(): ride(true, true); return c._guard == 0, 400)
	let_go()
	check("he turns the first cut aside and spurs away", c._guard == 0 and c.down == 1 and c.quarry.speed > Pursuit.PACE, "guard %d down %d" % [c._guard, c.down])

	# --- a fall: that ride again
	lv.hero.hp = 1.0
	lv.hero._iframes = 0.0
	lv.hero.take_hit({"damage": 50.0, "dir": Vector3(-1, 0, 0), "unblockable": true})
	await until(func(): return lv.hero.state != Hero3D.S.DEAD and lv.hero.mount == c.horse and c.going, 900)
	await frames(30)
	check("after a fall he is in the saddle again, with that man ahead", lv.hero.mount == c.horse and c.n == 1 and is_instance_valid(c.quarry) and c.quarry.x > c.horse.global_position.x + 6.0 and lv.hero.hp == 100.0)
	print("PURSUIT ok=%d bad=%d" % [_ok, _bad])
	get_tree().quit(0 if _bad == 0 else 1)
