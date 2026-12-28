extends Node
## The bhala: when he has it, the change from one to the other, its reach, its
## forms chapter by chapter, and that nothing else he does is lost with it.
## Run: godot --headless --path . --fixed-fps 60 res://tests/bhala_test.tscn

var passed := 0
var total := 0
var lv: Dewair
var h: Hero3D
var forms: Array = []
const X := 69.0


func check(what: String, ok: bool, note := "") -> void:
	total += 1
	passed += int(ok)
	print(("PASS " if ok else "FAIL ") + what + ("" if note == "" else "  (" + note + ")"))


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func tap(a: String) -> void:
	Input.action_press(a)
	await frames(2)
	Input.action_release(a)


func clear() -> void:
	for f in get_tree().get_nodes_in_group("foe3d"):
		f.queue_free()
	for a in ["attack", "block", "move_right", "dodge", "jump", "special", "swap"]:
		Input.action_release(a)
	Engine.time_scale = 1.0
	h._go(Hero3D.S.MOVE)
	h.global_position = Vector3(X, lv.y(X) + 0.05, 0)
	h.velocity = Vector3.ZERO
	h.rotation.y = -PI * 0.5
	h.hp = h.MAX_HP
	h.stamina = 100.0
	h.veer = 0.0
	h.kindled = 0.0
	h._combo = 0
	h._over_t = 0.0
	forms.clear()
	await frames(20)


func man(arch: String, dx: float, life := 900.0) -> Foe3D:
	var f := lv.foe(arch, X + dx, lv.y(X + dx), -1.0)
	f.hp = life
	f.max_hp = life
	f._cool = 99.0
	f.guards = 0
	f.set_physics_process(false)
	await frames(3)
	return f


func hold(what: String) -> void:
	h.take(what)
	await frames(8)


## How far off the first blow still reaches him, standing.
func reach_of(i: int) -> float:
	var best := 0.0
	for d in [1.6, 2.0, 2.4, 2.7, 3.0, 3.3, 3.8]:
		await clear()
		var f := await man("soldier", d)
		h._start_attack(i)
		await frames(70)
		if f.hp < 900.0:
			best = d
	return best


func _ready() -> void:
	# --- when he has it
	Game.progress = Game.FRESH.duplicate(true)
	check("not in the first chapter", not StormForms.bhala_open("haldighati"))
	check("from the second chapter on", StormForms.bhala_open("hills") and StormForms.open("hills") == ["s_step", "ruin"])
	var last := 0
	var grows := true
	for s in MewarCampaign.STOPS.slice(1):
		var n := StormForms.open(s.id).size()
		grows = grows and n > last
		last = n
	check("each chapter after that opens one more form, all of them in the last", grows and last == StormForms.FORMS.size(), "%d" % last)
	check("a new game starts with the sword", Game.progress.hand == "talwar")

	Dewair.start_at = "duel"
	lv = load("res://scenes/side/dewair.tscn").instantiate()
	add_child(lv)
	await frames(5)
	h = lv.hero
	lv.set_process(false)
	h.input_enabled = true
	h.formed.connect(func(w): forms.append(w))
	check("the level gives it to him, with this chapter's forms", h.spear != null and h.storm == StormForms.open("dewair"))
	await clear()

	# --- the change
	var sword: Node3D = h._blade.mesh
	check("the sword is in his hand", h.held == "talwar" and sword.visible and not h.spear.spear.visible)
	await tap("swap")
	await frames(4)
	check("the button: the spear in his hands, the sword away", h.held == "bhala" and not sword.visible and h.spear.spear.visible)
	check("the choice is kept", Game.progress.hand == "bhala")
	await frames(30)
	h._start_attack(0)
	await tap("swap")
	check("not in the middle of a thrust", h.held == "bhala")
	await frames(40)
	await frames(20)
	check("but as soon as it is over: the bow, from this chapter on", h.held == "bow" and not sword.visible and not h.spear.spear.visible)
	await frames(30)
	await tap("swap")
	await frames(4)
	check("and round to the sword again", h.held == "talwar" and sword.visible)
	await hold("bhala")

	# --- taken in hand it goes round once, and any blow breaks that off
	await clear()
	await hold("talwar")
	await frames(30)
	h.take("bhala")
	await frames(6)
	check("taken in hand it goes round at his side", h.spear._mode == "round" and h.spear.slack < 0.12, "%s %.2f" % [h.spear._mode, h.spear.slack])
	await tap("attack")
	await frames(3)
	check("a thrust does not wait for it", h.spear._mode == "thrust", h.spear._mode)
	await frames(60)
	await hold("talwar")
	h.take("bhala")
	await frames(40)
	check("and it comes to rest with the point ahead", h.spear._mode == "guard", h.spear._mode)
	await clear()
	# --- it has weight
	h.take("bhala")
	await clear()
	var most := 0.0
	for i in 40:
		if i == 2:
			Input.action_press("attack")
		if i == 5:
			Input.action_release("attack")
		await get_tree().physics_frame
		var o: BhalaHold = h.spear
		most = maxf(most, (o.spear.global_transform * Vector3(0, 0, -BhalaHold.HEAD)).distance_to(o._tip))
	check("a thrust makes the shaft whip", most > 0.03, "%.2f m" % most)
	await frames(90)
	var rest: float = (h.spear.spear.global_transform * Vector3(0, 0, -BhalaHold.HEAD)).distance_to(h.spear._tip)
	check("and it comes to rest", rest < 0.03, "%.3f m" % rest)
	h.spear.met(true, true)
	var thrown := 0.0
	for i in 30:
		await get_tree().physics_frame
		thrown = minf(thrown, h.spear._back)
	check("a shield throws it back into his hands", thrown < -0.08, "%.2f m" % thrown)
	await frames(60)
	check("and he has it forward again", absf(h.spear._back) < 0.02)

	# --- how he holds it
	await clear()
	var axis: Array = h.spear.line()
	check("both hands are on the shaft", h.spear.slack < 0.08, "%.2f m" % h.spear.slack)
	for dx in [-1.0, 1.0]:
		var worst := 0.0
		h.rotation.y = -PI * 0.5 * dx
		for i in 4:
			h._start_attack(i)
			for k in 50:
				await get_tree().physics_frame
				if h.spear._t > BhalaHold.CHANGE:      # not while he shifts his grip
					worst = maxf(worst, h.spear.slack)
		check("and stay there through all four blows, facing %s" % ("right" if dx > 0.0 else "left"), worst < 0.12, "%.2f m" % worst)
	await clear()
	axis = h.spear.line()
	check("the point is before him", (axis[1].x - h.global_position.x) > 1.5, "%.1f m" % (axis[1].x - h.global_position.x))
	Input.action_press("block")
	await frames(15)
	check("he still blocks with the dhal", h.state == Hero3D.S.BLOCK and h._shielded() and h.spear._mode == "shield")
	var f := await man("soldier", 1.6)
	h._block_t = 1.0
	check("and it holds", h.take_hit({"damage": 10.0, "dir": Vector3(-1, 0, 0), "source": f}) == "blocked" and h.hp == h.MAX_HP)

	# --- reach and force
	var spear_far := await reach_of(0)
	await hold("talwar")
	var sword_far := await reach_of(0)
	check("the spear reaches further than the sword", spear_far >= sword_far + 0.3, "%.1f against %.1f m" % [spear_far, sword_far])
	await hold("bhala")
	var done := []
	for d in [1.5, 2.4]:
		await clear()
		f = await man("soldier", d)
		h._start_attack(0)
		await frames(40)
		done.append(900.0 - f.hp)
	check("on a man right before him it does less", done[0] > 0.0 and done[0] < done[1] * 0.85, "%.1f against %.1f" % done)
	await clear()
	f = await man("soldier", 2.3)
	for i in 4:
		h._start_attack(i)
		await frames(65)
	check("all four blows of the row strike", h._struck.size() == 1 and 900.0 - f.hp > 55.0, "%.0f" % (900.0 - f.hp))

	# --- a form that is not open yet is the ordinary move, never nothing
	h.storm = []
	for way in ["dodge", "jump"]:
		await clear()
		f = await man("soldier", 2.6)
		await tap(way)
		await frames(10)
		await tap("attack")
		await frames(35)
		check("%s, then attack before its form is open: he still strikes" % way, forms.size() == 1 and not StormForms.FORMS.has(forms[0]) and f.hp < 900.0, str(forms))

	# --- the forms
	h.storm = StormForms.FORMS.keys()
	for way in [["dodge", "s_step"], ["jump", "s_hail"]]:
		await clear()
		f = await man("soldier", 2.6)
		await tap(way[0])
		await frames(10)
		await tap("attack")
		await frames(35)
		check("%s, then attack: %s" % [way[0], StormForms.FORMS[way[1]].name], way[1] in forms and f.hp < 900.0, "%.0f" % (900.0 - f.hp))
	await clear()
	f = await man("soldier", 1.9)
	var behind := await man("soldier", -1.7)
	h._start_attack(3)
	await frames(50)
	check("THE WHIRLWIND strikes before and behind him", "s_ring" in forms and f.hp < 900.0 and behind.hp < 900.0)
	await clear()
	f = await man("soldier", 1.7)
	behind = await man("soldier", -1.7)
	h.veer = Hero3D.MAX_VEER
	await tap("special")
	var turned := false
	for i in 50:
		await get_tree().physics_frame
		turned = turned or h.spear.whirl
	check("heart full, at rest: EYE OF THE STORM", "s_eye" in forms and turned and f.hp < 900.0 and behind.hp < 900.0, "%.0f / %.0f" % [900.0 - f.hp, 900.0 - behind.hp])
	await frames(60)
	check("then he stands with it as before", not h.spear.whirl and h.state == Hero3D.S.MOVE)
	await clear()
	f = await man("soldier", 2.5)
	h.veer = Hero3D.MAX_VEER
	Input.action_press("move_right")
	await frames(2)
	await tap("special")
	Input.action_release("move_right")
	await frames(40)
	check("heart full, towards him: PIERCING GALE", "s_gale" in forms and f.hp < 900.0 and not h.spear.level, "%.0f" % (900.0 - f.hp))
	await clear()
	f = await man("soldier", 1.5)
	h.veer = Hero3D.MAX_VEER
	await tap("jump")
	await frames(12)
	await tap("special")
	await frames(60)
	check("heart full, in a jump: THE SKY SPEAR", "s_sky" in forms and f.hp < 900.0 and not h.spear.plunge, "%.0f" % (900.0 - f.hp))

	# --- the last form
	for arm in ["bhala", "talwar"]:
		await clear()
		await hold(arm)
		f = await man("captain", 2.0, 500.0)
		f.set_physics_process(true)
		f.hp = 40.0
		h.veer = Hero3D.MAX_VEER
		await tap("special")
		for i in 600:
			await get_tree().process_frame
			if h.state == Hero3D.S.MOVE and i > 20:
				break
		var want: String = {"bhala": "ruin", "talwar": "sunset"}[arm]
		check("%s: %s ends the duel, and he is himself again" % [arm, StormForms.of(want).name], want in forms and not f.alive() and h.state == Hero3D.S.MOVE and is_nan(h.spear.drive) and Engine.time_scale == 1.0, str(forms))

	# --- where both hands are wanted elsewhere
	await clear()
	await hold("bhala")
	h.empty_hands()
	check("at the ladder, at the bow: it is out of his hands", not h.spear.spear.visible and not h.with_bhala())
	h.arm()
	check("and back in them afterwards", h.spear.spear.visible and h.with_bhala() and not sword.visible)
	h.be_at_peace()
	check("at peace he carries neither", not h.spear.spear.visible and not h.with_bhala())

	print("RESULT %d/%d passed" % [passed, total])
	get_tree().quit(0 if passed == total else 1)
