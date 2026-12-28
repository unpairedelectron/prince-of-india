extends Node
## The commander who learns: what he notices, that he says so before he uses it,
## what he does then, and how he is surprised.
## Run: godot --headless --path . --fixed-fps 60 res://tests/mind_test.tscn

var _ok := 0
var _bad := 0
var lv: SideLevel
var h: Hero3D
var b: Foe3D
var said: Array = []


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
	return f.call()


## Both whole, a little apart, and he does nothing but stand.
func stand(gap := 1.9) -> void:
	h.hp = h.MAX_HP
	h.stamina = 100.0
	h.state = Hero3D.S.MOVE
	h.global_position.x = 415.0
	b.hp = b.max_hp
	b.posture = 0.0
	b.broken = false
	b._seen = 0
	b._chain = []
	b.hold_off = 0.0
	b._go(Foe3D.S.CHASE)
	b._cool = 9.0
	b.tricks.wait = 99.0
	b.velocity = Vector3.ZERO
	b.global_position.x = 415.0 + gap
	h.rotation.y = -PI * 0.5
	await frames(4)


func forget() -> void:
	b.mind.knows = ""
	b.mind.expects = ""
	b.mind.openings.clear()
	b.mind.meets.clear()
	b.mind._due = []
	b.mind._calm = 0.0
	b.mind._rest = 0.0
	said.clear()


## One plain string is begun.
func cut() -> void:
	h._start_attack(0)
	await frames(3)


func _ready() -> void:
	Game.settings.difficulty = "normal"
	Game.progress.tricks_told = []
	Haldighati.start_at = "duel"
	lv = load("res://scenes/side/haldighati.tscn").instantiate()
	add_child(lv)
	Haldighati.start_at = ""
	h = lv.hero
	for i in 2400:
		await get_tree().physics_frame
		h.hp = 100.0
		if i % 40 < 20:
			Input.action_press("move_right")
		else:
			Input.action_release("move_right")
		if lv._phase == "boss" and h.input_enabled:
			break
	Input.action_release("move_right")
	await frames(3)                          # his entrance
	await until(func(): return not lv._entering and h.input_enabled and lv.hud._boss_box.visible, 900)
	b = lv.boss
	check("the commander has a mind", b.mind != null and b.mind._able() and b.mind.style == "bahlol")
	b.mind.said.connect(func(w, k): said.append([k, w, b.hold_off]))

	# --- always the same string
	forget()
	for i in 3:
		await stand()
		await cut()
	await stand()
	await frames(20)
	check("three times the same: he says nothing yet", b.mind.knows == "" and said.is_empty(), str(b.mind.openings))
	await cut()
	await stand()
	check("the fourth: he says so", await until(func(): return said.size() == 1, 240) and said[0][0] == "cuts" and b.mind.knows == "cuts", str(said))
	await get_tree().process_frame
	check("over his head, for all to read", lv.hud._speech.modulate.a > 0.5 and "count them" in lv.hud._speech.text and lv.hud._speech.position.x >= 0.0 and lv.hud._speech.position.x + lv.hud.SPEECH <= lv.hud._root.size.x, lv.hud._speech.text)
	check("and gives a step, he does not use it in the same breath", said[0][2] > 0.5 and b.mind.answers == 0)
	check("the way out is said too", await until(func(): return lv.hud._toast.text == FoeMind.HOW.cuts, 260))
	lv.hud.speak(b, FoeMind.WORDS.bahlol.dodge)
	lv.hud._keep_speech(0.0)
	check("the two are never written over each other", lv.hud._speech.position.y >= lv.hud._toast.position.y + lv.hud._toast.get_combined_minimum_size().y)
	await frames(60)
	await stand()
	var at := b.global_position.x
	var hp := b.hp
	b.mind._rest = 0.0
	await cut()
	check("now he is ready for it", b.mind.answers == 1 and b.state == Foe3D.S.GUARD)
	await frames(18)
	check("he is out of reach, unhurt", b.global_position.x - at > 0.9 and b.hp == hp, "%.2f m" % (b.global_position.x - at))
	check("and comes back in with a blow that can be seen", await until(func(): return b.state == Foe3D.S.TELEGRAPH, 90) and b._tele > 0.35, "%.2f s" % b._tele)
	await stand()
	await cut()
	check("not every time: he has to rest", b.mind.answers == 1)

	# --- surprised
	await stand()
	b.mind.opened("heavy")
	check("one other thing does not shake him", b.mind.knows == "cuts")
	b.mind.opened("air")
	check("two do: he has lost the thread, and his guard feels it", b.mind.knows == "" and b.posture > FoeMind.SHAKEN - 1.0 and lv.hud._toast.text == "YOU SURPRISED HIM", "%.1f" % b.posture)
	check("he says so", said[-1][0] == "lost")
	for i in 6:
		b.mind.opened("cuts")
	check("and for a while learns nothing new", b.mind._due.is_empty() and b.mind.knows == "")

	# --- a mixed way of fighting is never read
	forget()
	for i in 12:
		b.mind.opened(["cuts", "heavy", "air", "pass"][i % 4])
	check("who mixes his openings is not read", b.mind._due.is_empty() and b.mind.knows == "")
	for i in 8:
		b.mind.opened("pass")
	check("nor who only strikes out of a dodge: that is earned", b.mind._due.is_empty())

	# --- the spear and the bow: he comes in, and the shield holds
	for kind in ["thrust", "arrow"]:
		forget()
		await stand(3.4)
		b.mind.knows = kind
		at = b.global_position.x
		hp = b.hp
		b.mind.opened(kind)
		await frames(6)
		var r := b.take_hit({"damage": 40.0, "heavy": true, "dir": Vector3.RIGHT, "source": h} if kind == "thrust" else {"damage": 40.0, "heavy": true, "dir": Vector3.RIGHT, "source": h, "projectile": "arrow", "by_hand": true})
		await frames(12)
		check("%s: he comes in behind his shield" % kind, r == "guarded" and b.hp == hp and at - b.global_position.x > 0.5, "%s %.2f m" % [r, at - b.global_position.x])
	# --- the great powers are never read
	forget()
	await stand()
	b.mind.knows = "cuts"
	b.mind.opened("cuts")
	hp = b.hp
	b.take_hit({"damage": 20.0, "heavy": true, "power": true, "dir": Vector3.RIGHT, "source": h})
	check("one of the great powers goes through all the same", b.hp < hp)

	# --- how his blows are met
	forget()
	await stand()
	for i in 3:
		b.mind.met("dodge")
	check("who always rolls away is read too", await until(func(): return b.mind.expects == "dodge", 240) and said[-1][0] == "dodge")
	check("his blade waits for the roll", b.mind.shape(["slash", "backcut"]) == ["slash~", "backcut"] and b.mind.shape(["cleave"]) == ["cleave"])
	b.mind.met("block")
	b.mind.met("parry")
	check("done otherwise twice, he drops it", b.mind.expects == "" and b.mind.shape(["slash"]) == ["slash"])
	b.mind.expects = "block"
	var great := 0
	for i in 4:
		great += int(b.mind.shape(["slash"]) == ["cleave"])
	check("behind the shield: every other string is the great blow", great == 2)

	# --- a real block and a real dodge are seen
	forget()
	await stand(1.7)
	h.state = Hero3D.S.BLOCK
	h._block_t = 1.0
	b._wind_up("slash")
	await until(func():
		h.state = Hero3D.S.BLOCK
		h._block_t = 1.0
		return not b.mind.meets.is_empty() or b.state == Foe3D.S.RECOVER, 200)
	check("a caught blow is remembered as one", b.mind.meets == ["block"], str(b.mind.meets))

	# --- a fall
	b.mind.knows = "cuts"
	b.mind.openings = ["cuts", "cuts", "cuts", "cuts", "cuts"]
	said.clear()
	b.rally()
	check("after a fall he has to see it again, but not from the beginning", b.mind.knows == "" and b.mind.openings.size() == 1)
	b.hold_off = 0.0
	check("and has a word for it", await until(func(): return not said.is_empty(), 400) and said[0][0] == "fall")

	b.rally()
	said.clear()
	h.global_position.x -= 14.0
	b._cool = 9.0
	b.process_mode = Node.PROCESS_MODE_INHERIT
	for i in 40:
		b.global_position.x = h.global_position.x + 14.0
		await get_tree().physics_frame
	check("he does not talk to a man who is far away", said.is_empty(), str(said))

	# --- everybody has his words, and Easy is easier
	var all := true
	for who in FoeMind.WORDS:
		for k in ["cuts", "heavy", "air", "thrust", "arrow", "dodge", "parry", "block", "lost", "fall"]:
			all = all and String(FoeMind.WORDS[who].get(k, "")).length() in range(4, 62)
	for who in FoeMind.AGAIN:
		for k in FoeMind.AGAIN[who]:
			all = all and FoeMind.AGAIN[who][k].length() < 62 and FoeMind.AGAIN[who][k] != FoeMind.WORDS[who][k]
	check("said twice, it is not the same line", b.mind.words("block") != b.mind.words("block"))
	check("seven commanders with ten lines each, none too long", all and FoeMind.WORDS.keys() == BossTricks.OF.keys())
	check("he learns slower on Easy, faster on Hard", FoeMind.LEARNS.easy[1] > FoeMind.LEARNS.normal[1] and FoeMind.LEARNS.normal[1] > FoeMind.LEARNS.hard[1])
	print("RESULT %d passed, %d failed" % [_ok, _bad])
	get_tree().quit(1 if _bad else 0)
