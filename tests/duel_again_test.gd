extends Node
## The duel of every chapter, fought again from the map: it opens at the duel,
## the clock runs, winning and falling both end it, and nothing else counts.
## Run: godot --headless --fixed-fps 60 res://tests/duel_again_test.tscn

var passed := 0
var total := 0
var lv: SideLevel


func check(what: String, ok: bool) -> void:
	total += 1
	passed += int(ok)
	print(("PASS " if ok else "FAIL ") + what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func open(s: Dictionary) -> bool:
	if lv:
		lv.queue_free()
		await frames(4)
	DuelAgain.next = s.id
	lv = load(s.scene).instantiate()
	add_child(lv)
	for i in 2400:
		await get_tree().physics_frame
		lv.hero.hp = 100.0
		if i % 40 < 20:
			Input.action_press("move_right")
		else:
			Input.action_release("move_right")
		if lv.duel and lv.duel._on and lv.hero.input_enabled:
			break
	Input.action_release("move_right")
	return lv.duel != null and lv.duel._on


func buttons() -> Array:
	return lv.hud.find_children("*", "Button", true, false).map(func(b): return b.text)


func _ready() -> void:
	get_window().size = Vector2i(320, 180)
	Game.progress["duels"] = {}
	Game.progress["arms_won"] = []
	Game.progress["side_done"] = {}
	Game.progress["suns"] = {}
	for s in MewarCampaign.STOPS:
		var ok := await open(s)
		check("%s: it opens at the duel" % s.id, ok and not lv.whole)
		if not ok:
			continue
		var boss: Foe3D = lv.duel._foe
		await frames(60)
		check("%s: the clock runs (%.1f)" % [s.id, lv.duel.t], lv.duel.t > 0.4)
		for i in 3000:                        # beaten, whatever turns he has
			await get_tree().physics_frame
			lv.hero.hp = 100.0
			if not is_instance_valid(boss) or not boss.alive():
				break
			if i % 30 == 0:
				boss.hold_off = 0.0
				boss.take_hit({"damage": 9999.0, "heavy": true, "source": lv.hero, "projectile": true, "dir": Vector3.RIGHT})
		for i in 1200:
			await get_tree().physics_frame
			if lv.duel.done and "Fight again" in buttons():
				break
		check("%s: winning ends it with a time (%s)" % [s.id, DuelAgain.words(DuelAgain.best(s.id))], lv.duel.done and DuelAgain.best(s.id) > 0.0 and "Fight again" in buttons() and "To the map" in buttons())
		await frames(400)
		check("%s: and the story does not go on behind the page" % s.id, buttons().count("Fight again") == 1 and not "March on" in buttons() and not "The last page" in buttons())
	check("no prize, no suns, no chapter won by it", Game.progress["arms_won"].is_empty() and Game.progress["side_done"].is_empty() and MewarCampaign.suns_in_all() == 0)

	var d: Dictionary = MewarCampaign.STOPS[2]
	Game.progress["duels"][d.id] = 0.5
	await open(d)
	await frames(30)
	lv.hero._iframes = 0.0
	lv.hero.state = Hero3D.S.MOVE
	lv.hero.take_hit({"damage": 9999.0, "dir": Vector3.LEFT})
	await frames(300)
	check("one fall ends it too, and keeps the record", "Fight again" in buttons() and lv.hero.state == Hero3D.S.DEAD and DuelAgain.best(d.id) == 0.5)
	lv.queue_free()
	await frames(4)
	lv = load(d.scene).instantiate()
	add_child(lv)
	await frames(20)
	check("the next time the chapter opens at its beginning", lv.duel == null and lv.whole)
	print("RESULT %d/%d passed" % [passed, total])
	get_tree().quit()
