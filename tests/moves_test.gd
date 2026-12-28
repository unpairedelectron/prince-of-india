extends Node
## The Rana's sword play out of a jump and a roll, the sun in his blade, and the
## elements of the commanders.
## Run: godot --headless --path . --fixed-fps 60 res://tests/moves_test.tscn

var passed := 0
var total := 0
var lv: Dewair
var h: Hero3D
const X := 69.0


func check(what: String, ok: bool) -> void:
	total += 1
	passed += int(ok)
	print(("PASS " if ok else "FAIL ") + what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func let_go() -> void:
	for a in ["special", "block", "dodge", "jump", "attack", "move_left", "move_right"]:
		Input.action_release(a)


func clear() -> void:
	let_go()
	for f in get_tree().get_nodes_in_group("foe3d"):
		f.remove_from_group("foe3d")
		f.queue_free()
	h.revive(Vector3(X, lv.y(X) + 0.1, 0))
	h.rotation.y = -PI * 0.5
	h.veer = 0.0
	await frames(100)                       # until he may be hurt again


func captain(dx: float, tricks: Array = [], who := "kiladar") -> Foe3D:
	var f := Foe3D.new()
	f.archetype = "captain"
	f.quiet = true
	f.model_path = "res://assets/3d/cast/%s.glb" % who
	lv.add_child(f)
	f.global_position = h.global_position + Vector3(dx, 0.05, 0)
	f.hero = h
	f._cool = 99.0                           # only what is tested happens
	if not tricks.is_empty():
		BossTricks.give(f, tricks).wait = 999.0
	f.state = Foe3D.S.CHASE
	return f


func tap(a: String, hold := 2) -> void:
	Input.action_press(a)
	await frames(hold)
	Input.action_release(a)


func soldier(dx: float) -> Foe3D:
	var f := lv.foe("brute", h.global_position.x + dx, h.global_position.y)
	f.hero = h
	f._cool = 99.0
	f.state = Foe3D.S.CHASE
	return f


func waves() -> Array:
	return get_tree().get_nodes_in_group("element_wave")


func _ready() -> void:
	Dewair.start_at = "yard"
	lv = load("res://scenes/side/dewair.tscn").instantiate()
	add_child(lv)
	await frames(200)
	h = lv.hero
	lv.set_process(false)
	h.input_enabled = true
	h.at_peace = false

	# ---- out of a jump
	await clear()
	var a := soldier(1.5)
	var b := soldier(-1.5)
	var ah := a.hp
	var bh := b.hp
	await tap("jump")
	await frames(8)
	await tap("attack")
	await frames(2)
	check("in the air ATTACK turns him over behind his blade", h._cut == Hero3D.WHEEL and h.wheels == 1 and not h.is_on_floor())
	var most := 0.0
	for i in 40:
		await get_tree().physics_frame
		most = maxf(most, absf(h._model.basis.orthonormalized().y.angle_to(Vector3.UP)))
	check("all the way round (%.1f)" % most, most > 2.6)
	check("whoever stands before or behind him is cut (%.0f, %.0f)" % [ah - a.hp, bh - b.hp], a.hp < ah and b.hp < bh)
	await frames(30)
	check("he lands upright and free", h.is_on_floor() and h.state == Hero3D.S.MOVE and h._model.position.length() < 0.001 and h._model.basis.orthonormalized().y.y > 0.999)

	await clear()
	var c := captain(1.6)
	await frames(10)
	c._cool = 99.0
	var ch := c.hp
	await tap("jump")
	await frames(8)
	await tap("attack")
	await frames(40)
	check("the wheel goes over a commander's shield (%.0f)" % (ch - c.hp), c.hp < ch)
	await frames(60)
	ch = c.hp
	c._go(Foe3D.S.CHASE)
	c._cool = 99.0
	c._pressure = 0
	await tap("jump")
	await frames(8)
	await tap("attack")
	await frames(40)
	check("but not twice running (%.0f)" % (ch - c.hp), c.hp == ch)

	await clear()
	await tap("jump")
	await frames(10)
	await tap("dodge")
	await frames(2)
	check("he can roll in the air", h.state == Hero3D.S.DODGE and not h.is_on_floor())
	var n0 := h.stamina
	await until_down()
	check("once in a jump", n0 >= 60.0 and h.is_on_floor())

	# ---- out of a roll
	await clear()
	a = soldier(3.6)
	ah = a.hp
	Input.action_press("move_right")
	await tap("dodge")
	await frames(14)
	await tap("attack")
	Input.action_release("move_right")
	await frames(3)
	check("out of a roll ATTACK is the long cut", h._cut == Hero3D.PASS)
	await frames(30)
	check("and it reaches him (%.0f)" % (ah - a.hp), a.hp < ah)

	# ---- a blow slipped
	await clear()
	c = captain(1.6)
	await frames(6)
	c._cool = 99.0
	ch = c.hp
	await tap("dodge")
	await frames(4)
	var r := h.take_hit({"damage": 20.0, "source": c, "dir": Vector3.LEFT})
	check("a blow rolled under does nothing", r == "ignored" and h.hp == h.MAX_HP)
	check("and is told apart from a mere roll", h.slips == 1 and h.kindled > 4.0 and h.answer_t > 1.0)
	h.take_hit({"damage": 20.0, "source": c, "dir": Vector3.LEFT})
	check("once for each roll", h.slips == 1)
	await until_free()
	Engine.time_scale = 1.0
	await tap("attack")
	await frames(2)
	check("his next cut is the dawn", h._cut == Hero3D.DAWN)
	await frames(40)
	check("which no guard stops (%.0f)" % (ch - c.hp), c.hp <= ch - 24.0)
	await tap("dodge")
	await until_free()
	check("a roll with no blow in it kindles nothing", h.slips == 1)

	# ---- four cuts, and the sun leaves the blade
	for lit in [false, true]:
		await clear()
		c = soldier(1.6)
		var far := captain(5.2)
		await frames(4)
		c.max_hp = 5000.0
		c.hp = 5000.0
		c.set_physics_process(false)            # he only stands there
		if lit:
			h.kindle(20.0)
		var top := 0
		var sent := 0
		var fh := far.hp
		for i in 260:
			await get_tree().physics_frame
			c._cool = 99.0
			far._cool = 99.0
			far.velocity.x = 0.0
			far.global_position.x = h.global_position.x + 5.2
			h.stamina = 100.0
			Input.action_release("attack")
			if i % 12 == 0:
				Input.action_press("attack")
			top = maxi(top, h._combo if h.state in [Hero3D.S.ATTACK, Hero3D.S.HEAVY] else 0)
			sent = maxi(sent, waves().size())
		let_go()
		check("%s: there is a fourth cut" % ("alight" if lit else "plain"), top == 3)
		check("%s: %s" % ["alight" if lit else "plain", "it sends the sun before it" if lit else "it is steel and nothing else"], (sent > 0) == lit)
		if lit:
			check("which cuts the man behind (%.0f)" % (fh - far.hp), far.hp < fh)
			check("the trail burns", h._trail.element == "sun" or h.kindled <= 0.0)

	# ---- the commanders' elements
	for who in ["bahlol", "salar", "kiladar", "abdulla", "faujdar", "harawal"]:
		check("%s has one of his own" % who, Element.KINDS.has(Element.OF[who]))
	check("no two of them the same", ["bahlol", "salar", "kiladar", "abdulla", "faujdar", "harawal", "pratap"].map(func(w): return Element.OF[w]).reduce(func(s, e): return s if e in s else s + [e], []).size() == 7)
	for way in ["stand", "block", "jump", "parry"]:
		await clear()
		c = captain(4.0, ["charge"])
		c.element = "storm"
		await frames(4)
		c._cool = 99.0
		ch = c.hp
		c.tricks.begin("wave")
		var got := [0]
		c.tricks.caught.connect(func(k): got[0] += int(k == "wave"))
		var seen := 0
		var back := false
		for i in 260:
			await get_tree().physics_frame
			c._cool = 99.0
			var near: Array = waves().filter(func(w): return w.hostile() and absf(w.global_position.x - h.global_position.x) < (1.45 if way == "parry" else 3.0))
			seen = maxi(seen, waves().size())
			back = back or waves().any(func(w): return w.returned)
			match way:
				"block": Input.action_press("block")
				"jump":
					if not near.is_empty() and near[0].global_position.x - h.global_position.x < 2.6 and h.is_on_floor():
						Input.action_press("jump")
					else:
						Input.action_release("jump")
				"parry":
					if near.is_empty():
						Input.action_release("block")
					else:
						Input.action_press("block")
		let_go()
		check("the crescent, %s: flies (%d), %.0f lost" % [way, seen, h.MAX_HP - h.hp], seen > 0 and ((got[0] > 0 and h.hp < h.MAX_HP) if way == "stand" else h.hp >= h.MAX_HP - 0.1))
		if way == "parry":
			check("turned at the last moment it goes back at him (%.0f)" % (ch - c.hp), back and c.hp < ch)
	await clear()
	c = captain(1.6, ["charge"])
	c.element = "storm"
	c.tricks.great = "storm"
	check("whole, only his great blow shows it", not c.alight())
	c.hp = c.max_hp * 0.5
	c.tricks.due(2.0)
	check("losing, it is in his blade, and he can send it", c.alight() and "wave" in c.tricks.kinds)
	c.rally()
	check("after a fall he is as he was", not c.alight() and "wave" not in c.tricks.kinds)
	await _no_jumps()
	for i in 12:                         # a burst of them, more than are kept
		Element.arc("sun", Vector3(0, 1.5, 0), Element.lie(1.0, i * 20.0))
	check("arcs are used again, not heaped up (%d shown, %d kept)" % [Element.arcs_shown, Element._arcs.size()], Element.arcs_shown > Element.POOL and Element._arcs.size() <= Element.POOL)
	# ---- the last form
	await clear()
	c = captain(2.0)
	await frames(6)
	c._cool = 99.0
	h.veer = 0.0
	c.hp = c.max_hp * 0.2
	Game.settings.touch_controls = "on"
	lv.cinematic(false)
	await frames(3)
	var red: TouchButton = lv.hud._btn["final"]
	check("a fifth of his strength left: it is not yet time, and there is no button", h.ending() == null and not red.visible)
	c.take_hit({"damage": c.max_hp, "source": h, "dir": Vector3.RIGHT, "heavy": true, "over": true})
	check("no one blow carries him past the moment (%.0f)" % c.hp, c.alive() and c.at_end() and h.ending() == c)
	for i in 6:
		c.take_hit({"damage": 60.0, "source": h, "dir": Vector3.RIGHT, "over": true})
	check("and cuts too many do not take the final blow from the player", c.alive() and h.ending() == c)
	await frames(3)
	check("the button of the final blow is there, and lit", red.visible and red.lit and red.caption == "FINAL BLOW")
	var over := lv.hud._btn.keys().filter(func(k): return k != "final" and red.position.distance_to(lv.hud._btn[k].position) < (red.radius + lv.hud._btn[k].radius) * 0.92)
	check("on none of the others " + str(over), over.is_empty())
	var px := c.global_position.x
	c.global_position.x = h.global_position.x + 9.0
	await frames(3)
	check("too far away it is dim, and says so", red.visible and not red.lit and red.caption == "GO TO HIM")
	c.global_position.x = px
	await until_free()
	await tap("attack")
	await frames(4)
	check("he is in the middle of a cut", h.state == Hero3D.S.ATTACK)
	await tap("final")
	for i in 120:
		await get_tree().physics_frame
		if h.sunsets > 0:
			break
	await frames(3)
	check("no button left while it is done", not red.visible)
	check("pressed in a cut it comes right after it, however empty his courage", h.sunsets == 1 and h._cut == Hero3D.SUNSET and h.state == Hero3D.S.SPECIAL)
	h.take_hit({"damage": 50.0, "source": c, "dir": Vector3.LEFT})
	check("nobody harms him in it", h.hp == h.MAX_HP)
	var ms := Time.get_ticks_msec()
	while h.state == Hero3D.S.SPECIAL and Time.get_ticks_msec() - ms < 9000:
		await get_tree().physics_frame
	check("it ends the duel", not is_instance_valid(c) or not c.alive())
	check("time runs as before, and he is free", Engine.time_scale == 1.0 and h.state == Hero3D.S.MOVE)
	print("RESULT %d/%d passed" % [passed, total])
	get_tree().quit(0 if passed == total else 1)


func until_down() -> void:
	for i in 200:
		await get_tree().physics_frame
		if h.is_on_floor() and h.state == Hero3D.S.MOVE:
			return


func until_free() -> void:
	for i in 200:
		await get_tree().physics_frame
		if h.state == Hero3D.S.MOVE:
			return


## One cut flows into the next: no bone may leap from one frame to the next as a
## new one begins. (Until 1.2.0 the sword arm leapt by 40 to 70 degrees.)
func _no_jumps() -> void:
	await clear()
	h._go(Hero3D.S.MOVE)
	for i in 30:
		await get_tree().process_frame
	var sk: Skeleton3D = h._model.find_children("*", "Skeleton3D", true, false)[0]
	var worst := 0.0
	for i in 4:
		var was := []
		for b in sk.get_bone_count():
			was.append(sk.get_bone_pose_rotation(b))
		h.stamina = h.MAX_ST
		h._start_attack(i)
		await get_tree().process_frame
		for b in sk.get_bone_count():
			worst = maxf(worst, rad_to_deg(sk.get_bone_pose_rotation(b).angle_to(was[b])))
		for k in 24:
			await get_tree().process_frame
	check("a new cut begins where the last one ended (%.0f degrees at most)" % worst, worst < 25.0)
	h._go(Hero3D.S.MOVE)
