extends Node
## A commander's entrance: the picture goes to his face, nobody can strike or be
## struck meanwhile, his name stands clear of him, and the fight then begins. Once.

const ALL := {"haldighati": "_boss_start", "hills": "_boss_start", "dewair": "_boss_start", "kumbhalgarh": "_boss_start", "udaipur": "_boss_start"}
var _ok := 0
var _bad := 0


func check(what: String, ok: bool, more := "") -> void:
	_ok += int(ok)
	_bad += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what + ("" if ok or more == "" else "   " + more))


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	Game.progress = Game.FRESH.duplicate(true)
	for id: String in ALL:
		for c in [Haldighati, Hills, Dewair, Kumbhalgarh, Udaipur]:
			c.start_at = "duel"
		var lv: SideLevel = load("res://scenes/side/%s.tscn" % id).instantiate()
		add_child(lv)
		await ticks(150)
		for c in get_tree().get_nodes_in_group("champion"):       # his guard is beaten
			c.done = true
		var met := [null]
		lv.hud.boss_shown.connect(func(f): met[0] = f)
		if lv.get("_phase") != "boss":
			lv.call(ALL[id])
		await ticks(30)
		var b: Foe3D = met[0] if met[0] else lv.get("boss")
		check("%s: the picture is with %s" % [id, b.display_name], lv.cam._first == b and lv.cam.global_position.distance_to(b.global_position) < 4.0, str(lv.cam.global_position.distance_to(b.global_position)))
		var hp := lv.hero.hp
		check("%s: neither of them can strike" % id, not lv.hero.input_enabled and not b.is_physics_processing() and lv.hero._iframes > 1.0)
		await ticks(50)
		check("%s: his name is at the foot of the picture" % id, lv.hud._caption.global_position.y > lv.hud._root.size.y * 0.55 or lv.hud._caption.modulate.a < 0.05)
		check("%s: only one line at a time" % id, lv.hud._toast.modulate.a < 0.05, lv.hud._toast.text)
		await ticks(120)
		check("%s: then they fight" % id, lv.hero.input_enabled and b.is_physics_processing() and lv.cam._first == null and lv.hero.hp == hp and not lv._entering)
		# another life: he has seen him
		lv.lives = 2
		lv._entrance(b)
		await ticks(3)
		check("%s: not a second time" % id, lv.cam._first == null and lv.hero.input_enabled)
		lv.queue_free()
		await ticks(2)
	for c in [Haldighati, Hills, Dewair, Kumbhalgarh, Udaipur]:
		c.start_at = ""
	print("%s entrance: %d of %d" % ["PASS" if _bad == 0 else "FAIL", _ok, _ok + _bad])
	get_tree().quit(1 if _bad else 0)
