class_name Pursuit
extends Node3D
## GAMEPLAY - FICTIONAL. Dewair has fallen, and three riders are out by the back
## gate with a call for help. Pratap and Amar Singh ride them down on the open
## road before the next post hears of it. JUMP what lies across the road, come
## up beside a man, ATTACK. Each rides better than the last. They are thrown
## out of the saddle, not killed: the letter is what matters.
##
## Nobody can lose the trail. A rider who gets far ahead lets his horse breathe,
## and whoever comes to the end of the road without him starts that ride again.

signal over

const ROAD := Vector2(470.0, 1010.0)
const START := 488.0
const HURDLES := [530.0, 574.0, 624.0, 670.0, 716.0, 764.0, 810.0, 858.0, 906.0]
const VILLAGE := 742.0
const PACE := 10.4                ## his horse, m/s
const NEAR := 2.2                 ## so close, a cut reaches the man in front
## model, coat, metres a second slower than we are, cuts he turns aside, what he does about us
const RIDERS := [["paidal", "brown", 1.7, 0, false], ["sipahi", "black", 1.6, 1, true], ["harawal", "brown", 1.4, 1, true]]

var lv: SideLevel
var horse: Chetak
var amar: Rider
var quarry: Rider
var n := 0                       ## which of the three
var losses := 0                  ## how often this one got away, or threw us back
var down := 0                    ## how many are out of the saddle
var going := false
var _from := START               ## where this ride began
var _guard := 0                  ## cuts he will still turn aside
var _sting := 0.0                ## until he strikes at us
var _stung := false
var _met := 0.0                  ## one cut counts once
var _balks := 0
var _told := {}
var _folk: Array[Warrior] = []


static func begin(level: SideLevel) -> Pursuit:
	var p := Pursuit.new()
	p.lv = level
	level.add_child(p)
	p._set_out()
	return p


func _set_out() -> void:
	horse = Chetak.new()
	horse.coat = "bay"
	lv.add_child(horse)
	horse.global_position = Vector3(START, _y(START) + 0.3, 0)
	horse.set_dir(1.0)
	horse.trample = false
	horse.obstacles.assign(HURDLES)
	horse.refused.connect(_on_refused)
	horse.mount(lv.hero)
	lv.hud.set_riding(true)
	lv.hero.hp = lv.hero.MAX_HP
	lv.hero.health_changed.emit(lv.hero.hp, lv.hero.MAX_HP)
	lv.cp_pos = horse.global_position
	amar = Rider.saddle(lv, "amar", START - 4.0, 1.0, "dun")
	amar.row = -2.3
	amar.hurdles.assign(HURDLES)
	for p in [["kisan", VILLAGE + 1.0, -5.4], ["stri", VILLAGE + 3.2, -6.0], ["kisan", VILLAGE - 9.0, -6.2]]:
		var w := Warrior.enlist(lv, p[0], Vector2(p[1], p[2]), -1.0)
		_folk.append(w)
	_send(START + 11.5)


func go() -> void:
	going = true
	horse.target_speed = PACE
	horse.can_rein = true
	quarry.charge(1.0, PACE - 1.0)


## The next of the three, already on the road ahead.
func _send(at: float) -> void:
	var r: Array = RIDERS[n]
	quarry = Rider.saddle(lv, r[0], at, 1.0, r[1])
	quarry.row = -0.95
	quarry.hurdles.assign(HURDLES)
	_guard = r[3]
	_sting = 1.5
	if going:
		quarry.charge(1.0, PACE - r[2])
		quarry.speed = PACE - r[2]


func _y(x: float) -> float:
	return lv.ground_at(x, 0.0)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(horse):
		return
	var hx := horse.global_position.x
	for w in _folk:                          # they have heard the horses, and come out to the road
		if is_instance_valid(w) and not w.has_meta("out") and w.foot.x - hx < 26.0:
			w.set_meta("out", true)
			w.go(Vector2(w.foot.x + 0.8, w.foot.y + 3.1), 2.0)
	if is_instance_valid(amar):
		var gap := hx - 4.4 - amar.x
		amar.want = clampf(horse.speed + gap * 1.2, -4.8, 13.0) if amar.has_meta("busy") == false else amar.want
	if not going or not is_instance_valid(quarry) or quarry.empty:
		return
	var hero := lv.hero
	if hero.state == Hero3D.S.DEAD:
		horse.target_speed = 0.0
		return
	_met = maxf(0.0, _met - delta)
	var gap := quarry.x - hx
	quarry.want = _pace_of(gap)
	if not _told.has("jump") and HURDLES[0] - hx < 11.0:
		_told["jump"] = true
		lv.hud.toast("JUMP!", 0.9)
	if hx > ROAD.y - 34.0:                   # the road is at an end, and he is still in the saddle
		_lost()
		return
	if losses >= 2 and gap < 13.0:
		_amars_man()
		return
	var close := gap < NEAR + 0.3 and gap > -1.6
	lv.hud.prompt("ATTACK" if close else "")
	if not close:
		_sting = maxf(_sting, 0.9)
		return
	if gap < NEAR and gap > -1.4 and _met <= 0.0 and hero.state in [Hero3D.S.ATTACK, Hero3D.S.HEAVY] and hero._t > hero._cut.hit - 0.01 and hero._t < hero._cut.hit + 0.24:
		_struck()
		return
	if RIDERS[n][4]:
		_strike_back(delta)


## He keeps ahead only just; far in front he lets the horse breathe, so nobody
## loses sight of him for good.
func _pace_of(gap: float) -> float:
	if gap > 42.0 or (gap > 26.0 and quarry.x > ROAD.y - 60.0):
		return 0.0                       # (far out of the picture)
	if gap > 19.0:
		return 6.5
	if gap < 0.6:
		return horse.speed + 0.8
	if gap < 1.2:
		return horse.speed
	return PACE - float(RIDERS[n][2])


func _strike_back(delta: float) -> void:
	_sting -= delta
	if _sting > 0.0:
		_stung = false
		return
	if not _stung:
		_stung = true
		quarry.cut()
		if not _told.has("sting"):
			_told["sting"] = true
			lv.hud.toast("He strikes back. BLOCK, or be quicker.", 2.2)
	if _sting < -0.26:                       # the blade comes round (RidePose.CUT_KEYS)
		_sting = 2.1
		var hero := lv.hero
		if hero.state in [Hero3D.S.ATTACK, Hero3D.S.HEAVY]:
			Combat3D.sparks(_between(), Vector3(0, 0.6, 0.4), 16, true)
			Audio.sfx("parry", 0.08, -4.0)
			return
		hero.take_hit({"damage": 8.0, "dir": Vector3(-1, 0, 0), "from": quarry})


func _between() -> Vector3:
	return Vector3((quarry.x + lv.hero.global_position.x) * 0.5 + 0.2, _y(quarry.x) + 2.0, -0.3)


func _struck() -> void:
	_met = 0.55
	var at := _between()
	Combat3D.sparks(at, Vector3(0.6, 0.7, 0), 30, true)
	lv.cam.shake(4.0)
	if _guard > 0:                           # steel on steel, and he spurs away
		_guard -= 1
		quarry.cut()
		Combat3D.hitstop(0.07)
		Audio.sfx("parry", 0.05, 0.0)
		quarry.speed = PACE + 4.5
		quarry.x += 0.3
		lv.hud.toast("He turns it aside. After him!", 1.6)
		lv.hud.prompt("")
		return
	Combat3D.impact(at, Vector3(1, 0.2, 0))
	Combat3D.hitstop(0.12)
	Audio.sfx("heavy", 0.05, 0.0)
	_out_of_the_saddle()


func _out_of_the_saddle() -> void:
	down += 1
	losses = 0
	lv.hud.prompt("")
	Audio.sfx("horse_hurt", 0.0, -4.0)
	var at := quarry.throw_off()
	quarry.charge(1.0, 14.0)
	var loose := quarry
	quarry = null
	var man := Warrior.enlist(lv, RIDERS[n][0], Vector2(at.x + 0.4, -1.1), 1.0)
	man.fall(true, 1.0)
	Combat3D.dust(Vector3(at.x + 0.6, _y(at.x) + 0.1, -1.0), 2.0)
	get_tree().create_timer(6.0, false).timeout.connect(_clear.bind([loose, man]))
	n += 1
	if n >= RIDERS.size():
		_last()
		return
	lv.hud.toast(["One down. Two more ahead!", "Two. The last one has the letter."][n - 1], 2.4)
	_from = horse.global_position.x
	lv.cp_pos = Vector3(_from, _y(_from) + 0.3, 0)
	await lv.wait(0.8)
	if quarry == null and is_instance_valid(horse):
		_send(horse.global_position.x + 17.0)
		lv.hud.objective("Ride them down: %d of 3" % (n + 1))


func _clear(gone: Array) -> void:
	for g in gone:
		if is_instance_valid(g):
			g.queue_free()


func _last() -> void:
	going = false
	lv.slowmo(0.3, 0.9)
	horse.can_rein = false
	horse.wise = true
	lv.hud.objective("")
	horse.target_speed = 6.0
	while HURDLES.any(func(h): return absf(h - horse.global_position.x - 1.0) < 6.0):      # not on top of a log
		await get_tree().physics_frame
	horse.target_speed = 0.0
	over.emit()


## He is through to the end of the road: that ride once more.
func _lost() -> void:
	losses += 1
	going = false
	lv.cinematic(true)
	lv.hud.prompt("")
	var tw := create_tween()
	tw.tween_property(lv.hud.fade, "color:a", 1.0, 0.4)
	await tw.finished
	again()
	lv.cinematic(false)
	create_tween().tween_property(lv.hud.fade, "color:a", 0.0, 0.5)
	lv.hud.toast("He got away. Once more: come up beside him, then ATTACK.", 3.0)


## Back to where this ride began (after a fall, or when he got away).
func again() -> void:
	if is_instance_valid(quarry):
		quarry.queue_free()
	quarry = null
	horse.reset()
	horse.global_position = Vector3(_from, _y(_from) + 0.3, 0)
	horse.speed = 0.0
	if lv.hero.mount != horse:
		horse.mount(lv.hero)
	lv.hud.set_riding(true)
	horse.can_rein = true
	horse.target_speed = PACE
	amar.x = _from - 4.0
	amar.speed = 0.0
	lv.cam._x = _from + 4.0
	going = true
	_send(_from + 15.0)


## Nobody has to stop here for good: the third time his son takes the man.
func _amars_man() -> void:
	going = false
	amar.set_meta("busy", true)
	amar.want = 15.0
	lv.hud.toast("Amar Singh gives his horse its head.", 2.4)
	var t := 0.0
	while is_instance_valid(quarry) and amar.x < quarry.x - 1.4 and t < 6.0:
		quarry.want = 7.5
		t += get_physics_process_delta_time()
		await get_tree().physics_frame
	amar.cut()
	await lv.wait(0.24)
	amar.remove_meta("busy")
	if is_instance_valid(quarry):
		Combat3D.sparks(Vector3(quarry.x, _y(quarry.x) + 2.0, -1.2), Vector3(0.6, 0.7, 0), 24, true)
		Audio.sfx("heavy", 0.05, -3.0)
		going = true
		_out_of_the_saddle()


func _on_refused(_times: int) -> void:
	if not going:
		return
	_balks += 1
	if _balks >= 3 and not horse.wise:
		horse.wise = true
		lv.hud.toast("He knows them now. Tap JUMP, or let him take them himself.", 3.0)
	elif not horse.wise:
		lv.hud.toast("Tap JUMP as he comes up to it.", 2.2)


# ------------------------------------------------------------------ the land

## The road east of the fort: open ground, a village, and what the war has left lying across the way.
static func land(d: Dewair) -> void:
	seed(1583)
	d.kit.put("gatehouse", Vector3(458.0, 0.0, -13.0))
	d.kit.put("bastion", Vector3(474.0, 0.0, -12.0))
	var put := func(prop: String, x: float, z: float, s: Vector3, sink: float) -> void:
		d._put(prop, x, z, s, sink)
	for i in 3:
		d._strip(preload("res://assets/env/ghati_a.webp") if i % 2 == 0 else preload("res://assets/env/ghati_b.webp"), 640.0 + i * 190.0, [-3.0, -1.0, -3.5][i], -92.0 - (i % 2) * 6.0, 230, 0.40, 0.55, i == 1, -30, Color("8ba0b5"), Color("d5c3a4"), 0.4)
	var x := ROAD.x
	while x < ROAD.y + 24.0:                 # trees in twos and threes, open between
		var open := absf(x - VILLAGE) < 16.0
		if not open:
			for k in randi_range(1, 2):
				put.call(["dhok0", "dhok1", "dhok2", "dhok3", "teak0", "teak1"].pick_random(), x + randf_range(-3, 3), randf_range(-13, -6.4), Vector3.ONE * randf_range(0.8, 1.15), 0.05)
			if randf() < 0.55:
				put.call(["thor0", "thor1", "thor2", "shrub0", "shrub1"].pick_random(), x + randf_range(4, 9), randf_range(-8, -4.6), Vector3.ONE * randf_range(0.7, 1.05), 0.05)
		for k in randi_range(1, 3):
			put.call(["dhok0", "dhok2", "teak2", "dhok1"].pick_random(), x + randf_range(-7, 7), randf_range(-42, -17), Vector3.ONE * randf_range(0.9, 1.35), 0.05)
		if randf() < 0.5:
			put.call("rock%d" % (randi() % 6), x + randf_range(-4, 4), randf_range(-16, -6), Vector3(1.3, 0.8, 1.0) * randf_range(0.8, 2.4), 0.3)
		x += randf_range(9.0, 17.0)
	for i in 1500:
		var gx := randf_range(ROAD.x, ROAD.y + 20.0)
		var gz := randf_range(-20, 4.6)
		if absf(gz) < 1.7 or d._hills.get_noise_2d(gx * 3.0, gz * 3.0) < -0.22:
			continue
		var s := randf_range(0.6, 1.3) * (0.8 if gz > 0.0 else 1.0)
		put.call("grass%d" % (randi() % 4), gx, gz, Vector3(s, s * randf_range(0.8, 1.3), s), 0.05)
	x = ROAD.x
	while x < ROAD.y:
		put.call("rock%d" % (randi() % 6), x, randf_range(3.0, 4.2), Vector3(randf_range(0.4, 0.8), randf_range(0.2, 0.35), 0.5), 0.1)
		x += randf_range(6.0, 14.0)
	for h in [["hut", -10.0, -11.0, 0.15], ["hut_b", -1.5, -12.5, -0.1], ["hut", 8.5, -11.5, -0.15], ["kothi", -5.6, -8.6, 0.0], ["well", 4.6, -7.4, 0.0], ["cart", 12.0, -6.6, 0.4]]:
		d.kit.put(h[0], Vector3(VILLAGE + h[1], d.ground_y(d.profile, VILLAGE + h[1], h[2]) + 0.05, h[2]), h[3])
	for i in HURDLES.size():
		_hurdle(d, HURDLES[i], i)
	randomize()


## A trunk or a heap of stones across the road.
static func _hurdle(d: Dewair, x: float, i: int) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.6, 0.86, 2.4)
	cs.shape = sh
	cs.position.y = 0.43
	b.add_child(cs)
	for part in Scenery._load("deadwood0"):
		var mi := MeshInstance3D.new()
		mi.mesh = part[0]
		mi.material_override = Scenery.material("mossy", Color(0.90, 0.84, 0.74))
		mi.rotation.y = [0.92, -0.86, 1.02, -0.98, 0.84, -0.92][i % 6]
		mi.scale = Vector3(1.0, 1.25, 1.2)
		mi.position.z = -0.5
		b.add_child(mi)
	b.position = Vector3(x, d.y(x) - 0.03, 0)
	d.add_child(b)
	for k in 3:
		d._put("rock%d" % (randi() % 6), x + [-0.7, 0.8, 0.2][k], [-2.7, -3.3, 2.6][k], Vector3.ONE * randf_range(0.6, 1.0), 0.2)
