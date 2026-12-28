extends Node
## Nothing is given back that was not earned: wounds stay, and after a fall the
## whole fight begins again, for both of them.
## Run: godot --headless --path . --fixed-fps 60 res://tests/fair_test.tscn

var _ok := 0
var _bad := 0
var lv: SideLevel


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


func _ready() -> void:
	for c in [["haldighati", Haldighati], ["dewair", Dewair], ["hills", Hills], ["kumbhalgarh", Kumbhalgarh], ["udaipur", Udaipur], ["chavand", Chavand]]:
		c[1].start_at = "duel"
		lv = load("res://scenes/side/%s.tscn" % c[0]).instantiate()
		add_child(lv)
		c[1].start_at = ""
		print("-- ", c[0])
		for i in 2400:                      # he walks into the arena
			await get_tree().physics_frame
			lv.hero.hp = 100.0
			if i % 40 < 20:
				Input.action_press("move_right")
			else:
				Input.action_release("move_right")
			if lv.get("_phase") == "boss" and lv.hero.input_enabled:
				break
		Input.action_release("move_right")
		var there := await until(func(): return lv.hud._boss_box.visible and is_instance_valid(lv.hud._boss) and lv.hero.input_enabled and lv.get("_phase") == "boss", 3000)
		check("the commander is there", there)
		if there:
			await _fight(lv.hud._boss)
		lv.queue_free()
		await frames(4)
	print("RESULT %d passed, %d failed" % [_ok, _bad])
	get_tree().quit(1 if _bad else 0)


func _fight(b: Foe3D) -> void:
	var h := lv.hero
	b._go(Foe3D.S.CHASE)
	for level in ["normal", "easy"]:     # on Easy his arm tires, else never
		Game.settings.difficulty = level
		b.rally()
		b.hold_off = 9.0                 # behind his shield, whatever comes
		var broke := 0
		for i in Foe3D.TIRES_LATER:
			b.take_hit({"damage": 1.0, "source": h, "dir": Vector3.RIGHT})
			broke += int(b.broken)
		check("on %s the eighth blow on his shield %s" % [level.capitalize(), "breaks it" if level == "easy" else "is one more"], broke == int(level == "easy"), str(broke))
	Game.settings.difficulty = "normal"
	b.rally()
	lv.lives = 9                         # three falls and still a fight: what the third one ends is for lives_test
	var dmg := b.damage
	var tele := b.telegraph
	for round_ in 3:
		h.hp = 55.0
		var a := h.hp
		h._iframes = 6.0
		await frames(240)
		if round_ == 0:
			check("his wounds do not close by themselves", h.hp <= a, "%.0f" % h.hp)
		b.hp = b.max_hp * 0.2
		b.posture = 60.0
		if b.tricks and b.tricks.great != "":
			b.tricks.due(3.0)
		h._iframes = 0.0
		h.state = Hero3D.S.MOVE
		h.ward = 0
		h.take_hit({"damage": 500.0, "dir": Vector3.LEFT, "source": b, "unblockable": true})
		await until(func(): return h.state != Hero3D.S.DEAD and h.hp > 0.0, 900)
		if round_ in [0, 2]:
			check("fall %d: both are whole again" % (round_ + 1), h.hp == h.MAX_HP and b.hp >= b.max_hp - 0.1 and b.posture < 1.0, "%.0f and %.0f of %.0f" % [h.hp, b.hp, b.max_hp])
	check("and he is no weaker or slower for it", b.damage >= dmg and b.telegraph <= tele + 0.001)
	check("his great thing waits until he is losing again", b.tricks == null or b.tricks.great not in b.tricks.kinds)
