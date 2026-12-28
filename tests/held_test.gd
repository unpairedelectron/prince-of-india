extends Node
## Places where a chapter once stood still for good (found by the newcomer bot, 1.2.0):
## the yard of Kumbhalgarh counted a man behind its wall, and the Kiladar of Dewair
## came out to fight before his duel was called.

var _ok := 0
var _bad := 0
var lv


func check(what: String, yes: bool, note := "") -> void:
	if yes: _ok += 1
	else: _bad += 1
	print("%s %s  %s" % ["PASS" if yes else "FAIL", what, note])


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func open(level: String, at: String) -> void:
	load("res://scripts/side/%s.gd" % level).start_at = at
	lv = load("res://scenes/side/%s.tscn" % level).instantiate()
	add_child(lv)
	for i in 1200:
		await get_tree().physics_frame
		if lv.hero and lv.hero.input_enabled:
			break


func _ready() -> void:
	Game.settings["difficulty"] = "easy"
	await open("kumbhalgarh", "gate")
	var wall: float = lv.YARD.y - 6.0
	lv._pending.clear()
	for f in get_tree().get_nodes_in_group("foe3d"):
		f.queue_free()
	lv.band.may_help = false
	var late: Foe3D = lv.foe("minion", wall + 0.6, 24.0, -1.0)
	late.state = Foe3D.S.CHASE
	lv.hero.global_position.x = lv.GATE_X
	for i in 600:
		lv.hero.hp = 100.0
		await get_tree().physics_frame
		if lv._phase != "yard":
			break
	check("a man behind the wall does not keep the gate shut", lv._phase != "yard", "%s, he stands at %.1f" % [lv._phase, late.global_position.x if is_instance_valid(late) else 0.0])
	lv.queue_free()
	await frames(5)

	for c in [["dewair", "yard", 5.0], ["kumbhalgarh", "guns", 6.0], ["udaipur", "court", 4.0], ["hills", "", 3.0], ["haldighati", "", 6.0]]:
		await open(c[0], c[1])
		lv._pending.clear()
		for f in get_tree().get_nodes_in_group("foe3d"):
			if f != lv.boss:
				f.queue_free()
		if lv.boss == null:
			lv.call({"dewair": "_meet_garrison", "kumbhalgarh": "_enter_terrace", "udaipur": "_enter_terrace", "hills": "_meet_salar"}[c[0]])
		var b: Foe3D = lv.boss
		check("%s: he waits behind the line" % c[0], b.ground.x > lv.ARENA.x + c[2], "%.1f" % (b.ground.x - lv.ARENA.x))
		if c[0] == "dewair":
			Champion.dismiss(lv)
			for t in lv._triggers:
				if t[0] < lv.ARENA.x: t[2] = true
			lv.hero.global_position = Vector3(lv.ARENA.x + 2.0, 0.2, 0)
			b.state = Foe3D.S.CHASE              # something has woken him
			var least := INF
			for i in 900:
				lv.hero.hp = 100.0
				await get_tree().physics_frame
				least = minf(least, b.global_position.x)
			check("woken early, he does not come out", least > lv.ARENA.x + c[2] and lv._phase != "boss", "%.1f" % (least - lv.ARENA.x))
			lv.hero.global_position.x = lv.ARENA.x + c[2] + 0.3
			await frames(4)
			check("the duel begins, and he is free to move", lv._phase == "boss" and is_inf(b.ground.x))
		lv.queue_free()
		await frames(5)
	print("RESULT %d passed, %d failed" % [_ok, _bad])
	get_tree().quit(0 if _bad == 0 else 1)
