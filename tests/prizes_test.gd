extends Node
## Arms taken from commanders: they drop, Pratap takes them up (walked there by
## the player or not), they are saved, seen in his hands, and do what the page
## says: each next one more than the last, and none of them anything less.
## Run: godot --headless --path . --fixed-fps 60 res://tests/prizes_test.tscn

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


func seen(model: Node, tag: String) -> bool:
	return model.find_children("*" + tag + "*", "MeshInstance3D", true, false).any(func(m): return m.visible)


func open(chapter: String) -> void:
	if lv:
		lv.queue_free()
		await frames(3)
	Haldighati.start_at = "duel"
	Dewair.start_at = "duel"
	Hills.start_at = "duel"
	lv = load("res://scenes/side/%s.tscn" % chapter).instantiate()
	add_child(lv)
	await until(func(): return lv.hero != null and is_instance_valid(lv.boss), 300)
	await frames(100)
	Haldighati.start_at = ""
	Dewair.start_at = ""
	Hills.start_at = ""
	if chapter == "hills":
		lv.hero.global_position.x = Hills.ARENA.x + 4.0
	if chapter == "dewair":
		lv.hero.global_position.x = Dewair.ARENA.x + 6.0
	await until(func(): return lv.get("_phase") == "boss", 600)


func prize() -> WarPrize:
	for c in lv.get_children():
		if c is WarPrize and not c.is_queued_for_deletion():
			return c
	return null


## What one cut and one caught blow come to.
func measure() -> Array:
	var h := lv.hero
	var f := lv.foe("brute", h.global_position.x + 1.5, h.global_position.y)
	f.set_physics_process(false)
	var hp := f.hp
	h._land(f, f.global_position + Vector3.UP, 20.0, true, Vector3.RIGHT)
	var cut := hp - f.hp
	f.queue_free()
	h.hp = 100.0
	h.stamina = 100.0
	h._iframes = 0.0
	h.state = Hero3D.S.BLOCK
	h._block_t = 1.0
	h.take_hit({"damage": 10.0, "dir": -h.forward()})
	var cost := 100.0 - h.stamina
	h.state = Hero3D.S.MOVE
	Engine.time_scale = 1.0
	return [cut, cost]


func fresh() -> void:
	Game.progress.arms_won = []
	Game.progress.sword = "talwar"
	Game.progress.shield = "dhal"
	Game.progress.hand = "talwar"
	Game.progress.practice = {}


func _ready() -> void:
	fresh()
	check("he starts with his own", WarPrizes.carried("sword") == "talwar" and WarPrizes.carried("shield") == "dhal" and not WarPrizes.any_won())
	WarPrizes.carry("khan_tegha")
	check("he cannot carry what he has not won", WarPrizes.carried("sword") == "talwar")

	# --- Bahlol's sword: the player walks to it
	await open("haldighati")
	var hero := lv.hero
	check("only his own arms show", seen(hero._model, "_weapon_") and seen(hero._model, "_shield_") and not seen(hero._model, "_tegha_") and not seen(hero._model, "_gilt_"))
	var own := measure()
	hero.global_position.x = lv.boss.global_position.x - 4.0
	var boss: Foe3D = lv.boss
	boss.take_hit({"damage": 9999.0, "dir": Vector3(1, 0, 0)})
	check("his sword leaves his hand", await until(func(): return prize() != null, 300) and not seen(boss._model, "_weapon_"))
	var p := prize()
	await frames(45)
	var line := p._blade_line()
	var at: Transform3D = p._mi.global_transform
	var point: float = (at * (line[2] + line[0] * line[3] * 0.5)).y - p.global_position.y
	var grip: float = (at * (line[2] - line[0] * line[3] * 0.5)).y - p.global_position.y
	check("it stands in the earth, grip up", p._down and point < -0.05 and point > -0.35 and grip > 0.6, "point %.2f m, grip %.2f m" % [point, grip])
	check("he is asked to take it, and can walk", lv.hud._prompt.text == "Take up his sword" and hero.input_enabled)
	Input.action_press("move_right")
	var walked := await until(func(): return not hero.input_enabled, 240)
	Input.action_release("move_right")
	check("walking to it is enough", walked)
	check("he takes it up", await until(func(): return WarPrizes.owned("khan_tegha"), 300))
	check("and carries it", WarPrizes.carried("sword") == "khan_tegha" and seen(hero._model, "_tegha_") and not seen(hero._model, "_weapon_"))
	check("his blade is traced from the new sword", "_tegha_" in String(hero._blade.mesh.name))
	check("then Bahlol's men come over", await until(func(): return lv.khan_men.any(func(w): return is_instance_valid(w) and w._laid != null), 900))
	check("and he can go on", await until(func(): return lv._phase == "elephant", 1200))
	var tegha := measure()
	check("Attack +4: it cuts 4% harder", absf(tegha[0] - own[0] * 1.04) < 0.01, "%.1f, was %.1f" % [tegha[0], own[0]])
	check("a blow does him no more harm than before", is_equal_approx(hero._taken_k, 1.0) and is_equal_approx(hero._tire_k, 1.0))
	var lord := lv.foe("captain", hero.global_position.x + 1.5, hero.global_position.y)
	lord.set_physics_process(false)
	var shaken := func(k: float) -> float:
		hero._force_k = k
		lord.posture = 0.0
		lord.broken = false
		lord.state = Foe3D.S.STAGGER
		lord._pressure = 0
		lord.take_hit({"damage": 1.0, "heavy": true, "dir": Vector3.RIGHT, "source": hero, "shake": 1.0})
		return lord.posture
	var plain: float = shaken.call(1.0)
	var hard: float = shaken.call(WarPrizes.factor("force", ["khan_tegha"]))
	check("Force +6: it wears a commander's guard down 6% more", plain > 0.0 and absf(hard - plain * 1.06) < 0.01, "%.2f, was %.2f" % [hard, plain])
	hero.outfit()
	check("and that is what is in his hand", is_equal_approx(hero._force_k, 1.06))
	lord.queue_free()
	check("blocks cost the same", absf(tegha[1] - own[1]) < 0.01)

	# --- the Kiladar's shield: the player does nothing
	await open("dewair")
	hero = lv.hero
	check("the sword goes with him to Dewair", seen(hero._model, "_tegha_"))
	boss = lv.boss
	boss.turning = 0.0
	boss.take_hit({"damage": 9999.0, "dir": Vector3(1, 0, 0)})
	check("his shield leaves his arm", await until(func(): return prize() != null, 300) and not seen(boss._model, "_shield_"))
	hero.input_enabled = false
	check("left alone, Pratap goes and takes it", await until(func(): return WarPrizes.owned("kiladar_dhal"), 1200))
	check("it is on his arm", seen(hero._model, "_gilt_") and not seen(hero._model, "_shield_") and seen(hero._model, "_tegha_"))
	check("then the garrison lays down its swords", await until(func(): return not lv.garrison.is_empty() and lv.garrison.all(func(w): return not is_instance_valid(w) or w._laid != null), 1500))
	check("and the victory is kept, before the ride begins", await until(func(): return MewarCampaign.won("dewair"), 600) and lv.chase == null)
	hero.set_physics_process(false)
	var both := measure()
	check("Guard +10, Defence +2: a caught blow costs 10% less, any other hurts 2% less", absf(both[1] - own[1] * 0.90) < 0.01 and is_equal_approx(hero._taken_k, 0.98), "%.1f, was %.1f" % [both[1], own[1]])

	# --- the captain of the column: his shamshir
	var tired := func(h: Hero3D) -> float:
		h.stamina = 100.0
		h.state = Hero3D.S.MOVE
		h._start_attack(0)
		var used := 100.0 - h.stamina
		h.state = Hero3D.S.MOVE
		return used
	await open("hills")
	hero = lv.hero
	var before: float = tired.call(hero)
	boss = lv.boss
	boss.turning = 0.0
	hero.input_enabled = false
	boss.take_hit({"damage": 9999.0, "dir": Vector3(1, 0, 0)})
	check("the captain's shamshir leaves his hand", await until(func(): return prize() != null, 300) and not seen(boss._model, "_weapon_"))
	check("Pratap takes it", await until(func(): return WarPrizes.owned("salar_shamshir"), 1200))
	check("it is in his hand, and only it", seen(hero._model, "_shamshir_") and not seen(hero._model, "_weapon_") and not seen(hero._model, "_tegha_"))
	await until(func(): return lv._done, 1500)
	hero.set_physics_process(false)
	var after: float = tired.call(hero)
	check("Stamina +8: cuts tire him 8% less", absf(after - before * 0.92) < 0.01, "%.1f, was %.1f" % [after, before])
	WarPrizes.carry("khan_tegha")

	# --- the Faujdar's shield
	Game.progress.arms_won.append("faujdar_dhal")
	WarPrizes.carry("faujdar_dhal")
	hero.arm()
	check("the steel shield is on his arm, and only it", seen(hero._model, "_steel_") and not seen(hero._model, "_gilt_") and not seen(hero._model, "_shield_"))
	check("Defence +6, Stamina +5", is_equal_approx(hero._taken_k, 0.94) and is_equal_approx(hero._tire_k, 0.95), "%.2f %.2f" % [hero._taken_k, hero._tire_k])
	hero.give_bhala([])
	hero.take("bhala")
	check("the spear is as good as his best blade, and Attack +4, Stamina +6 of its own", hero.with_bhala() and is_equal_approx(hero._cut_k, 1.09) and is_equal_approx(hero._force_k, 1.06) and is_equal_approx(hero._tire_k, 0.81) and is_equal_approx(hero._taken_k, 0.94), "%.2f %.2f %.2f" % [hero._cut_k, hero._tire_k, hero._taken_k])
	hero.give_bow([])
	hero.take("bow")
	check("the bow too, with Attack +4 and Force +6", hero.with_bow() and is_equal_approx(hero._cut_k, 1.09) and is_equal_approx(hero._force_k, 1.12), "%.2f %.2f" % [hero._cut_k, hero._force_k])
	hero.take("talwar")
	check("back in his hand it cuts harder again", is_equal_approx(hero._cut_k, 1.04))
	for id in WarPrizes.ARMS:
		var a: Dictionary = WarPrizes.ARMS[id]
		var n: Array = WarPrizes.POINTS.map(func(p): return int(a.get(p[0], 0)))
		if n.min() < 0 or (n.max() > 0) == (id in WarPrizes.OWN.values()) or String(a.tale).length() < 60:
			check("%s: his own are the measure, the others only add" % id, false, str(n))
	# in the order in which they are won: nowhere worse, somewhere better
	for slot in ["sword", "shield"]:
		var last: Array = [0, 0, 0, 0, 0]
		for s in MewarCampaign.STOPS:
			if WarPrizes.ARMS.get(s.get("prize", ""), {}).get("slot", "") != slot:
				continue
			var now: Array = WarPrizes.POINTS.map(func(p): return WarPrizes.points(s.prize, p[0]))
			check("%s is better than the one before it, and nowhere worse" % WarPrizes.ARMS[s.prize].name, range(5).all(func(i): return now[i] >= last[i]) and now != last, "%s after %s" % [now, last])
			last = now
	for id in WarPrizes.LONG:
		check("the %s is never behind any blade he has" % id, WarPrizes.in_slot("sword").all(func(s): return WarPrizes.POINTS.all(func(p): return WarPrizes.points(id, p[0]) >= WarPrizes.points(s, p[0]))))

	# --- practice: two steps for each piece, wherever he likes
	Game.progress.practice = {}
	var had := WarPrizes.steps()
	check("two steps for every piece taken", had == Game.progress.arms_won.size() * 2 and WarPrizes.steps_left() == had, str(had))
	for i in 9:
		WarPrizes.practise("attack", 1)
	check("no more than six in one thing", WarPrizes.practised("attack") == 6 and WarPrizes.steps_left() == had - 6)
	for i in 9:
		WarPrizes.practise("stamina", 1)
	check("and no more than he has", WarPrizes.steps_left() == 0 and WarPrizes.practised("stamina") == had - 6 and not WarPrizes.practise("guard", 1), str(Game.progress.practice))
	hero.outfit()
	check("it is felt with what he holds", is_equal_approx(hero._cut_k, 1.10) and is_equal_approx(hero._tire_k, 0.95 - (had - 6) * 0.02), "%.2f %.2f" % [hero._cut_k, hero._tire_k])
	check("a step can be taken back", WarPrizes.practise("attack", -1) and WarPrizes.steps_left() == 1 and WarPrizes.practise("force", 1))
	Game.progress.practice = {"attack": 99, "force": "x", "defence": -4, "stamina": 99}
	check("a spoilt save gives him no more than his due", WarPrizes.steps_left() == 0 and WarPrizes.practised("attack") == 6 and WarPrizes.practised("force") == 0 and WarPrizes.practised("defence") == 0)
	Game.progress.practice = {}
	hero.outfit()

	# --- the spear and the bow, once they are sold: not without having them
	Game.progress.side_done = {"haldighati": true, "hills": true}
	check("nothing is sold yet: both are there", not Premium.selling and StormForms.bhala_open("dewair") and StarForms.bow_open("dewair"))
	Premium.selling = true
	check("sold and not his: neither is there, nor spoken of", not StormForms.bhala_open("dewair") and not StarForms.bow_open("dewair") and StormForms.news("dewair") == "")
	Game.progress.owned_iap = [Premium.PACK]
	check("sold and his: both", StormForms.bhala_open("dewair") and StarForms.bow_open("dewair"))
	Premium.selling = false
	Game.progress.owned_iap = []
	Game.progress.side_done = {}
	Game.progress.arms_won.erase("faujdar_dhal")
	WarPrizes.carry("kiladar_dhal")

	# --- kept, and once only
	Game.progress.arms_won = []
	Game.progress.sword = "talwar"
	Game.load_game()
	check("saved", WarPrizes.owned("khan_tegha") and WarPrizes.owned("kiladar_dhal") and WarPrizes.carried("sword") == "khan_tegha")
	await open("haldighati")
	lv.boss.take_hit({"damage": 9999.0, "dir": Vector3(1, 0, 0)})
	var twice := await until(func(): return prize() != null, 400)
	check("a second win drops nothing", not twice)

	# --- the choice on the map
	lv.queue_free()
	Game.progress.side_done = {"haldighati": true}
	var m: CampaignMap = load(Game.SCENE_MAP).instantiate()
	add_child(m)
	await frames(5)
	m.choose(0)
	await frames(2)
	var b: Button = m._box.find_child("Carrying", true, false)
	check("the map shows what he carries", b != null)
	if b:
		b.pressed.emit()
	await frames(2)
	var page: ArmsPage = m.find_child("ArmsPage", true, false)
	var mine: Button = page.find_child("Arm_talwar", true, false)
	check("three swords are offered", mine != null and page.find_children("Arm_*", "Button", true, false).size() == 3)
	if mine:
		mine.pressed.emit()
	await frames(2)
	check("a tap changes the sword", WarPrizes.carried("sword") == "talwar" and WarPrizes.carried("shield") == "kiladar_dhal")
	check("the page tells of it, and what its cuts do", page._shown == "talwar" and ArmsPage.pattern("talwar")[0].contains("Quick cut 13") and ArmsPage.pattern("talwar")[1].begins_with("Together 73."), str(ArmsPage.pattern("talwar")))
	check("another sword, other numbers", ArmsPage.pattern("khan_tegha")[0].contains("Quick cut 13.5") and ArmsPage.pattern("khan_tegha")[1].begins_with("Together 76."), str(ArmsPage.pattern("khan_tegha")))
	var tap := func(what: String):
		(page.find_child(what, true, false) as Button).pressed.emit()
		await frames(2)
	await tap.call("Part_shield")
	check("his shields have a part of their own", page.find_children("Arm_*", "Button", true, false).size() == 2 and page._shown == "kiladar_dhal")
	await tap.call("Part_long")
	await tap.call("Arm_bow")
	check("the bow is not his before its chapter, and the page says so", ArmsPage.state_of("bow") == "From chapter 3" and Game.progress.hand == "talwar" and page._shown == "bow")
	await tap.call("Arm_bhala")
	check("the spear can be taken in hand", Game.progress.hand == "bhala" and ArmsPage.state_of("bhala") == "In hand" and ArmsPage.state_of("talwar") == "At his side")
	await tap.call("Part_practice")
	var had_left := WarPrizes.steps_left()
	await tap.call("More_guard")
	check("a tap places a step of practice", WarPrizes.practised("guard") == 1 and WarPrizes.steps_left() == had_left - 1 and (page.find_child("Steps_guard", true, false) as Label).text == "1 of 6")
	await tap.call("Less_guard")
	check("and takes it back", WarPrizes.practised("guard") == 0)
	await tap.call("Part_sword")
	await tap.call("Arm_talwar")
	check("a blade in hand again", Game.progress.hand == "talwar" and ArmsPage.state_of("talwar") == "In hand")
	(page.find_child("Done", true, false) as Button).pressed.emit()
	await frames(2)
	check("Done leads back to the map", m.find_child("ArmsPage", true, false) == null and m._box.find_child("Carrying", true, false) != null)
	fresh()
	m.choose(0)
	await frames(2)
	check("with nothing won there is no choice to make", m._box.find_child("Carrying", true, false) == null)
	Game.progress.side_done = {}
	CampaignMap.just_won = ""
	Game.save_game()
	print("RESULT %d passed, %d failed" % [_ok, _bad])
	get_tree().quit(1 if _bad else 0)
