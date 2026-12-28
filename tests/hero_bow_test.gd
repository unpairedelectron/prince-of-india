extends Node
## The bow in the Rana's hands: when he has it, the quick arrow and the full one,
## the quiver, what a shield does, its forms, and that he is never left without
## anything to do.
## Run: godot --headless --path . --fixed-fps 60 res://tests/hero_bow_test.tscn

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
	h.answer_t = 0.0
	if h.bow:
		h.bow.refill()
	for p in lv.get_children():
		if p is Projectile3D:
			p.queue_free()
	h._buf = ""
	forms.clear()
	await frames(20)


func man(arch: String, dx: float, life := 900.0) -> Foe3D:
	var f := lv.foe(arch, X + dx, lv.y(X + dx), -1.0)
	f.hp = life
	f.max_hp = life
	f._cool = 99.0
	f.guards = 0
	f.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	f.process_mode = Node.PROCESS_MODE_DISABLED      # he stands, but he is there
	await frames(3)
	return f


func hold(what: String) -> void:
	h.take(what)
	await frames(8)


func full() -> void:
	Input.action_press("attack")
	await frames(48)
	Input.action_release("attack")


func _ready() -> void:
	# --- when he has it
	Game.progress = Game.FRESH.duplicate(true)
	check("not in the first two chapters", not StarForms.bow_open("haldighati") and not StarForms.bow_open("hills"))
	var last := 0
	var grows := true
	for s in MewarCampaign.STOPS.slice(2):
		var n := StarForms.open(s.id).size()
		grows = grows and n > last
		last = n
	check("each chapter from the third on opens one more form, all of them in the last", grows and last == StarForms.FORMS.size(), "%d" % last)
	Game.progress["forms_told"] = ["bhala"] + StormForms.FORMS.keys()
	check("he is told of the bow once, then of its forms", StormForms.news(MewarCampaign.STOPS[2].id) == "bow" and StormForms.news("hills") == "")
	StormForms.mark("bow")
	check("... then of its forms", StormForms.news(MewarCampaign.STOPS[2].id) == "b_step", StormForms.say("b_step"))

	Dewair.start_at = "duel"
	lv = load("res://scenes/side/dewair.tscn").instantiate()
	add_child(lv)
	await frames(5)
	h = lv.hero
	lv.set_process(false)
	lv.band.process_mode = Node.PROCESS_MODE_DISABLED    # his men would take the second enemy for themselves
	h.input_enabled = true
	h.formed.connect(func(w): forms.append(w))
	check("the level gives it to him, with this chapter's forms", h.bow != null and h.bow.stars == StarForms.open("dewair"))
	await clear()

	# --- the change
	var sword: Node3D = h._blade.mesh
	var seen := []
	for i in 3:
		await tap("swap")
		await frames(30)
		seen.append(h.held)
	check("the button goes round: spear, bow, sword", seen == ["bhala", "bow", "talwar"], str(seen))
	await tap("swap")
	await frames(30)
	await tap("swap")
	await frames(30)
	check("the bow is out, sword and spear are away", h.with_bow() and h.bow.hold.bow.visible and not sword.visible and not h.spear.spear.visible)
	check("the choice is kept", Game.progress.hand == "bow")

	# --- block
	Input.action_press("block")
	await frames(15)
	check("he still blocks with the dhal", h.state == Hero3D.S.BLOCK and h._shielded() and h.dhal.raised)
	var f := await man("soldier", 1.6)
	h._block_t = 1.0
	check("and it holds", h.take_hit({"damage": 10.0, "dir": Vector3(-1, 0, 0), "source": f}) == "blocked" and h.hp == h.MAX_HP)
	Input.action_release("block")
	await frames(15)
	check("then the bow is in his left hand again", h.state == Hero3D.S.MOVE and not h.bow.hold.aside and not h._shielded())

	# --- the arrow
	var quick := []
	for d in [1.2, 3.0, 6.0, 9.5]:
		for side in [1.0, -1.0]:
			await clear()
			f = await man("soldier", d * side)
			h.rotation.y = -PI * 0.5 * side
			await tap("attack")
			await frames(50)
			quick.append(900.0 - f.hp)
	check("a tap: an arrow that finds him, near and far, to both sides", quick.min() > 0.0, str(quick))
	await clear()
	f = await man("soldier", 6.0)
	await full()
	await frames(30)
	var great := 900.0 - f.hp
	check("a full bow strikes much harder", great > quick[4] * 1.8, "%.1f against %.1f" % [great, quick[4]])
	check("and he is ready again", h.state == Hero3D.S.MOVE)
	await clear()
	f = await man("soldier", 6.0)
	f.guards = 9
	await tap("attack")
	await frames(40)
	var held_off := f.hp == 900.0
	await full()
	await frames(30)
	check("a shield stops the quick one, not the full one", held_off and f.hp < 900.0, "%.1f" % (900.0 - f.hp))
	await clear()
	h.global_position.y += 0.0
	f = await man("soldier", 6.0)
	f.velocity.x = -3.0
	for i in 3:
		await tap("attack")
		for k in 28:
			f.global_position.x -= 3.0 / 60.0
			await get_tree().physics_frame
	check("a man who comes on is struck as well", f.hp < 900.0)
	await clear()
	f = await man("soldier", 6.0)
	Input.action_press("move_right")
	Input.action_press("attack")
	await frames(30)
	var went := h.global_position.x - X
	check("with the bow bent he goes step by step", went > 0.5 and went < 1.6 and h.state == Hero3D.S.ATTACK, "%.1f m" % went)
	h.take_hit({"damage": 5.0, "dir": Vector3(-1, 0, 0), "source": f, "unblockable": true})
	await frames(2)
	check("a blow stops the shot", h.state == Hero3D.S.HURT and not h.bow.hold.bent())
	await clear()
	Input.action_press("attack")
	await frames(20)
	await tap("dodge")
	await frames(3)
	h._buf = ""
	check("he can roll out of it", h.state == Hero3D.S.DODGE and not h.bow.hold.bent())
	await clear()
	Input.action_press("attack")
	await frames(20)
	Input.action_press("block")
	await frames(6)
	check("or take the shield instead", h.state == Hero3D.S.BLOCK)
	await clear()
	var mine := Warrior.enlist(lv, "mewar", Vector2(X + 3.0, 0.0), 1.0, false)
	f = await man("soldier", 6.0)
	await tap("attack")
	await frames(50)
	check("it passes his own men by", f.hp < 900.0 and not mine.fallen)
	mine.queue_free()

	# --- the quiver
	await clear()
	f = await man("soldier", 1.6)
	var low := 99
	for i in 11:
		await tap("attack")
		await frames(32)
		low = mini(low, h.bow.left)
	check("ten quick shots and it is empty", low == 0, "%d" % low)
	await frames(40)
	h.bow.left = 0
	var was := f.hp
	await tap("attack")
	await frames(25)
	check("with none left he strikes with the bow itself", f.hp < was and h.bow.hold.aside, "%.1f" % (was - f.hp))
	await frames(40)
	check("and holds it as before", not h.bow.hold.aside and h.state == Hero3D.S.MOVE)
	h.bow.left = 3
	await frames(60 * 6)
	check("ten are ten: none comes back by itself", h.bow.left == 3)
	h.veer = h.MAX_VEER
	await tap("special")
	await frames(110)
	check("nor by a power", h.bow.left <= 3, str(h.bow.left))
	lv._fill_quiver()
	check("a checkpoint or a duel fills the quiver", h.bow.left == HeroBow.QUIVER)

	# --- when his guard is down
	await clear()
	f = await man("captain", 6.0)
	f.state = Foe3D.S.TRICK                       # neither guarding nor open
	was = f.hp
	await full()
	await frames(40)
	var plain := was - f.hp
	await clear()
	f = await man("captain", 6.0)
	f.state = Foe3D.S.STAGGER
	was = f.hp
	await full()
	await frames(40)
	check("an arrow into the opening bites half as deep again", plain > 20.0 and absf((was - f.hp) / plain - HeroBow.OPENED) < 0.03 and h.bow.openings > 0, "%.1f and %.1f" % [plain, was - f.hp])
	h.bow.refill()
	lv._say_open()
	check("and he is told so", lv.hud._toast.text.contains("SHOOT NOW"))
	h.bow.left = 1
	await tap("attack")
	await frames(40)
	check("an empty quiver is said once", lv.hud._toast.text.contains("quiver is empty"), lv.hud._toast.text)
	h.bow.refill()

	# --- what is in the way
	await clear()
	var wall := StakeWall.across(lv, X + 4.0)
	for i in 4:
		if is_instance_valid(wall) and wall.blows < StakeWall.BLOWS:
			await tap("attack")
			await frames(50)
	check("stakes across the road come down", not is_instance_valid(wall) or wall.blows >= StakeWall.BLOWS)
	if is_instance_valid(wall):
		wall.queue_free()

	# --- before a form is open: still a shot
	h.bow.stars = []
	for way in ["dodge", "jump"]:
		await clear()
		f = await man("soldier", 4.5)
		await tap(way)
		await frames(12)
		await tap("attack")
		await frames(55)
		check("%s, then attack always shoots" % way, f.hp < 900.0, "%.0f" % (900.0 - f.hp))
	await clear()
	f = await man("soldier", 3.0)
	h.veer = Hero3D.MAX_VEER
	await tap("jump")
	await frames(12)
	await tap("special")
	await frames(110)
	check("the heart in a jump before its form: the rain", "b_rain" in forms and f.hp < 900.0 and h.state == Hero3D.S.MOVE, "%.0f" % (900.0 - f.hp))

	# --- the forms
	h.bow.stars = StarForms.FORMS.keys()
	await clear()
	f = await man("soldier", 4.0)
	f.guards = 9
	h.answer_t = 1.0
	await tap("dodge")
	await frames(12)
	h.answer_t = 1.0
	await tap("attack")
	await frames(40)
	check("dodge, then attack: SHOOTING STAR, and after a blow slipped no guard stops it", "b_step" in forms and f.hp < 900.0, "%.0f" % (900.0 - f.hp))
	await clear()
	f = await man("soldier", 3.5)
	var shots := h.bow.shots
	await tap("jump")
	await frames(12)
	await tap("attack")
	await frames(60)
	check("jump, then attack: FALLING STARS, three of them", "b_fall" in forms and h.bow.shots - shots == 3 and 900.0 - f.hp > 20.0, "%.0f" % (900.0 - f.hp))
	await clear()
	f = await man("soldier", 3.0)
	var behind := await man("soldier", 5.5)
	await full()
	await frames(30)
	check("a full bow: STARS IN A ROW, through both of them", f.hp < 900.0 and behind.hp < 900.0)
	await clear()
	f = await man("soldier", 3.0)
	h.veer = Hero3D.MAX_VEER
	await tap("special")
	await frames(120)
	check("heart full, at rest: RAIN OF STARS", "b_rain" in forms and f.hp < 900.0 and h.state == Hero3D.S.MOVE, "%.0f" % (900.0 - f.hp))
	await clear()
	f = await man("soldier", 3.0)
	behind = await man("soldier", 7.0)
	h.veer = Hero3D.MAX_VEER
	Input.action_press("move_right")
	await frames(2)
	await tap("special")
	Input.action_release("move_right")
	await frames(90)
	check("heart full, towards him: THE COMET, through them all", "b_comet" in forms and f.hp < 900.0 and behind.hp < 900.0 and h.state == Hero3D.S.MOVE, "%.0f / %.0f" % [900.0 - f.hp, 900.0 - behind.hp])
	await clear()
	f = await man("soldier", 2.2)
	behind = await man("soldier", -2.2)
	h.veer = Hero3D.MAX_VEER
	await tap("jump")
	await frames(12)
	await tap("special")
	await frames(90)
	check("heart full, in a jump: CROWN OF STARS, to both sides", "b_crown" in forms and f.hp < 900.0 and behind.hp < 900.0 and h.state == Hero3D.S.MOVE, "%.0f / %.0f" % [900.0 - f.hp, 900.0 - behind.hp])

	# --- the last form
	await clear()
	f = await man("captain", 2.0, 500.0)
	f.process_mode = Node.PROCESS_MODE_INHERIT
	f.hp = 40.0
	h.veer = Hero3D.MAX_VEER
	await tap("special")
	for i in 700:
		await get_tree().process_frame
		if h.state == Hero3D.S.MOVE and i > 20:
			break
	check("THE POLE STAR ends the duel, and he is himself again", "pole" in forms and not f.alive() and h.state == Hero3D.S.MOVE and Engine.time_scale == 1.0, str(forms))

	# --- the bow bends, sings and jumps; the thumb aims it
	await clear()
	Input.action_press("attack")
	await frames(45)
	check("drawn, the limbs bend with the string", h.bow.hold._bent > 0.95, "%.2f" % h.bow.hold._bent)
	var dots: MultiMeshInstance3D = h.bow._dots
	check("the way of the arrow is shown", dots != null and dots.visible)
	Input.action_release("attack")
	var over := 0.0
	var still := 0.0
	for i in 60:
		await get_tree().physics_frame
		over = minf(over, h.bow.hold._bent)
		still = absf(h.bow.hold._bent)
	check("let go, they fly back past their rest and settle", over < -0.05 and still < 0.02, "%.2f, %.3f" % [over, still])
	check("and the points of light are gone", not dots.visible)
	await clear()
	f = await man("soldier", 5.0)
	var high := [0.0, 0.0, 0.0]
	for i in 3:
		h.bow.refill()
		Input.action_press("attack")
		if i:
			Input.action_press("move_up" if i == 1 else "move_down")
		await frames(45)
		high[i] = h.bow.hold.pitch
		for a in ["move_up", "move_down", "attack"]:
			Input.action_release(a)
		await frames(50)
	check("up and down aim it higher and lower", high[1] > high[0] + 0.3 and high[2] < high[0] - 0.3, str(high))

	# --- no arrow of his stays about
	await clear()
	f = await man("captain", 4.0)
	f.process_mode = Node.PROCESS_MODE_INHERIT
	for i in 4:
		await tap("attack")
		await frames(35)
	await frames(240)
	check("no arrow stays in a man who fights on", f.find_children("*", "", true, false).filter(func(n): return n is Projectile3D).is_empty())

	# --- where both hands are wanted elsewhere
	await clear()
	h.empty_hands()
	check("at the ladder it is out of his hands", not h.bow.hold.bow.visible and not h.with_bow())
	h.arm()
	check("and back in them afterwards", h.bow.hold.bow.visible and h.with_bow() and not sword.visible)
	h.take("talwar")
	check("the sword: his shield is on his arm again", sword.visible and h._shielded() and not h.bow.hold.bow.visible)
	h.take("bow")
	h.be_at_peace()
	check("at peace he carries none", not h.bow.hold.bow.visible and not h.with_bow())

	# --- Amar Singh's shield is of one piece with his steel
	var both := []
	for who in ["amar", "pratap"]:
		var m: Node = load("res://assets/3d/cast/%s.glb" % who).instantiate()
		add_child(m)
		var sk := m.find_child("Skeleton3D", true, false) as Skeleton3D
		both.append(sk.find_children("*_metal", "MeshInstance3D", true, false).any(func(mi): return HeroBow._bare(mi.mesh, sk) != null))
		m.queue_free()
	check("Amar Singh too lays the shield aside to shoot", both == [true, false], str(both))

	print("RESULT %d/%d passed" % [passed, total])
	get_tree().quit(0 if passed == total else 1)
