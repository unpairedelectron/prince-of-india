extends Node3D
## What his legs do in a leap, on landing and in a stop; and that a jump asked for a
## moment too early, or a moment too late, is still a jump.

var _ok := 0
var _bad := 0
var lv: SideLevel
var h: Hero3D


func check(what: String, ok: bool, more := "") -> void:
	_ok += int(ok)
	_bad += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what + ("" if ok or more == "" else "   " + more))


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func let_go() -> void:
	for a in ["move_left", "move_right", "jump", "attack", "dodge", "block"]:
		Input.action_release(a)


func bone(n: String) -> Vector3:
	var sk := h.feet.get_skeleton()
	return sk.get_bone_global_pose(sk.find_bone(n)).origin


## Bones as the last of the modifiers leaves them.
func seen() -> void:
	await h.feet.get_skeleton().skeleton_updated


func stand(x: float) -> void:
	let_go()
	h.global_position = Vector3(x, lv.y(x) + 0.1, 0)
	h.velocity = Vector3.ZERO
	h._go(Hero3D.S.MOVE)
	await ticks(40)


func tap(a: String) -> void:
	Input.action_press(a)
	await ticks(2)
	Input.action_release(a)


## How far a foot slides over the ground while it carries him, in metres a second: the
## worst of the steps he takes in two seconds, each from heel down to toe off.
func _slides() -> float:
	Input.action_press("move_right")
	await ticks(50)
	var sk := h.feet.get_skeleton()
	var from := [null, null]
	var worst := 0.0
	var steps := 0
	var end := Engine.get_physics_frames() + 120
	while Engine.get_physics_frames() < end:
		await seen()
		for k in 2:
			var at: Vector3 = sk.global_transform * bone(["LeftToeBase", "RightToeBase"][k])
			var down: bool = at.y - lv.y(h.global_position.x) < 0.022
			var now := Engine.get_physics_frames()
			if down and from[k] == null:
				from[k] = [now, at.x, at.x]
			elif down:
				from[k][2] = at.x
			elif from[k] != null:
				if now - from[k][0] > 12:
					steps += 1
					worst = maxf(worst, absf(from[k][2] - from[k][1]) * 60.0 / (now - from[k][0]))
				from[k] = null
	print("      %d steps, at most %.2f m/s of %.2f" % [steps, worst, absf(h.velocity.x)])
	return worst if steps > 1 else 9.0


func _ready() -> void:
	Game.progress = Game.FRESH.duplicate(true)
	lv = load("res://scenes/side/dewair.tscn").instantiate()
	add_child(lv)
	h = lv.hero
	await ticks(200)
	lv._pending.clear()
	lv._triggers.clear()
	lv.band.following = false
	lv._phase = "photo"
	h.input_enabled = true
	h.arm()
	for f in get_tree().get_nodes_in_group("foe3d"):
		f.queue_free()
	check("he has footwork of his own", h.feet != null)

	# a leap at a run
	await stand(18.0)
	Input.action_press("move_right")
	await ticks(45)
	var still: float = h.global_position.y - lv.y(h.global_position.x)
	await tap("jump")
	var widest := 0.0
	var knee := 0.0
	var top := 0.0
	var steps := 0
	while steps < 90 and (h.is_on_floor() == false or steps < 4):
		await seen()
		steps += 1
		widest = maxf(widest, absf(bone("LeftFoot").z - bone("RightFoot").z))
		knee = maxf(knee, maxf(bone("LeftLeg").z, bone("RightLeg").z) - bone("Hips").z)
		top = maxf(top, h.global_position.y - lv.y(h.global_position.x) - still)
	check("the stride opens in the leap", widest > 0.75, "%.2f m" % widest)
	check("a knee goes up in front of him", knee > 0.25, "%.2f m" % knee)
	check("the leap is as high as it was", top > 0.85 and top < 1.35, "%.2f m" % top)
	var down := 0.0
	for i in 20:
		await seen()
		down = maxf(down, h.feet.gives)
	check("his knees take it", down > 0.03, "%.3f m" % down)
	check("and he runs on at full speed", h.velocity.x > 5.5, "%.2f" % h.velocity.x)

	# the stop
	await ticks(30)
	var n := h.feet.stops
	Input.action_release("move_right")
	var lean := 0.0
	for i in 14:
		await seen()
		lean = maxf(lean, h.feet.skid)
	check("he plants a foot to stop", h.feet.stops == n + 1 and lean > 0.8, "%d, %.2f" % [h.feet.stops - n, lean])
	await ticks(40)
	await seen()
	check("then stands as he always stood", h.feet.skid == 0.0 and absf(h.feet.gives) < 0.01 and h.feet.air == 0.0)
	Input.action_press("move_right")
	await ticks(40)
	n = h.feet.stops
	Input.action_release("move_right")
	Input.action_press("move_left")
	await ticks(40)
	check("and once to turn round in full run", h.feet.stops == n + 1 and h.velocity.x < -5.0, "%d, %.1f" % [h.feet.stops - n, h.velocity.x])

	# coming down from a height bends him more than a hop does
	await stand(22.0)
	h.global_position.y += 3.0
	var hard := 0.0
	for i in 90:
		await seen()
		hard = maxf(hard, h.feet.gives)
	check("a long drop bends him lower", hard > down * 1.5 and hard <= Footwork.GIVE, "%.3f against %.3f" % [hard, down])
	await ticks(60)

	# frames of a fifth of a second, as when a phone stalls: he does not kneel by himself
	h.feet._give_v = 0.4
	var kneels := 0.0
	for i in 12:
		h.feet._process_modification_with_delta(0.2)
		if i > 1:
			kneels = maxf(kneels, h.feet.gives)
	check("long frames do not bring him to his knees", kneels < 0.02, "%.3f m" % kneels)

	# at a walk the foot that is down stays where it is
	await stand(18.0)
	h.at_peace = true                     # as in the camp: he walks, he does not run
	var slid: float = await _slides()
	check("no foot slides at a walk", slid < 0.40, "%.2f m/s at %.2f" % [slid, h.velocity.x])
	h.at_peace = false
	let_go()
	await ticks(30)
	check("and his stride is his own again", h.feet.stride == 1.0 and h.feet._long == 1.0)

	# a tap a little before the ground
	await tap("jump")
	await ticks(4)
	while h.velocity.y > 0.0 or h.global_position.y - lv.y(h.global_position.x) > 0.35:
		await ticks(1)
	await tap("jump")
	var again := false
	for i in 20:
		await ticks(1)
		again = again or h.velocity.y > 4.0
	check("a jump asked for just before he lands is remembered", again)
	await ticks(80)

	# and a little after the edge: the ground is taken from under him
	var y0 := h.global_position.y
	h.global_position.y += 2.0
	h.velocity = Vector3.ZERO
	h._left_t = 0.0
	await ticks(4)
	await tap("jump")
	check("a jump just after the edge still carries", h.velocity.y > 4.5, "%.1f" % h.velocity.y)
	await ticks(6)
	var vy := h.velocity.y
	await tap("jump")
	check("but not a second one in the air", h.velocity.y < vy, "%.1f, %.1f" % [vy, h.velocity.y])
	while not h.is_on_floor():
		await ticks(1)
	await ticks(30)
	check("he stands where he stood", absf(h.global_position.y - y0) < 0.1, "%.2f" % (h.global_position.y - y0))

	# a cut in the air is the cut's own movement
	await tap("jump")
	await ticks(10)
	await tap("attack")
	await ticks(8)
	check("a cut in the air is left alone", h.state != Hero3D.S.MOVE and not h.feet._free)
	let_go()
	print("%s footwork: %d of %d" % ["PASS" if _bad == 0 else "FAIL", _ok, _ok + _bad])
	get_tree().quit(1 if _bad else 0)
