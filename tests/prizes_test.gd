extends Node
## Arms taken from commanders: they drop, Pratap takes them up (walked there by
## the player or not), they are saved, seen in his hands, and change nothing but that.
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
	check("Attack +3: it cuts 3% harder", absf(tegha[0] - own[0] * 1.03) < 0.01, "%.1f, was %.1f" % [tegha[0], own[0]])
	check("Defence -3: a blow does him 3% more harm", is_equal_approx(hero._taken_k, 1.03))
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
	check("Guard +6: a caught blow costs 6% less; Defence adds up with the sword's", absf(both[1] - own[1] * 0.94) < 0.01 and is_equal_approx(hero._taken_k, 1.06), "%.1f, was %.1f" % [both[1], own[1]])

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
	check("Stamina +6: cuts tire him 6% less", absf(after - before * 0.94) < 0.01, "%.1f, was %.1f" % [after, before])
	WarPrizes.carry("khan_tegha")

	# --- the Faujdar's shield
	Game.progress.arms_won.append("faujdar_dhal")
	WarPrizes.carry("faujdar_dhal")
	hero.arm()
	check("the steel shield is on his arm, and only it", seen(hero._model, "_steel_") and not seen(hero._model, "_gilt_") and not seen(hero._model, "_shield_"))
	check("Defence +3 and -3 even out, Stamina -6 is felt", is_equal_approx(hero._taken_k, 1.0) and is_equal_approx(hero._tire_k, 1.06), "%.2f %.2f" % [hero._taken_k, hero._tire_k])
	hero.give_bhala([])
	hero.take("bhala")
	check("with the spear in his hands the sword at his side does nothing, the shield does", hero.with_bhala() and is_equal_approx(hero._cut_k, 1.0) and is_equal_approx(hero._taken_k, 0.97), "%.2f %.2f" % [hero._cut_k, hero._taken_k])
	hero.take("talwar")
	check("back in his hand it cuts harder again", is_equal_approx(hero._cut_k, 1.03))
	for id in WarPrizes.ARMS:
		var a: Dictionary = WarPrizes.ARMS[id]
		var n: Array = WarPrizes.POINTS.map(func(p): return int(a.get(p[0], 0)))
		if not (n == [0, 0, 0, 0] if id in WarPrizes.OWN.values() else n.max() > 0 and n.min() < 0) or String(a.tale).length() < 60:
			check("%s gives something and asks something" % id, false, str(n))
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
	check("three swords and both shields are offered", mine != null and page.find_children("Arm_*", "Button", true, false).size() == 5)
	if mine:
		mine.pressed.emit()
	await frames(2)
	check("a tap changes the sword", WarPrizes.carried("sword") == "talwar" and WarPrizes.carried("shield") == "kiladar_dhal")
	check("the page tells of it, and what its cuts do", page._shown == "talwar" and ArmsPage.pattern("talwar")[0].contains("Quick cut 13") and ArmsPage.pattern("talwar")[1] == "Together 73.", str(ArmsPage.pattern("talwar")))
	check("another sword, other numbers", ArmsPage.pattern("khan_tegha")[0].contains("Quick cut 13.4") and ArmsPage.pattern("khan_tegha")[1] == "Together 75.", str(ArmsPage.pattern("khan_tegha")))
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
