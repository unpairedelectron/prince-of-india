extends Node
## The first title of every chapter can be read: whole on the screen, and at the foot
## of the picture, not over the men. (It once stood 5,000 points above the screen.)

const ALL := ["haldighati", "hills", "dewair", "kumbhalgarh", "udaipur", "chavand", "heir"]
var _ok := 0
var _bad := 0


func check(what: String, ok: bool, more := "") -> void:
	_ok += int(ok)
	_bad += int(not ok)
	print(("ok    " if ok else "FAIL  ") + what + ("" if ok or more == "" else "   " + more))


func _ready() -> void:
	Game.progress = Game.FRESH.duplicate(true)
	for id in ALL:
		var lv: SideLevel = load("res://scenes/side/%s.tscn" % id).instantiate()
		add_child(lv)
		for i in 75:
			await get_tree().physics_frame
		var c := lv.hud._caption
		var r := c.get_global_rect()
		var all := lv.hud._root.get_global_rect()
		check("%s: %s stands on the screen" % [id, lv.hud._cap_title.text], c.modulate.a > 0.9 and all.grow(1.0).encloses(r) and r.size.y < all.size.y * 0.5, "%s in %s, a %.2f" % [r, all, c.modulate.a])
		check("%s: at the foot, below his face" % id, r.position.y > all.size.y * 0.55, str(r))
		check("%s: it opens on him" % id, lv.cam._first != null or lv.cam._first_t > 0.0)
		for i in 330:
			await get_tree().physics_frame
		check("%s: and then the picture is the ordinary one" % id, lv.cam._first == null and lv.hero.input_enabled)
		lv.queue_free()
		await get_tree().process_frame
	print("%s titles: %d of %d" % ["PASS" if _bad == 0 else "FAIL", _ok, _ok + _bad])
	get_tree().quit(1 if _bad else 0)
