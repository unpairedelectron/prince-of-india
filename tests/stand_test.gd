extends Node
## The ring from the map: endless, harder each round, and the longest stand is kept.
## Run: godot --headless --fixed-fps 60 res://tests/stand_test.tscn

var passed := 0
var total := 0
var lv: Haldighati


func check(what: String, ok: bool) -> void:
	total += 1
	passed += int(ok)
	print(("PASS " if ok else "FAIL ") + what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func open() -> LongStand:
	if lv:
		lv.queue_free()
		await frames(3)
	Haldighati.start_at = "stand"
	lv = load("res://scenes/side/haldighati.tscn").instantiate()
	add_child(lv)
	await frames(20)
	return lv.ring as LongStand


func alive() -> Array:
	return get_tree().get_nodes_in_group("foe3d").filter(func(f): return f.alive())


func _ready() -> void:
	get_window().size = Vector2i(1280, 592)
	Game.progress.erase("stand")
	Game.progress["side_done"] = {}
	Game.progress["suns"] = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var sizes := []
	for k in 12:
		sizes.append(LongStand.men_for(k, rng).size())
	check("every round brings more: %s" % str(sizes), range(1, 12).all(func(k): return sizes[k] >= sizes[k - 1] - 1) and sizes[11] > sizes[0] * 3)
	check("an officer in the fifth and the tenth, not before", LongStand.men_for(4, rng).any(func(m): return m[1] == "captain") and LongStand.men_for(9, rng).any(func(m): return m[1] == "captain") and not LongStand.men_for(3, rng).any(func(m): return m[1] == "captain"))
	check("both sides are used", [1, -1].all(func(s): return LongStand.men_for(6, rng).any(func(m): return m[2] == s)))

	var st := await open()
	check("it opens in the ring, on foot, with nobody from the story about", st != null and lv.hero.mount == null and lv._phase == "ring" and alive().is_empty())
	check("the umbrella is over him", st.bearer != null and st.bearer.find_children("Chhatra", "", true, false).size() == 1 or st.bearer._model.find_children("Chhatra", "", true, false).size() == 1)
	for i in 600:
		await get_tree().physics_frame
		lv.hero.hp = 100.0
		if alive().size() >= 3:
			break
	check("they come (%d)" % alive().size(), alive().size() >= 3 and st.fighting)
	var before := st.men_down
	for f in alive():
		f.take_hit({"damage": 999.0, "heavy": true, "source": lv.hero, "dir": Vector3.RIGHT})
	check("each man down counts (%d)" % st.men_down, st.men_down >= before + 3)
	var seen_two := false
	for i in 3600:
		await get_tree().physics_frame
		lv.hero.hp = 100.0
		for f in alive():
			if absf(f.global_position.x - lv.hero.global_position.x) < 9.0:
				f.take_hit({"damage": 999.0, "source": lv.hero, "dir": Vector3.RIGHT})
		if st.n >= 4 and alive().any(func(f): return f.archetype == "captain"):
			seen_two = true
			break
	check("round follows round, up to the officer (round %d, %d down)" % [st.n + 1, st.men_down], seen_two)
	check("his bar is shown", lv.hud._boss_box.visible)
	lv.hero.global_position.x = LongStand.X + 30.0
	await frames(3)
	check("he cannot leave the ring", lv.hero.global_position.x <= LongStand.X + LastStand.HALF + 0.1)
	for i in 200:
		await get_tree().process_frame
	var cam_x := lv.cam.global_position.x
	check("and at its end he is not under the buttons (%.1f m off the middle)" % absf(lv.hero.global_position.x - cam_x), absf(lv.hero.global_position.x - cam_x) < 3.6)

	var men := st.men_down
	lv.hero._iframes = 0.0
	lv.hero.state = Hero3D.S.MOVE
	lv.hero.take_hit({"damage": 9999.0, "dir": Vector3.LEFT})
	await frames(330)
	var words: Array = lv.hud._root.find_children("*", "Button", true, false).map(func(b): return b.text)
	check("one fall ends it: %s" % str(words), "To the map" in words and "Stand again" in words and lv.hero.state == Hero3D.S.DEAD)
	check("the record is kept", int(LongStand.best().get("men", 0)) == men)
	check("and no chapter is won by it, no sun lit", not MewarCampaign.won("haldighati") and MewarCampaign.suns_in_all() == 0)

	st = await open()
	st.men_down = 2
	await st.ended()
	check("a shorter stand does not replace a longer one", int(LongStand.best().get("men", 0)) == men)
	lv.queue_free()
	await frames(3)

	var m: Control = load(Game.SCENE_MAP).instantiate()
	add_child(m)
	await frames(5)
	m.choose(0)
	await frames(2)
	check("the map does not offer it before Haldighati is won", m.find_child("Stand", true, false) == null)
	Game.progress["side_done"] = {"haldighati": true}
	m.choose(0)
	await frames(3)
	var b: Button = m.find_child("Stand", true, false)
	check("and does afterwards, with the best (%s)" % (b.text if b else ""), b != null and b.text.contains(str(men)))
	check("three buttons make the card no wider (%.0f)" % m._panel.size.x, m._panel.size.x <= CampaignMap.PANEL_W + 1.0)
	check("the card still fits (%.0f of %.0f)" % [m._panel.size.y, m.size.y], m._panel.size.y < m.size.y - 8.0)
	print("RESULT %d/%d passed" % [passed, total])
	get_tree().quit()
