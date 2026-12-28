extends Node
## The men who stand before a commander (Champion), what they say (Voices) and the
## life in their bodies (LivingBody).
## Run: godot --headless --path . --fixed-fps 60 res://tests/champion_test.tscn

var _ok := 0
var _bad := 0
var lv: SideLevel


func check(what: String, good: bool, note := "") -> void:
	_ok += int(good)
	_bad += int(not good)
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


func let_go() -> void:
	for a in ["attack", "jump", "move_right", "move_left", "block", "dodge", "special"]:
		Input.action_release(a)


func open(level: String, at: String) -> void:
	let_go()
	if lv:
		lv.queue_free()
		await frames(3)
	Engine.time_scale = 1.0
	lv = load("res://scenes/side/%s.tscn" % level).instantiate()
	lv.set("start_at", at)
	add_child(lv)
	await frames(20)


func champion(id: String) -> Champion:
	return lv.get_node_or_null("Champion_" + id)


func nobody() -> void:
	lv._pending.clear()
	for f: Foe3D in get_tree().get_nodes_in_group("foe3d"):
		if f != lv.get("boss"):
			f.queue_free()


func put(x: float) -> void:
	lv.hero.global_position = Vector3(x, lv.ground_at(x, 0.0) + 0.1, 0)
	lv.hero.velocity = Vector3.ZERO


func _ready() -> void:
	_words()
	await _the_fight()
	await _shortcuts()
	await _body()
	let_go()
	print("RESULT %d/%d" % [_ok, _ok + _bad])
	get_tree().quit(int(_bad > 0))


func _words() -> void:
	var all := Voices.lines()
	var missing := []
	for id: String in all:
		for l in ["hi", "en"]:
			if not ResourceLoader.exists(Voices.file(id, l)) or String(Voices._shape.get(id + "_" + l, "")).length() < 15:
				missing.append(id + "_" + l)
	check("every line is there in both languages", missing.is_empty(), "%d lines %s" % [all.size(), str(missing)])
	var silent := []
	for level: String in Champions.ALL:
		for w: Dictionary in Champions.of(level):
			if not all.has(w.id):
				silent.append(w.id)
		for what in ["_meet", "_half", "_end"]:
			if not all.has(Voices.COMMANDER[level] + what):
				silent.append(level + what)
		if not all.has(Voices.OPENING[level]):
			silent.append(level)
	check("every one of them has his words", silent.is_empty(), str(silent))
	var doors := Champions.ALL.keys().filter(func(l): return not Champions.of(l).any(func(w): return w.get("door", false)))
	check("before every commander stands a man of his", Champions.ALL.size() == 7 and doors.is_empty())


func _the_fight() -> void:
	await open("dewair", "yard")
	var c := champion("shield")
	check("he waits on his ground", c != null and not c.done and not c.on)
	if c == null:
		return
	nobody()
	for g: GroundHold in get_tree().get_nodes_in_group("ground_hold"):
		g._leave_it()
	var other := champion("yard")
	other.done = true
	await frames(5)
	lv.hero.hp = 40.0
	put(c.who.ground.x + 5.0)
	check("the fight begins when the hero comes in", await until(func(): return c.on, 240))
	await frames(20)
	check("he has a bar of his own and speaks", lv.hud._boss == c.man and lv.voices.last == "shield")
	check("his cloth is his own, and he has no last form", c.man.second and not c.man.at_end())
	check("he is no commander: his strength is less than half", c.man.max_hp < lv.boss.max_hp * 0.7, "%.0f of %.0f" % [c.man.max_hp, lv.boss.max_hp])
	check("the commander looks on", not lv.boss.is_physics_processing() and lv.boss.global_position.x >= c.who.ground.y + 3.9, "%s %.2f" % [lv.boss.is_physics_processing(), lv.boss.global_position.x])
	# the road is shut
	c.man.set_physics_process(false)
	c.man.global_position.z = -4.0
	put(c.who.ground.y - 1.2)
	Input.action_press("move_right")
	await frames(90)
	Input.action_release("move_right")
	check("nobody passes him", lv.hero.global_position.x < c.who.ground.y, "%.1f" % lv.hero.global_position.x)
	check("and the duel does not begin", lv._phase != "boss")
	# he falls against him
	c.man.hp = 60.0
	await frames(3)
	check("at two thirds he calls his men", c._sent >= 1 and not c._men.is_empty())
	var first := c.man.get_instance_id()
	lv.hero.take_hit({"damage": 9999.0, "dir": Vector3.LEFT, "unblockable": true})
	await until(func(): return lv.hero.state == Hero3D.S.DEAD, 30)
	await until(func(): return lv.hero.state != Hero3D.S.DEAD, 600)
	check("a fall: the hero stands before the line again, whole", lv.hero.global_position.x < c.who.ground.x + 6.0 and lv.hero.hp > lv.hero.MAX_HP - 1.0, "x %.1f hp %.0f" % [lv.hero.global_position.x, lv.hero.hp])
	put(c.who.ground.x + 5.0)
	check("and meets him again at full strength", await until(func(): return c.on and is_instance_valid(c.man) and c.man.get_instance_id() != first, 300) and c.man.hp > c.man.max_hp - 1.0)
	# he wins, wounded
	lv.hero.hp = 20.0
	var gold := lv._spoils + lv._brings
	c.man.broken = true
	c.man.hold_off = 0.0
	c.man.guards = 0
	c.man._go(Foe3D.S.STAGGER)
	c.man.take_hit({"damage": 99999.0, "dir": Vector3.RIGHT, "source": lv.hero, "heavy": true})
	await frames(3)
	check("he is down and the road is open", c.done and not c.on and c._walls.is_empty(), "%s hp %.0f state %d" % [c.on, c.man.hp, c.man.state])
	check("it pays, but less than a commander", lv._spoils + lv._brings - gold == Gear.PAY.second, "%d" % (lv._spoils + lv._brings - gold))
	check("only the worst of the wounds is bound", is_equal_approx(lv.hero.hp, lv.hero.MAX_HP * Champion.BOUND), "%.0f" % lv.hero.hp)
	check("put on record beyond him", absf(lv.cp_pos.x - (c.who.ground.y - Champion.OUT)) < 0.1)
	Engine.time_scale = 1.0
	put(360.0)
	check("then the commander comes", await until(func(): return lv._phase == "boss", 600))
	check("and the hero brings his wounds with him", lv.hero.hp < lv.hero.MAX_HP * 0.8, "%.0f" % lv.hero.hp)
	check("the commander speaks, and is answered", await until(func(): return "kiladar_meet" in lv.voices.spoken, 600) and await until(func(): return lv.voices.last.begins_with("pratap_answer"), 500), str(lv.voices.spoken))


func _shortcuts() -> void:
	await open("kumbhalgarh", "duel")
	await frames(30)
	var c := champion("mace")
	check("a duel begun beyond him goes on without him", c == null or c.done)
	await open("udaipur", "")
	c = champion("roof")
	check("on the roofs there is no walking round him", c.who.ground.x > 156.0 and c.who.ground.y < 170.4)
	for level: String in Champions.ALL:
		for w: Dictionary in Champions.of(level):
			if w.ground.y - w.ground.x < 13.0 or w.hp > 420.0:
				check("room and measure for " + w.id, false)


func _body() -> void:
	await open("haldighati", "duel")
	var h := lv.hero
	nobody()
	await frames(20)
	check("he has a living body", h.living != null and h.living._full)
	var boss: Foe3D = lv.boss
	boss.set_physics_process(false)
	h.input_enabled = true
	boss.global_position = h.global_position + Vector3(3.0, 0, 0)
	h.rotation.y = -PI * 0.5
	await frames(60)
	var sk := h._model.find_child("Skeleton3D", true, false) as Skeleton3D
	var got := [Vector3.ZERO]
	h.living.modification_processed.connect(func():
		var g: Transform3D = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head"))
		got[0] = (g.basis.orthonormalized() * h.living._rest).normalized())
	await frames(10)
	check("he looks at the man before him", got[0].x > 0.6 and absf(got[0].y) < 0.45, "%s floor %s proc %s turned %.2f mark %s state %d clip %s" % [got[0], h.is_on_floor(), h.is_physics_processing(), h.living._turn.get_angle(), h.living.mark, h.state, h._anim.current_animation])
	h.living.speak("999999999999999999999999999999".to_ascii_buffer())
	await frames(20)
	var mouth: float = h.living._at.open[0]
	check("his mouth moves when he speaks", mouth > 0.2 and mouth <= LivingBody.OPEN + 0.01, "%.2f" % mouth)
	await frames(100)
	check("and closes again", h.living._at.open[0] < 0.2, "%.2f" % h.living._at.open[0])
	var shut := [0.0]
	for i in 400:
		await get_tree().physics_frame
		shut[0] = maxf(shut[0], h.living._at.blink[0])
	check("he blinks", shut[0] > 0.7, "%.2f" % shut[0])
	nobody()
	await frames(60)
	h.living.struck(Vector3.LEFT, 1.0)
	await frames(5)
	check("a blow goes through him", h.living._jolt.length() > 0.05, "%.2f" % h.living._jolt.length())
	await frames(90)
	check("and he stands straight again", h.living._jolt.length() < 0.02, "%.3f %s" % [h.living._jolt.length(), h.living._jolt_v])
	var was: Variant = Game.settings.voices
	Game.settings.voices = "off"
	lv.voices._quiet = 0.0
	lv.voices.say("pratap_answer_3", h, 3)
	check("voices off: the words are still written", not lv.voices._p.playing and lv.hud._words.text.contains("I will not step back"))
	Game.settings.voices = was
