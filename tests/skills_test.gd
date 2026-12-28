extends Node
## One skill for each of his arms: bought with gold, felt only with that piece in hand.
## SHOTS=folder saves the page of his arms (needs a display).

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


func hold(sword: String, shield: String, skills: Array) -> void:
	Game.progress.arms_won = WarPrizes.ARMS.keys().filter(func(i): return not i in WarPrizes.OWN.values())
	Game.progress.practice = {}
	Game.progress.gear = {}
	Game.progress.sword = sword
	Game.progress.shield = shield
	Game.progress.skills = skills
	lv.hero.arm()
	lv.hero._companion = 0.0
	lv.hero._wall = 0.0


## What a cut (i: which in the row) takes from somebody; `left`: his health before it, 0..1.
func cut(c: Dictionary, i: int, left := 1.0) -> float:
	var h := lv.hero
	var f := lv.foe("brute", h.global_position.x + 1.5, h.global_position.y)
	f.set_physics_process(false)
	f.hp = f.max_hp * left
	var was := f.hp
	h.kindled = 0.0
	h._cut = c
	h._combo = i
	h._land(f, f.global_position + Vector3.UP, 10.0, false, Vector3.RIGHT)
	Engine.time_scale = 1.0
	await get_tree().create_timer(0.3).timeout
	var took := was - f.hp
	f.queue_free()
	return took


func blow(fresh: bool) -> String:
	var h := lv.hero
	h._iframes = 0.0
	h.state = Hero3D.S.BLOCK
	h._block_t = 0.0 if fresh else 1.0
	var got := h.take_hit({"damage": 10.0, "dir": -h.forward()})
	h.state = Hero3D.S.MOVE
	Engine.time_scale = 1.0
	return got


func near(a: float, b: float) -> bool:
	return absf(a - b) < 0.02


func _ready() -> void:
	seed(3)
	check("one skill for every blade and every shield", ArmSkills.ALL.keys() == WarPrizes.ARMS.keys())
	Game.progress.arms_won = []
	Game.progress.skills = []
	Game.progress.bought = []
	Game.progress.gold = 199
	check("he cannot pay: not taught", not ArmSkills.learn("talwar") and Gear.gold() == 199)
	Game.progress.gold = 1000
	check("he does not have it: not taught", not ArmSkills.learn("khan_gurz") and Gear.gold() == 1000)
	check("taught for gold", ArmSkills.learn("talwar") and Gear.gold() == 800)
	check("not the same thing twice", not ArmSkills.learn("talwar") and Gear.gold() == 800)
	Game.load_game()
	check("on disk at once, with the gold gone", ArmSkills.learnt("talwar") and Gear.gold() == 800)
	Game.progress.skills = "spoilt"
	check("a spoilt save teaches him nothing", not ArmSkills.learnt("talwar"))

	Hills.start_at = "duel"
	lv = load("res://scenes/side/hills.tscn").instantiate()
	add_child(lv)
	await frames(60)
	Hills.start_at = ""
	lv.set_physics_process(false)
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f != lv.boss:
			f.queue_free()
	lv.boss.set_physics_process(false)
	lv.boss.global_position.x += 30.0
	var h := lv.hero
	h.set_physics_process(false)
	h.input_enabled = true
	var row := Hero3D.CUTS

	hold("talwar", "dhal", [])
	check("untaught, a blow turned changes nothing", blow(true) == "parried" and near(await cut(row[0], 0), 10.0))
	hold("talwar", "dhal", ["talwar"])
	blow(true)
	check("Old Companion: the cut after it 40% harder", near(await cut(row[0], 0), 14.0))
	check("and only that one", near(await cut(row[0], 0), 10.0))
	blow(false)
	check("a blow merely caught does not wake it", near(await cut(row[0], 0), 10.0))

	hold("khan_tegha", "dhal", ["khan_tegha"])
	var k: float = 10.0 * h._cut_k
	check("Gathering Storm: 0, 8, 16, 24%", near(await cut(row[0], 0), k) and near(await cut(row[1], 1), k * 1.08) and near(await cut(row[2], 2), k * 1.16) and near(await cut(row[3], 3), k * 1.24))
	hold("talwar", "dhal", ["khan_tegha"])
	check("not with another sword in his hand", near(await cut(row[3], 3), 10.0))

	hold("salar_shamshir", "dhal", ["salar_shamshir"])
	k = 10.0 * h._cut_k
	var twice := await cut(Hero3D.PASS, 1)
	check("Second Fang: the passing cut, and half of it again", near(twice, k * 1.5), "%.2f of %.2f" % [twice, k])
	check("no other cut does", near(await cut(row[1], 1), k))

	hold("sardar_tabar", "dhal", ["sardar_tabar"])
	k = 10.0 * h._cut_k
	check("The Last Harvest: 25% more below a third", near(await cut(row[0], 0, 0.30), k * 1.25) and near(await cut(row[0], 0, 0.5), k))

	hold("khan_gurz", "dhal", ["khan_gurz"])
	var b: Foe3D = lv.boss
	b.global_position.x = h.global_position.x + 1.5
	b.state = Foe3D.S.GUARD
	b.hold_off = 5.0
	b.posture = 0.0
	h._cut = row[2]
	h._combo = 2
	h._land(b, b.global_position + Vector3.UP, 10.0, true, Vector3.RIGHT)
	Engine.time_scale = 1.0
	check("Thunder on the Shield: caught, it still wears his guard down", b.posture > 0.0, "%.1f" % b.posture)
	b._seen = 2
	b.posture = 0.0
	b.hold_off = 5.0
	h._land(b, b.global_position + Vector3.UP, 10.0, true, Vector3.RIGHT)
	Engine.time_scale = 1.0
	check("but not for the same great blow over and over", b.posture == 0.0)
	b.global_position.x += 30.0

	hold("talwar", "dhal", ["dhal"])
	h.stamina = 40.0
	blow(true)
	check("Sentinel's Breath: 25 stamina for a blow turned", near(h.stamina, 65.0), "%.1f" % h.stamina)

	hold("talwar", "kiladar_dhal", ["kiladar_dhal"])
	var f := lv.foe("soldier", h.global_position.x + 2.0 * h.forward().x, h.global_position.y)
	var back := lv.foe("soldier", h.global_position.x - 2.0 * h.forward().x, h.global_position.y)
	blow(true)
	check("Sun in Their Eyes: the man before him reels, the one behind does not", f.state == Foe3D.S.STAGGER and back.state != Foe3D.S.STAGGER)
	f.queue_free()
	back.queue_free()

	hold("talwar", "faujdar_dhal", ["faujdar_dhal"])
	h.stamina = 100.0
	blow(false)
	var one := h.stamina
	blow(false)
	check("Unbroken Wall: one caught blow is free, the next is not", near(one, 100.0) and h.stamina < 95.0, "%.1f %.1f" % [one, h.stamina])
	h._iframes = 0.0
	h.state = Hero3D.S.BLOCK
	h._wall = 0.0
	check("a blow that shines red still goes through", h.take_hit({"damage": 5.0, "dir": -h.forward(), "unblockable": true}) == "hit")
	lv.queue_free()
	await frames(3)

	# the page
	Game.progress.skills = []
	Game.progress.sword = "khan_tegha"
	Game.progress.gold = 400
	Game.save_game()
	var page := ArmsPage.new()
	add_child(page)
	await frames(4)
	var b1: Button = page.find_child("Learn", true, false)
	check("the page of his arms offers the skill and its price", b1 != null and b1.text == "Learn: 250 gold" and not b1.disabled)
	b1.pressed.emit()
	await frames(2)
	check("one tap only asks", not ArmSkills.learnt("khan_tegha") and Gear.gold() == 400)
	if OS.has_environment("SHOTS"):
		await frames(20)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/arms.png")
	(page.find_child("Learn", true, false) as Button).pressed.emit()
	await frames(2)
	check("the second teaches him", ArmSkills.learnt("khan_tegha") and Gear.gold() == 150 and page.find_child("Learnt", true, false) != null and page._gold._n.text == "150")
	(page.find_child("Arm_sardar_tabar", true, false) as Button).pressed.emit()
	await frames(2)
	check("what he cannot pay cannot be pressed", (page.find_child("Learn", true, false) as Button).disabled)
	print("RESULT %d passed, %d failed" % [_ok, _bad])
	get_tree().quit()
