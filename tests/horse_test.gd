extends Node
## The reins, and what Pratap does on the horse's back.
## SHOTS=folder saves a picture of each piece (needs a display).

var lv: Haldighati
var _ok := 0
var _bad := 0


func check(what: String, ok: bool, more := "") -> void:
	_ok += int(ok)
	_bad += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what + ("" if ok or more == "" else "   " + more))


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func until(f: Callable, most: int) -> bool:
	for i in most:
		if f.call():
			return true
		await get_tree().physics_frame
	return f.call()


func tap(a: String) -> void:
	Input.action_press(a)
	await frames(2)
	Input.action_release(a)
	await frames(1)


func shot(n: String) -> void:
	var d := OS.get_environment("SHOTS")
	if d == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [d, n], 0.92)


func _ready() -> void:
	seed(4)
	Game.settings.touch_controls = "on"
	lv = load("res://scenes/side/haldighati.tscn").instantiate()
	add_child(lv)
	await until(func(): return lv._phase == "ride", 900)
	var c := lv.chetak
	var h := lv.hero
	lv._pending.clear()
	for t in lv._triggers:
		t[2] = true
	for f in get_tree().get_nodes_in_group("foe3d"):
		f.queue_free()
	var stakes := c.obstacles.duplicate()
	c.obstacles.clear()
	h.stamina = h.MAX_ST
	check("he gallops off", await until(func(): return c.speed > 9.0, 200) and c.gait() == "GALLOP")
	await shot("0_gallop")
	Input.action_press("move_left")
	check("pulled back, he falls into a walk", await until(func(): return c.gait() == "WALK", 90))
	Input.action_release("move_left")
	await frames(90)
	check("and goes on walking with the reins let go", absf(c.speed - Chetak.WALK) < 0.2, "%.2f" % c.speed)
	await shot("1_walk")
	Input.action_press("move_left")
	await until(func(): return c.gait() == "STAND", 60)
	Input.action_release("move_left")
	await frames(60)
	var x := c.global_position.x
	await frames(120)
	check("pulled up, he stands, and stays standing", absf(c.global_position.x - x) < 0.05)
	check("the pad says so", lv.hud._stick.gait == "STAND" and lv.hud._btn["dodge"].visible)

	var men := []
	for p in [["minion", 1.6], ["soldier", 2.4], ["minion", 7.0]]:
		men.append(lv.foe(p[0], c.global_position.x + p[1], lv.y(c.global_position.x + p[1])))
	await tap("jump")
	check("JUMP while he stands: he rears", c._rear > 0.0)
	await frames(26)
	await shot("2_rear")
	await frames(24)
	check("the two before him go down, alive; the third is out of reach", men[0].state == Foe3D.S.STAGGER and men[1].state == Foe3D.S.STAGGER and men[2].state != Foe3D.S.STAGGER and men[0].alive())
	for m in men:
		m.queue_free()
	await frames(40)
	Input.action_press("move_left")
	x = c.global_position.x
	await frames(120)
	Input.action_release("move_left")
	check("still pulled at, he goes back a few steps", c.global_position.x < x - 1.0)
	Input.action_press("move_right")
	check("sent on, he gallops, and a little faster than before", await until(func(): return c.speed > c.target_speed * 1.1, 260))
	Input.action_release("move_right")
	await frames(60)
	check("and back to the gallop when the hand is still", absf(c.speed - c.target_speed) < 0.2)

	h.hp = h.MAX_HP
	h.stamina = h.MAX_ST
	await tap("dodge")
	await frames(14)
	await shot("3_flank")
	var v0 := h.veer
	check("at the horse's flank nothing touches him", h.take_hit({"damage": 10.0, "dir": Vector3(-1, 0, 0), "unblockable": true}) == "ignored" and h.hp == h.MAX_HP and h.veer > v0)
	await until(func(): return h.tricks.hang <= 0.0, 200)
	check("back in the saddle he can be hit again", h.take_hit({"damage": 10.0, "dir": Vector3(-1, 0, 0), "unblockable": true}) != "ignored" and h.hp < h.MAX_HP)
	await frames(60)
	Input.action_press("dodge")
	await frames(130)
	check("he cannot hang there for ever", h.tricks.what == "" and h.tricks.hang == 0.0)
	Input.action_release("dodge")
	await frames(60)

	Input.action_press("move_up")
	await frames(40)
	check("pad up: he stands on the saddle", h.tricks.what == "stand" and h.tricks.stand == 1.0)
	await shot("4_stand")
	check("a man on his feet up there can be hit", not h.tricks.clear())
	await tap("jump")
	await frames(8)
	await shot("5_over_a")
	await frames(9)
	await shot("6_over_b")
	check("JUMP from there: over his own head", h.tricks.what == "over" and h.tricks.clear())
	await frames(9)
	await shot("7_over_c")
	await frames(60)
	check("then up on his feet again while the pad is up", h.tricks.what == "stand")
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	await frames(12)
	await shot("8_cut_down")
	check("a cut from there counts for more", h._from_up == RideTricks.FALL)
	Input.action_release("move_up")
	await until(func(): return h.state == Hero3D.S.MOVE, 90)
	await frames(30)
	h.stamina = h.MAX_ST
	await tap("jump")
	check("JUMP at a gallop is the horse's leap", c._air and h.tricks.what == "")
	await frames(6)
	await tap("jump")
	check("and once more in the air is the rider's", h.tricks.what == "over")
	await frames(12)
	await shot("9_over_leap")
	await frames(60)
	check("he is back in the saddle", h.tricks.what == "" and h.mount == c)

	# a stake, at a walk
	c.obstacles.assign(stakes)
	var o := c._next_obstacle()
	c.global_position.x = o - 12.0
	c.global_position.y = lv.y(o - 12.0) + 0.3
	c.reset()
	c.pace = 0.3
	c.speed = 2.0
	var no := c._refusals
	await until(func(): return c.speed == 0.0, 500)
	await frames(30)
	check("at a walk he stops before the stakes without fear", c._refusals == no and c.global_position.x < o - 1.9 and c.global_position.x > o - 3.4, "%.1f m, pace %.2f, refused %d, state %d, mount %s" % [o - c.global_position.x, c.pace, c._refusals - no, h.state, h.mount])
	await tap("jump")
	check("told to JUMP them, he takes his run-up and clears them by himself", await until(func(): return c.global_position.x > o + 2.0, 700) and c._refusals == no)
	# the chapter takes the reins
	c.pace = 0.0
	c.can_rein = false
	Input.action_press("dodge")
	await frames(20)
	Input.action_release("dodge")
	check("when the chapter has the horse, he goes as it says and there are no tricks", c.pace == 1.0 and h.tricks.what == "" and not lv.hud._btn["dodge"].visible)
	# down from the saddle, and up again
	lv.set_process(false)
	lv.set_physics_process(false)
	if h.mount == null:
		c.mount(h)
		await frames(60)
	c.can_rein = false
	c.target_speed = 0.0
	await until(func(): return c.speed < 0.1, 300)
	var high := h._model.global_position.y
	c.dismount(c.global_position + Vector3(1.2, 0.2, 0))
	await frames(1)
	check("getting down, he is still up there at first", h.saddling != null and absf(h._model.global_position.y - high) < 0.25, "%.2f of %.2f" % [h._model.global_position.y, high])
	await frames(60)
	check("then he stands on his own feet", h.saddling == null and h._model.position == Vector3.ZERO and not h._ride.active and h.is_on_floor())
	c.mount(h)
	await frames(1)
	check("getting up, he starts from the ground", h.saddling != null and h._model.global_position.y < high - 0.4)
	await frames(50)
	check("and sits", h.saddling == null and h._model.position == Vector3.ZERO and h._ride.active and h._ride.loose == 0.0)
	print("RESULT %d passed, %d failed" % [_ok, _bad])
	get_tree().quit()
