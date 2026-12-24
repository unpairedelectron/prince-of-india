extends Node
## Haldighati, the last stand: the royal umbrella, three rounds from both sides,
## and Jhala Man.
## Run: godot --headless --path . --fixed-fps 60 res://tests/ring_test.tscn
## (PART=open|rounds|fall|jhala runs one part.)

var _ok := 0
var _bad := 0
var lv: Haldighati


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


func foes() -> Array:
	return get_tree().get_nodes_in_group("foe3d").filter(func(f): return f.alive())


func umbrella(w: Warrior) -> Chhatra:
	var found := w._model.find_children("Chhatra", "", true, false)
	return found[0] if not found.is_empty() and not found[0].is_queued_for_deletion() else null


func open(fighting := true) -> void:
	for a in ["attack", "jump", "move_right", "move_left", "block", "dodge", "interact"]:
		Input.action_release(a)
	if lv:
		lv.queue_free()
		await frames(3)
	Haldighati.start_at = "ring"
	WarPrizes.win("khan_tegha")
	lv = load("res://scenes/side/haldighati.tscn").instantiate()
	add_child(lv)
	await until(func(): return lv.ring != null, 2000)
	if fighting:
		await until(func(): return lv.ring.fighting, 1500)


func _open() -> void:
	await open(false)
	var r := lv.ring
	check("the player looks on while they gather", not lv.hero.input_enabled)
	await until(func(): return r.fighting, 1500)
	await frames(30)
	check("he is on foot, and the fight is his", lv.hero.mount == null and lv.hero.input_enabled)
	check("Chetak is out of the press", lv.chetak.global_position.x < r.mid - 7.0, "%.1f m back" % (r.mid - lv.chetak.global_position.x))
	check("the Khan's men guard the road behind", lv.khan_men.all(func(w): return not (w in lv.band.men)))
	check("few stand with him", lv.band.men.size() == 4 and lv.band.leader in lv.band.men, "%d men" % lv.band.men.size())
	var u := umbrella(r.bearer)
	check("the umbrella is over him", u != null and absf(u.crown().x - lv.hero.global_position.x) < 1.1 and u.crown().y - lv.hero.global_position.y > 1.9,
		"" if u == null else "%.2f m beside, %.2f m up" % [u.crown().x - lv.hero.global_position.x, u.crown().y - lv.hero.global_position.y])
	check("his hand is on the pole", u.gap < 0.06, "%.2f m" % u.gap)


func _rounds() -> void:
	await open()
	var r := lv.ring
	var most := 0
	var from_left := false
	var from_right := false
	var in_sight := 0
	var seen := {}
	for round_no in 3:
		check("round %d" % (round_no + 1), await until(func(): return r.n == round_no, 1200))
		for i in 4000:
			lv.hero.hp = 100.0
			for f in foes():
				if not seen.has(f):
					seen[f] = true
					var d: float = f.global_position.x - lv.cam.global_position.x
					from_left = from_left or d < 0.0
					from_right = from_right or d > 0.0
					if absf(d) < 7.5:
						in_sight += 1
				elif f.get_meta("age", 0) > 150 and f.is_physics_processing():
					f.take_hit({"damage": 200.0, "dir": Vector3(1, 0, 0)})
				f.set_meta("age", f.get_meta("age", 0) + 1)
			most = maxi(most, foes().size())
			await get_tree().physics_frame
			if r.n > round_no or not r.fighting:
				break
	check("they come from both sides", from_left and from_right)
	check("never out of thin air", in_sight == 0, "%d of %d made in the picture" % [in_sight, seen.size()])
	check("many, but not all at once", r.sent == 30 and most <= LastStand.MOST, "%d came, %d at most" % [r.sent, most])
	check("arrows come twice", r.volleys == 2)
	check("then the player looks on again", await until(func(): return not lv.hero.input_enabled, 600))


func _edge() -> void:
	var r := lv.ring
	Input.action_press("move_left")
	var far := 0.0
	for i in 200:
		lv.hero.hp = 100.0
		for f in foes():
			if absf(f.global_position.x - lv.hero.global_position.x) < 3.0:
				f.queue_free()
		await get_tree().physics_frame
		if r.fighting:
			far = maxf(far, r.mid - lv.hero.global_position.x)
	Input.action_release("move_left")
	check("he does not leave the ring", far > 5.0 and far < LastStand.HALF + 0.2, "%.1f m from the middle at most" % far)


func _fall() -> void:
	await open()
	var r := lv.ring
	r._round(1)
	await until(func(): return foes().size() >= 3, 900)
	var before := r.sent
	lv.hero.take_hit({"damage": 999.0, "dir": Vector3(1, 0, 0)})
	check("he falls", lv.hero.state == Hero3D.S.DEAD)
	await until(func(): return lv.hero.state != Hero3D.S.DEAD, 900)
	await frames(10)
	check("he stands in the ring again", absf(lv.hero.global_position.x - r.mid) < 1.0 and lv.hero.mount == null)
	check("the round begins afresh", r.n == 1 and foes().size() <= 1, "%d there" % foes().size())
	check("the umbrella is back over him", absf(r.bearer.foot.x - lv.hero.global_position.x) < 2.0)
	before = r.sent
	for i in 3000:
		lv.hero.hp = 100.0
		for f in foes():
			if f.get_meta("age", 0) > 60:
				f.take_hit({"damage": 200.0, "dir": Vector3(1, 0, 0)})
			f.set_meta("age", f.get_meta("age", 0) + 1)
		await get_tree().physics_frame
		if r.n > 1:
			break
	check("fewer of them this time", r.n == 2 and r.sent - before == 9, "%d came" % (r.sent - before))
	await _edge()


func _jhala() -> void:
	await open()
	var r := lv.ring
	r._umbrella()
	check("Jhala Man comes", await until(func(): return r.jhala != null, 200) and r.jhala.who == "jhala" and r.jhala.foot.x < lv.hero.global_position.x - 8.0)
	check("he takes the umbrella", await until(func(): return umbrella(r.jhala) != null, 900))
	await frames(5)
	check("it is not in two hands", umbrella(r.bearer) == null)
	check("they go for him, not for Pratap", await until(func(): return r.jhala.clash != null, 900) and r.jhala.foot.x > lv.hero.global_position.x)
	check("the camera follows him, then comes back", await until(func(): return lv._shown == r.jhala, 60) and await until(func(): return lv._shown == null, 900))
	check("Chetak comes for his master", await until(func(): return lv._phase == "escape" and lv.hero.mount == lv.chetak, 1500))
	check("and he can ride", await until(func(): return lv.hero.input_enabled and lv.chetak.speed > 6.0, 900))
	check("Jhala Man fights on under the umbrella", is_instance_valid(r.jhala) and r.jhala.clash != null and umbrella(r.jhala) != null)
	var x0 := lv.chetak.global_position.x
	var hold := lv.cam.bounds
	check("nothing holds him back", await until(func(): return lv.chetak.global_position.x > x0 + 40.0, 900) and hold.x == -INF)


func _ready() -> void:
	seed(5)
	var keep: Dictionary = Game.progress.duplicate(true)
	for p in [["open", _open], ["rounds", _rounds], ["fall", _fall], ["jhala", _jhala]]:
		if OS.get_environment("PART") in ["", p[0]]:
			await p[1].call()
	Game.progress = keep
	print("RESULT %d passed, %d failed" % [_ok, _bad])
	get_tree().quit(1 if _bad else 0)
