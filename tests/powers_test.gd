extends Node
## The Rana's three powers and the commanders' tricks: each trick must bite the
## man who does nothing, and miss the man who gives its answer.
## Run: godot --headless --fixed-fps 60 res://tests/powers_test.tscn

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


func power(stick := "") -> void:
	h.veer = Hero3D.MAX_VEER
	if stick != "":
		Input.action_press(stick)
	await frames(1)
	Input.action_press("special")
	await frames(2)
	let_go()


## One trick, met with `answer` ("" = he stands there); returns the harm done.
func meet(kind: String, dx: float, answer: String) -> Dictionary:
	await clear()
	var f := captain(dx, [kind])
	await frames(40)
	f._cool = 99.0
	var hit := [0]
	f.tricks.caught.connect(func(_k): hit[0] += 1)
	var veiled := [0.0]
	var on_dust := func(s: float): veiled[0] = s
	h.blinded.connect(on_dust)
	if kind == "gather":
		f.posture = 60.0
	var hp := h.hp
	var bhp := f.hp
	f.tricks.begin(kind)
	var seen := 0
	var opened := false
	var side := signf(f.global_position.x - h.global_position.x)
	var fury := false
	var pressed := -1
	var long: bool = kind in BossTricks.NAMES
	for i in (400 if long else 220):
		await get_tree().physics_frame
		seen += int(f.state == Foe3D.S.TRICK)
		opened = opened or f._open
		fury = fury or f.tricks.fury > 0.0
		f._cool = 99.0
		f.tricks.wait = 999.0
		if i - pressed > 8:
			Input.action_release("jump")
			Input.action_release("dodge")
		match answer:
			"block":
				Input.action_press("block")
			"strike", "greedy":
				Input.action_release("attack")
				if i % 25 == 5:
					Input.action_press("attack")
			"read":
				var a := f.tricks.answer()
				if (a == "jump" or a == "dodge") and (pressed < 0 or (long and i - pressed > 14)):
					pressed = i
					Input.action_press(a)
			"glint":                       # he jumps when the blade shines red, and knows no more than that
				if f.tricks.now == "quake" and f.tricks._t > 0.72 and pressed < 0:
					pressed = i
					Input.action_press("jump")
	let_go()
	h.blinded.disconnect(on_dust)
	return {"hurt": hp - h.hp, "caught": hit[0], "dust": veiled[0], "seen": seen, "open": opened, "bhurt": bhp - f.hp,
		"crossed": signf(f.global_position.x - h.global_position.x) != side, "fury": fury, "foe": f}


func _ready() -> void:
	get_window().size = Vector2i(320, 180)
	lv = load("res://scenes/side/dewair.tscn").instantiate()
	add_child(lv)
	for i in 500:
		await get_tree().physics_frame
		if lv.hero.input_enabled and lv._phase == "road":
			break
	h = lv.hero
	lv._pending.clear()

	# ---- the charge
	await clear()
	var f := captain(3.0)
	await frames(5)
	var hp := f.hp
	var used := []
	h.power_used.connect(func(w): used.append(w))
	await power("move_right")
	check("stick towards him: the charge (%s)" % str(used), used == ["rush"] and h.veer == 0.0 and h.state == Hero3D.S.SPECIAL)
	check("nothing touches him on the way", h.take_hit({"damage": 20.0, "source": f, "dir": Vector3.LEFT, "unblockable": true}) == "ignored")
	await frames(50)
	check("he is behind him (%.1f m)" % (h.global_position.x - f.global_position.x), h.global_position.x > f.global_position.x + 0.7)
	check("and has cut him once in passing (%.0f)" % (hp - f.hp), hp - f.hp > 20.0 and hp - f.hp < 60.0)
	check("he can move again", h.state == Hero3D.S.MOVE)
	await clear()
	var line: Array = []
	for k in 3:
		var m := Foe3D.new()
		m.archetype = "minion"
		m.quiet = true
		m.model_path = "res://assets/3d/cast/paidal.glb"
		lv.add_child(m)
		m.global_position = h.global_position + Vector3(1.8 + k * 1.2, 0.05, 0)
		m.hero = h
		line.append(m)
	await frames(3)
	await power("move_right")
	await frames(40)
	check("a line of men falls to it", line.filter(func(m): return is_instance_valid(m) and m.alive()).is_empty())
	await clear()
	var wall: Node3D = lv.box(Vector3(X + 3.0, lv.y(X) + 1.0, 0), Vector3(0.4, 4.0, 3.0), lv.flat_mat(Color.WHITE))
	f = captain(1.6)
	await frames(4)
	await power("move_right")
	await frames(40)
	check("a wall stops him (%.2f)" % (h.global_position.x - X), h.global_position.x < X + 2.8 and h.state != Hero3D.S.SPECIAL)
	wall.queue_free()

	# ---- the shield of the sun
	await clear()
	f = captain(1.9)
	await frames(4)
	used.clear()
	await power("move_left")
	check("stick away from him: the shield of the sun (%s)" % str(used), used == ["ward"] and h.ward == Hero3D.WARD_BLOWS)
	await frames(20)
	check("its light is seen", h._halo != null and h._halo.visible and h._halo.modulate.a > 0.3)
	var was := h.hp
	var r := h.take_hit({"damage": 30.0, "source": f, "dir": Vector3.LEFT, "unblockable": true, "knock": true})
	check("even his great blow comes back at him (%s, guard %.0f)" % [r, f.posture], r == "parried" and h.hp == was and f.state == Foe3D.S.STAGGER and f.posture > 20.0)
	r = h.take_hit({"damage": 30.0, "source": f, "dir": Vector3.RIGHT})
	check("from behind as well", r == "parried" and h.ward == 0)
	r = h.take_hit({"damage": 10.0, "source": f, "dir": Vector3.LEFT, "unblockable": true})
	check("the third one hurts", r == "hit" and h.hp < was)
	await clear()
	f = captain(1.9)
	await frames(4)
	Input.action_press("block")
	await frames(12)
	h.veer = Hero3D.MAX_VEER
	Input.action_press("special")
	await frames(2)
	let_go()
	check("behind the raised shield the button gives it too", h.ward == Hero3D.WARD_BLOWS)
	await frames(int(Hero3D.WARD_TIME * 60.0) + 10)
	check("it does not last for ever", h.ward == 0)

	# ---- the cry stays what it was
	await clear()
	f = captain(3.0)
	await frames(4)
	used.clear()
	await power()
	check("stick at rest: the war cry (%s)" % str(used), used == ["cry"])
	await clear()
	used.clear()
	await power("move_right")
	check("nobody near: the war cry, for his men (%s)" % str(used), used == ["cry"])

	# ---- the tricks: unanswered, then answered
	var d := await meet("charge", 2.0, "")
	check("charge: runs down a man who stands there (%.0f)" % d.hurt, d.hurt > 5.0 and d.caught > 0)
	d = await meet("charge", 2.0, "read")
	check("charge: a roll lets him go by, and he is open (%.0f)" % d.hurt, d.hurt == 0.0 and d.open)
	d = await meet("sand", 1.7, "")
	check("sand: dust in his eyes and a cut after it (%.1f s, %.0f)" % [d.dust, d.hurt], d.dust > 1.0 and d.hurt > 0.0)
	d = await meet("sand", 1.7, "block")
	check("sand: behind the shield nothing comes of it (%.1f s, %.0f)" % [d.dust, d.hurt], d.dust == 0.0 and d.hurt == 0.0)
	d = await meet("slip", 1.7, "")
	check("slip: past him, and a cut from the other side (%.0f)" % d.hurt, d.crossed and d.hurt > 0.0)
	d = await meet("slip", 1.7, "block")
	check("slip: he turns with him behind the shield (%.0f)" % d.hurt, d.crossed and d.hurt == 0.0)
	d = await meet("knife", 2.0, "")
	check("knife: it hits (%.0f)" % d.hurt, d.hurt > 0.0)
	d = await meet("knife", 2.0, "block")
	check("knife: the shield stops it (%.0f)" % d.hurt, d.hurt == 0.0)
	d = await meet("feint", 1.7, "")
	check("feint: the fast cut lands (%.0f)" % d.hurt, d.hurt > 0.0)
	d = await meet("feint", 1.7, "block")
	check("feint: the shield meets it (%.0f)" % d.hurt, d.hurt == 0.0)
	d = await meet("stance", 1.7, "greedy")
	check("stance: whoever strikes is struck (%.0f)" % d.hurt, d.caught > 0 and d.hurt > 0.0)
	d = await meet("stance", 1.7, "")
	check("stance: whoever waits finds him open (%.0f)" % d.hurt, d.hurt == 0.0 and d.open)
	d = await meet("quake", 2.4, "")
	check("quake: it throws a man down (%.0f)" % d.hurt, d.hurt > 5.0)
	d = await meet("quake", 2.4, "block")
	check("quake: no shield stops it (%.0f)" % d.hurt, d.hurt > 5.0)
	d = await meet("quake", 2.4, "read")
	check("quake: he jumps over it, and the other is open (%.0f)" % d.hurt, d.hurt == 0.0 and d.open)
	d = await meet("quake", 1.7, "glint")
	check("quake: a jump a quarter of a second after the red glint clears it too (%.0f)" % d.hurt, d.hurt == 0.0)
	d = await meet("gather", 1.8, "")
	check("gather: left alone he is whole and quicker", d.fury and d.foe.posture < 15.0)
	d = await meet("gather", 1.6, "strike")
	check("gather: struck, he gets nothing (%.0f)" % d.bhurt, not d.fury and d.bhurt > 0.0)

	# ---- the great ones, once they are losing
	for g in BossTricks.GREAT:
		var k: String = BossTricks.GREAT[g]
		check("%s has a great one, with a name and an answer" % g, BossTricks.NAMES.has(k) and BossTricks.SAID.has(k))
		d = await meet(k, 3.0 if k in ["fire", "volley"] else 2.2, "")
		check("%s: it bites the man who does nothing (%.0f, %d times)" % [k, d.hurt, d.caught], d.hurt > 5.0 and d.caught > 0)
		check("%s: and leaves him alive (%.0f)" % [k, d.hurt], d.hurt < 80.0)
		var how := "block" if k in ["vanish", "volley"] else "read"
		var with := await meet(k, 3.0 if k in ["fire", "volley"] else 2.2, how)
		check("%s: his answer (%s) spares him most of it (%.0f of %.0f)" % [k, how, with.hurt, d.hurt], with.hurt < d.hurt * 0.55)
		check("%s: afterwards he is open" % k, with.open)
		check("%s: and to be seen" % k, not is_instance_valid(with.foe) or with.foe.visible)
	await clear()
	f = captain(2.0, ["sand"])
	f.tricks.great = "tremor"
	f.tricks.wait = 0.3
	var order: Array = []
	f.tricks.began.connect(func(k): order.append(k))
	f.hp = f.max_hp * 0.9
	for i in 200:
		await get_tree().physics_frame
		f._cool = 99.0
		h.hp = 100.0
	check("while he is strong he keeps it to himself (%s)" % str(order), not "tremor" in order and not order.is_empty())
	order.clear()
	f.hp = f.max_hp * 0.4
	f.tricks.wait = 30.0
	for i in 400:
		await get_tree().physics_frame
		f._cool = 99.0
		h.hp = 100.0
	check("losing, it is the next thing he does (%s)" % str(order), not order.is_empty() and order[0] == "tremor")

	# ---- the falcon's stoop
	await clear()
	line.clear()
	for k in 3:
		var m := Foe3D.new()
		m.archetype = "minion"
		m.quiet = true
		m.model_path = "res://assets/3d/cast/paidal.glb"
		lv.add_child(m)
		m.global_position = h.global_position + Vector3(2.4 + k * 0.9, 0.05, 0)
		m.hero = h
		line.append(m)
	await frames(3)
	used.clear()
	h.veer = Hero3D.MAX_VEER
	Input.action_press("jump")
	await frames(14)
	Input.action_release("jump")
	Input.action_press("special")
	await frames(2)
	let_go()
	check("in the air the button gives the stoop (%s)" % str(used), used == ["stoop"])
	await frames(60)
	check("he is down again and free", h.is_on_floor() and h.state == Hero3D.S.MOVE)
	check("and those round him are cut down (%d stand)" % line.filter(func(m): return is_instance_valid(m) and m.alive()).size(), line.filter(func(m): return is_instance_valid(m) and m.alive()).size() <= 1)

	# ---- he does not bow
	await clear()
	f = captain(2.0)
	h.hp = 6.0
	h.take_hit({"damage": 20.0, "source": f, "dir": Vector3.LEFT, "unblockable": true})
	check("the blow that would fell him does not (%.0f)" % h.hp, h.hp > 10.0 and h.state != Hero3D.S.DEAD and h.veer == Hero3D.MAX_VEER)
	await frames(170)
	h.hp = 6.0
	h.take_hit({"damage": 20.0, "source": f, "dir": Vector3.LEFT, "unblockable": true})
	check("but only once in a life", h.state == Hero3D.S.DEAD)
	await frames(200)

	# ---- when they come
	await clear()
	f = captain(2.0, ["charge", "sand"])
	var kinds := {}
	var gaps: Array = []
	var last := -1
	f.tricks.wait = 2.0
	f.tricks.began.connect(func(k): kinds[k] = true)
	for i in 6000:
		await get_tree().physics_frame
		h.hp = 100.0
		f._cool = 99.0
		if f.state == Foe3D.S.TRICK and (last < 0 or i - last > 300):
			if last >= 0:
				gaps.append(i - last)
			last = i
	check("he uses both of them (%s)" % str(kinds.keys()), kinds.size() == 2)
	check("never on a count (%s)" % str(gaps), gaps.size() >= 4 and gaps.max() - gaps.min() > 40)
	# ---- the picture keeps him, wherever he fights
	await clear()
	lv.cam.bounds = Vector2(X - 40.0, X - 7.0)
	f = captain(2.0)
	lv.cam.focus = f
	await frames(120)
	check("at the end of a place he stays in the picture (%.1f m from its middle)" % (h.global_position.x - lv.cam.global_position.x), h.global_position.x - lv.cam.global_position.x < 4.6)
	for m in BossTricks.OF:
		check("%s has two of his own, with words for them" % m, BossTricks.OF[m].size() == 2 and BossTricks.OF[m].all(func(k): return BossTricks.SAID.has(k)))
	print("RESULT %d/%d passed" % [passed, total])
	get_tree().quit()
