extends Node
## The men who march with Pratap: that every blow in their fights meets the
## other man, that they never get in the way of the hero's own fight, and that
## Bahlol's men are spared when they lay down their swords.
## Run: godot --headless --path . --fixed-fps 60 res://tests/allies_test.tscn

var _ok := 0
var _bad := 0


func check(what: String, good: bool, note := "") -> void:
	if good:
		_ok += 1
	else:
		_bad += 1
	print(("PASS " if good else "FAIL ") + what + ("" if note == "" else "  (" + note + ")"))


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	Haldighati.start_at = "duel"
	var lv: Haldighati = load("res://scenes/side/haldighati.tscn").instantiate()
	add_child(lv)
	await frames(90)
	var hero := lv.hero
	var band := lv.band

	# --- a fight between two men
	var a := Warrior.enlist(lv, "mewar", Vector2(410, -4))
	var b := Warrior.enlist(lv, "sipahi", Vector2(416, -4), -1.0)
	var c := Clash.between(a, b, Vector2(413, -4), 5)
	var seen := {"blows": 0, "met": 0, "winner": null, "closest": 99.0, "still": 0, "longest_still": 0}
	c.over.connect(func(w): seen.winner = w)
	for i in 1200:
		await get_tree().physics_frame
		if not is_instance_valid(c):
			break
		seen.blows = c.blows
		seen.met = c.met
		if c._phase != Clash.B.MEET:
			seen.closest = minf(seen.closest, absf(a.foot.x - b.foot.x))
			var both_rest: bool = c._phase == Clash.B.REST
			seen.still = seen.still + 1 if both_rest else 0
			seen.longest_still = maxi(seen.longest_still, seen.still)
	check("the fight ends", seen.winner != null)
	check("Mewar's man wins it", seen.winner == a and is_instance_valid(b) and b.fallen)
	check("every blow meets the other man", seen.blows >= 5 and seen.met == seen.blows, "%d of %d" % [seen.met, seen.blows])
	check("a blade's length is kept between them", seen.closest > 1.1, "%.2f m" % seen.closest)
	check("they do not stand about", seen.longest_still < 60, "%.1f s" % (seen.longest_still / 60.0))

	# --- beside the hero
	check("five men climb with him", band.men.size() == 5, str(band.men.size()))
	check("none of them is a target", band.men.all(func(w): return not w.is_in_group("foe3d")))
	check("none of them has a body to block the lane", band.men.all(func(w): return w.find_children("*", "CollisionShape3D", true, false).is_empty()))
	hero.global_position = Vector3(416, 0.1, 0)
	await frames(240)
	var near := band.men.all(func(w): return absf(w.foot.x - 416.0) < 9.0 and w.foot.y < -1.0)
	check("they keep up, behind the lane", near)

	# --- the duel is left to the two of them
	await frames(60)
	check("the duel begins", lv._phase == "boss", lv._phase)
	var helped := band.helped
	var bh := lv.boss.hp
	hero.input_enabled = false
	lv.boss.set_physics_process(false)
	await frames(400)
	check("nobody touches Bahlol Khan but Pratap", lv.boss.hp == bh and band.helped == helped)
	check("his men stand behind him", lv.khan_men.size() == 4 and lv.khan_men.all(func(w): return w.foot.x > 438.0))
	lv.boss.set_physics_process(true)

	# --- several on the hero at once: one is drawn off, never the nearest
	band.may_help = true
	band._help_t = 0.0
	var crowd: Array = []
	for x in [413.6, 419.5, 421.0]:
		crowd.append(lv.foe("minion", x, 0.0))
	await frames(8)
	var left := crowd.filter(func(f): return is_instance_valid(f) and not f.is_queued_for_deletion())
	check("a comrade takes one of three", band.helped == helped + 1 and left.size() == 2, "left %d" % left.size())
	check("the nearest man is still Pratap's", left.any(func(f): return absf(f.global_position.x - hero.global_position.x) < 3.2))
	band.may_help = false
	for f in left:
		f.queue_free()

	# --- arrows of his own side pass him by
	var hp := hero.hp
	var p := Projectile3D.fire(lv, "arrow", hero.global_position + Vector3(-4, 1.2, 0), Vector3(24, 0, 0), 9.0, band.men[4])
	p.friendly = true
	await frames(30)
	check("a friendly arrow does not hurt him", hero.hp == hp)

	# --- a fall and a return
	band.regroup(404.0)
	await frames(5)
	check("after a fall his men are with him", band.men.size() == 5)

	# --- Bahlol falls
	hero.input_enabled = true
	lv.boss.take_hit({"damage": 9999.0, "dir": Vector3(1, 0, 0)})
	var laid := 0
	for i in 900:
		await get_tree().physics_frame
		laid = maxi(laid, lv.khan_men.filter(func(w): return is_instance_valid(w) and w._laid != null).size())
		if lv._phase == "escape":
			break
	check("his four men lay down their swords", laid == 4, str(laid))
	check("none of them is harmed", lv.khan_men.all(func(w): return is_instance_valid(w) and not w.fallen))
	check("they take Mewar's side", lv.khan_men.all(func(w): return w.side == "mewar" and w._laid == null))
	for i in 600:
		await get_tree().physics_frame
		if hero.mount:
			break
	check("Pratap still rides out", hero.mount != null)
	print("RESULT %d passed, %d failed" % [_ok, _bad])
	get_tree().quit(1 if _bad else 0)
