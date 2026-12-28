class_name ElephantRoad
extends Node3D
## GAMEPLAY - FICTIONAL. The gate of Kumbhalgarh is open, but the garrison has
## barred the road up the hill. In the stable by the gate stands one of its own
## war elephants, and Pratap takes the driver's place on its neck.
##   carts and mantlets across the road: ATTACK, and the trunk breaks them
##   men who run at its feet: ATTACK, and it sweeps them aside
##   torches held out at it: JUMP makes it trumpet, and they run
##   archers on the ridge and behind the wall send flights of fire arrows:
##   hold BLOCK, and Pratap's dhal covers its brow
## It walks by itself. Every arrow that gets through and every mistake costs it
## strength. When that is gone it goes down on its knees, and the stretch begins
## again with a fresh animal; each time it falls the next flight hurts less, so
## nobody stays on this hill for ever.
## How it fared decides who still waits at the bend below the guns.

signal over

const FROM := 640.0
const TO := 830.0
const START := 654.0
const TOP := 807.0
const HEART := 6                  ## its strength in six parts: what is told of it afterwards
const STRENGTH := 100.0
const ARROW := 4.6                ## what one arrow takes
const COST := {"rush": 13.0, "bar": 10.0, "fire": 9.0}
const EASED := [1.0, 0.8, 0.55, 0.35, 0.2, 0.1]
const PACE := 2.6
const REACH := 5.4                ## from its middle: what the trunk sweeps away
const BRISK := 1.9                ## its movements, faster than in the duel at Haldighati
const PATIENCE := 4.5             ## seconds before a bar until it goes through by itself
## [what, where]
const WAY := [["rush", 668.0], ["bar", 681.0], ["bows", 687.0], ["bar", 703.0], ["fire", 715.0], ["bows", 720.0], ["rush", 738.0], ["bar", 748.0], ["bows", 754.0],
	["fire", 771.0], ["bows", 776.0], ["rush", 790.0], ["bar", 799.0]]
const RAMP := [Vector2(FROM - 10.0, 24.0), Vector2(666.0, 24.0), Vector2(684.0, 25.6), Vector2(696.0, 26.0), Vector2(720.0, 29.0), Vector2(738.0, 29.6),
	Vector2(762.0, 32.6), Vector2(778.0, 33.2), Vector2(796.0, 36.0), Vector2(TO + 10.0, 36.0)]

var lv: Kumbhalgarh
var ele: Elephant
var heart: int:                   ## how it fared, 0..6
	get: return clampi(ceili(ele.hp / ele.max_hp * HEART), 0, HEART) if ele else _left
var _left := HEART
var rain: FireRain
var floored := false              ## it has fallen, and he is on his feet beside it
var going := false
var falls := 0
var hurts := {"rush": 0, "bar": 0, "bows": 0, "fire": 0}
var done := {"rush": 0, "bar": 0, "bows": 0, "fire": 0}
var at := 0                       ## the thing on the way that comes next
var _bars := {}                   ## index -> {"parts": [[node, home]], "blows": n, "men": [Warrior]}
var _men: Array[Warrior] = []     ## of the rush or the fire that is on now
var _lit: Array = []              ## their torches
var _bowmen: Array = []           ## [man, index]
var _ours: Array[Warrior] = []
var _raining := false
var _wait := 0.0
var _clock := 0.0
var _again := 0.0                 ## when it may swing at nothing once more
var _shied := 0
var _asked := ""                  ## what the elephant was told to do
var _reached := 0.0
var _told := {}
var _backing := false
var _rains := 0
var _view: Tween


static func plan(level: Kumbhalgarh) -> ElephantRoad:
	var r := ElephantRoad.new()
	r.name = "ElephantRoad"
	r.lv = level
	level.add_child(r)
	return r


static func line() -> PackedVector2Array:
	return PackedVector2Array(RAMP)


## The hill beside the road.
static func side(level: SideLevel, x: float, z: float) -> float:
	var h := SideLevel.height_at(line(), x)
	var n := SideLevel._hills.get_noise_2d(x * 0.8, z * 1.3)
	return h + smoothstep(-3.2, -8.0, z) * (0.7 + 0.8 * n) + smoothstep(-9.0, -24.0, z) * (3.2 + 2.0 * n) - smoothstep(3.0, 8.0, z) * 0.8


# ------------------------------------------------------------------ the road (built with the level, out of sight)

func _ready() -> void:
	var kit := lv.kit
	for t in [[662.0, -14.5, 1.0, 0.0], [703.0, -16.0, 1.15, PI], [741.0, -14.5, 0.9, 0.0], [786.0, -16.5, 1.1, PI]]:
		kit.put("temple", Vector3(t[0], side(lv, t[0], t[1]) - 0.2, t[1]), t[3], Vector3.ONE * t[2])
	var x := FROM + 2.0
	while x < TO:                                 # the wall runs along above it
		kit.put("great", Vector3(x, side(lv, x, -27.0) - 7.5, -27.0))
		x += 8.0
	for bx in [656.0, 676.0, 700.0, 728.0, 752.0, 777.0, 800.0]:
		lv._fire(Vector3(bx, side(lv, bx, -3.7), -3.7))
	for bx in [668.0, 716.0, 764.0, 810.0]:
		lv._flags.append(lv.banner(Vector3(bx, side(lv, bx, -5.0), -5.0), SideLevel.MUGHAL, 5.6))
	x = FROM
	while x < TO:
		_put("rock%d" % (randi() % 6), x, randf_range(-9.5, -5.2), Vector3(randf_range(0.8, 1.6), randf_range(0.6, 1.2), 1.0) * randf_range(0.7, 1.6), 0.15)
		if randf() < 0.55:
			_put("dhok%d" % (randi() % 3), x + 1.4, randf_range(-12.0, -7.0), Vector3.ONE * randf_range(0.7, 1.05))
		if randf() < 0.7:
			_put("rock%d" % (randi() % 6), x, randf_range(3.8, 4.8), Vector3(randf_range(0.4, 0.8), randf_range(0.2, 0.32), 0.5), 0.1)
		x += randf_range(3.0, 6.0)
	for i in 460:
		var gx := randf_range(FROM, TO)
		var gz := randf_range(-12.0, 5.2)
		if absf(gz) < 2.0:
			continue
		var s := randf_range(0.6, 1.2) * (0.8 if gz > 0.0 else 1.0)
		_put("grass%d" % (randi() % 4), gx, gz, Vector3(s, s * randf_range(0.8, 1.3), s), (0.24 if gz > 1.5 else 0.12) * s)
	for mx in [672.0, 722.0, 770.0]:
		lv._mist(mx, -12.0, side(lv, mx, -12.0) - 0.8, 0.30, Vector2(52, 3.8))
	for i in WAY.size():
		if WAY[i][0] == "bar":
			_bar_across(i)


func _put(prop: String, x: float, z: float, s: Vector3, sink := 0.08) -> void:
	lv.scenery.add(prop, Vector3(x, side(lv, x, z) - sink, z), s, randf() * TAU)


static func _prop(prop: String) -> Node3D:
	var n := Node3D.new()
	for part in Scenery._load(prop):
		var mi := MeshInstance3D.new()
		mi.mesh = part[0]
		mi.transform = part[1]
		mi.material_override = Scenery.material(part[2])
		n.add_child(mi)
	return n


## Mantlets, a broken cart and what else was at hand, across the road.
func _bar_across(i: int) -> void:
	var x: float = WAY[i][1]
	var g := lv.y(x)
	var parts := []
	for p in [["mantlet0", Vector3(-0.3, 0, 1.15), -PI * 0.5 + 0.12], ["mantlet0", Vector3(-0.1, 0, -1.25), -PI * 0.5 - 0.10], ["wreck1", Vector3(1.0, 0.15, -0.2), PI * 0.5 + 0.3],
			["wreck0", Vector3(1.5, 0.15, -1.7), 0.5], ["wreck3", Vector3(0.6, 0.1, 2.0), 1.2]]:
		var n := _prop(p[0])
		n.position = Vector3(x, g, 0) + p[1]
		n.rotation.y = p[2]
		if p[0] == "mantlet0":
			n.scale = Vector3.ONE * 1.25
		add_child(n)
		parts.append([n, n.transform])
	var beam := FortKit.single("beam")
	beam.position = Vector3(x + 0.5, g + 1.05, 0)
	beam.rotation = Vector3(0, PI * 0.5 + 0.08, 0.06)
	add_child(beam)
	parts.append([beam, beam.transform])
	_bars[i] = {"parts": parts, "blows": 0, "need": 3 if i == WAY.size() - 1 else 2, "men": []}


# ------------------------------------------------------------------ the ride

## The screen is black when this is called.
func open() -> void:
	ele = Elephant.bring(lv, START, 1.0, true)
	ele.blow.connect(_blow)
	ele.settled.connect(func(): _asked = "" if _asked != "trumpet" else _asked)
	for i in 4:
		_ours.append(Warrior.enlist(lv, ["mewar", "bhil", "bhil", "mewar"][i], Vector2(START - 4.8 - i * 1.25, [-1.0, 0.7, -0.4, 1.1][i]), 1.0, i < 2, i in [1, 2]))
	_man_the_bar(1)
	_lamp()
	ele.display_name = "The elephant's strength"
	ele.max_hp = STRENGTH
	ele.hp = STRENGTH
	rain = FireRain.over(lv, ele, covered)
	rain.struck.connect(_burnt)
	_mount()
	lv.cam.target = ele
	lv.cam.focus = null
	lv.cam.bounds = Vector2(-INF, INF)
	lv.cam._x = START + 4.0
	_reached = START


## A torch at the front of the howdah: by its light one sees who rides.
func _lamp() -> void:
	var at_: Node3D = ele._howdah
	var stick := FortKit.single("torch") if ResourceLoader.exists("res://assets/env/chavand/torch.glb") else null
	var hold := Node3D.new()
	at_.add_child(hold)
	hold.position = Vector3(-0.55, 0.25, 1.05) if at_.global_basis.z.x > 0.0 else Vector3(0.55, 0.25, -1.05)
	if stick:
		hold.add_child(stick)
		stick.scale = Vector3.ONE * 0.42
	var f := FortKit.flame(0.5)
	hold.add_child(f)
	f.position.y = 0.92
	f.add_child(Kumbhalgarh._glow(3.4, Color(1.0, 0.45, 0.14), 0.34))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.30)
	l.light_energy = 2.2
	l.omni_range = 5.5
	hold.add_child(l)
	l.position = Vector3(0, 0.9, 0.0)
	l.global_position.z += 1.9


func _mount() -> void:
	var hero := lv.hero
	hero.revive(ele.position + Vector3(0, 2.5, 0))
	hero.set_physics_process(true)
	hero.mount_on(ele)
	hero.instead_of_cut = _on_attack
	ele.instead_of_jump = _on_jump
	lv.hud.set_riding(true)
	lv.hud.show_only(["attack", "jump", "block"])
	lv.cp_pos = Vector3(ele.x, lv.y(ele.x) + 0.1, 0)


func go() -> void:
	going = true
	lv.hud.show_boss(ele)
	lv.hud.objective("Hold BLOCK against the fire arrows, or the elephant falls.")


## The dhal is up, and he sits where it helps.
func covered() -> bool:
	return lv.hero.mount == ele and lv.hero.state == Hero3D.S.BLOCK


## Whoever has fallen with it once is hit less hard the next time.
func _eased() -> float:
	return EASED[mini(falls, EASED.size() - 1)] * float({"easy": 0.7, "hard": 1.25}.get(Game.settings.get("difficulty", "normal"), 1.0))


func _pays(k: float) -> void:
	if ele.down:
		return
	ele.hp = maxf(0.0, ele.hp - k * _eased())
	ele.gait.tired = smoothstep(0.45, 0.1, ele.hp / ele.max_hp)
	if ele.hp <= 0.0:
		_goes_down()
	elif ele.hp < ele.max_hp * 0.4 and not _told.has("weak"):
		_told["weak"] = true
		lv.hud.toast("It is weak now. Without the shield over it, it falls.", 2.8)


## An arrow has got through to it.
func _burnt(_at: Vector3) -> void:
	if not going:
		return
	ele.smart(0.55)
	Combat3D.rumble(2.0, 30)
	_pays(ARROW)


## A swing or a cry with nothing near stops it for nothing: now and then only,
## or whoever keeps tapping never gets up the hill.
func _idle_ask() -> bool:
	var near := false
	if at < WAY.size():
		var gap: float = WAY[at][1] - ele.x
		near = _what() == "bar" and gap < 7.0 or (_what() in ["rush", "fire"] and not _men.is_empty() and _men[0].foot.x - ele.x < 13.0)
	if near:
		return false
	if _clock < _again:
		return true
	_again = _clock + 7.0
	return false


func _on_attack() -> void:
	if going and _asked == "" and ele.clip == "" and not _backing and not _idle_ask():
		_asked = "sweep"
		ele.act("sweep", 0.1, BRISK)


func _on_jump() -> void:
	if going and _asked == "" and ele.clip == "" and not _backing and not _idle_ask():
		_trumpet()


func _trumpet() -> void:
	_asked = "trumpet"
	ele.act("trumpet", 0.12, 1.5)
	Combat3D.rumble(3.0, 60)
	await lv.wait(0.45)
	if _what() == "fire" and not _men.is_empty() and _men[0].foot.x - ele.x < 13.0:
		_passes("fire")
		for f in _lit:
			if is_instance_valid(f):
				_drop(f)
		_lit.clear()
		_scatter()
		at += 1
	await lv.wait(0.35)
	if _asked == "trumpet":
		_asked = ""


func _what() -> String:
	return WAY[at][0] if at < WAY.size() else ""


func _passes(what: String) -> void:
	done[what] += 1


func _loses(what: String, say: String) -> void:
	hurts[what] += 1
	if COST.has(what):
		ele.smart(1.0)
		_pays(COST[what])
	if not going:
		return
	lv.cam.shake(4.0)
	if hurts[what] <= 2:
		lv.hud.toast(say, 2.4)


func _physics_process(delta: float) -> void:
	if ele == null or lv.hero == null:
		return
	_clock += delta
	_march()
	if not going:
		return
	var hero := lv.hero
	if hero.state == Hero3D.S.DEAD:
		ele.want = 0.0
		return
	var pace := PACE * (1.0 - 0.22 * ele.gait.tired)
	var say := ""
	if at < WAY.size():
		var gap: float = WAY[at][1] - ele.x
		match WAY[at][0]:
			"rush": say = _rush(gap, delta)
			"fire":
				say = _fire(gap)
				if gap < 9.0:
					pace = 1.5
				if _raining and gap < 6.5:
					pace = 0.0
			"bar":
				say = _bar(gap, delta)
				if gap < 4.3:
					pace = 0.0
			"bows":
				if gap < 13.0:
					_line_up(at)
				if gap < 0.0:
					_volley(at)
					at += 1
	ele.want = 0.0 if _backing else pace
	if not _raining:
		lv.hud.prompt(say)
	if at >= WAY.size() and not _raining and ele.x >= TOP:
		going = false
		ele.want = 0.0
		lv.hud.prompt("")
		over.emit()


func _march() -> void:
	for i in _ours.size():
		var w := _ours[i]
		if is_instance_valid(w):
			var spot := ele.x - 4.8 - i * 1.25
			if spot - w.foot.x > (0.2 if w.moving() else 1.2):
				w.go(Vector2(spot + 0.6, w.foot.y), 3.0)


# ------------------------------------------------------------------ men in the road

func _enter(n: int, far: float) -> void:
	_men.clear()
	for i in n:
		var w := Warrior.enlist(lv, "paidal" if i % 3 else "sipahi", Vector2(far + i * 0.7, [-0.9, 0.1, 1.0, -0.3][i % 4]), -1.0, i < 2)
		_men.append(w)


## They run at its legs with their swords.
func _rush(gap: float, delta: float) -> String:
	if _men.is_empty():
		if gap < 9.0 and not _raining:
			_enter(4, ele.x + 17.0)
			_wait = 0.0
			Audio.sfx("war_cry", 0.08, -8.0)
		return ""
	var front := INF
	for i in _men.size():
		var w := _men[i]
		var stop := ele.x + 3.5 + i * 0.25
		if w.foot.x > stop + 0.1:
			w.go(Vector2(stop, w.foot.y), 4.4)
		front = minf(front, w.foot.x - ele.x)
	if front < 4.4:
		_wait += delta
		ele.want = 0.0
		if _wait > 1.5 and _asked == "":
			for w in _men:
				w.act("slash")
			_wait = -99.0
			_stabbed()
	return "ATTACK!  SWEEP THEM ASIDE" if front < 9.0 and _wait > -1.0 else ""


func _stabbed() -> void:
	await lv.wait(0.35)
	if not going or _men.is_empty() or _what() != "rush":
		return
	Audio.sfx("trumpet", 0.08, -2.0)
	_loses("rush", "They reach its legs. ATTACK while they are still running.")
	_scatter()
	at += 1


## The rest think better of it.
func _scatter() -> void:
	for i in _men.size():
		_run_off(_men[i], 0.08 * i)
	_men.clear()


func _run_off(w: Warrior, after: float) -> void:
	await lv.wait(after)
	if not is_instance_valid(w) or w.fallen:
		return
	w.go(Vector2(w.foot.x + 17.0 + randf_range(0.0, 3.0), w.foot.y - 4.0), 5.6)
	await lv.wait(4.6)
	if is_instance_valid(w):
		w.queue_free()


## A line of torches: it will not walk into fire.
func _fire(gap: float) -> String:
	if _men.is_empty():
		if gap < 13.0:
			_enter(4, WAY[at][1])
			for w in _men:
				_give_torch(w)
				w.rest = "guard"
		return ""
	if _backing:
		return ""
	if gap < 5.2:
		_shied += 1
		if _shied == 1:
			_shies()
			_loses("fire", "It is afraid of fire. JUMP: make it trumpet, and they run.")
		elif _asked == "":
			_loses("fire", "It has had enough of them, and trumpets by itself.")
			_trumpet()
		return ""
	return "JUMP!  LET IT TRUMPET" if gap < 11.0 else "Men with torches"


func _shies() -> void:
	_backing = true
	Audio.sfx("trumpet", 0.1, -3.0)
	var tw := create_tween()
	tw.tween_property(ele, "x", ele.x - 4.4, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	_backing = false


func _give_torch(w: Warrior) -> void:
	_lit.append(HandTorch.give(w._model, 0.7, 3.0))


## It lies in the road and goes out.
func _drop(h: HandTorch) -> void:
	var f := h.torch
	var from := f.global_position
	f.reparent(lv)
	h.queue_free()
	var turn := f.global_basis.get_rotation_quaternion()
	var lying := Quaternion(turn * Vector3.UP, Vector3(0.9, 0.1, 0.4).normalized()) * turn
	var to := Vector3(from.x + randf_range(-0.6, 0.6), 0, from.z + randf_range(-0.6, 0.4))
	to.y = lv.ground_at(to.x, to.z) + 0.05
	var tw := f.create_tween()
	tw.tween_method(func(k: float):
		f.global_position = from.lerp(to, k) + Vector3(0, sin(k * PI) * 0.4, 0)
		f.quaternion = turn.slerp(lying, k), 0.0, 1.0, 0.4)
	for part in f.get_children():             # the fire dies; the stick is left
		if not part is MeshInstance3D or part == h.fire:
			tw.parallel().tween_property(part, "scale", Vector3.ONE * 0.05, 2.2).set_delay(0.4)
	tw.tween_interval(1.5)
	tw.tween_callback(f.queue_free)


# ------------------------------------------------------------------ what bars the road

## The next bar has men behind it before it comes into the picture.
func _man_the_bar(i: int) -> void:
	if not _bars.has(i) or not _bars[i].men.is_empty() or _bars[i].blows >= _bars[i].need:
		return
	for k in 4:
		var w := Warrior.enlist(lv, "paidal" if k != 1 else "sipahi", Vector2(WAY[i][1] + 2.6 + k * 0.75, [0.9, -0.4, -1.4, 0.3][k]), -1.0, false)
		_bars[i].men.append(w)


func _bar(gap: float, delta: float) -> String:
	if gap < 24.0:
		_man_the_bar(at)
	if _raining:
		return ""
	if gap >= 5.2:
		return "The road is barred" if gap < 12.0 else ""
	_wait = maxf(_wait, 0.0) + delta
	if _wait > PATIENCE and _asked == "":
		_wait = 0.0
		if not _told.has(at):
			_told[at] = true
			_loses("bar", "It frets under their stones. ATTACK: break the bar.")
		_asked = "sweep"
		ele.act("sweep", 0.1, BRISK)
		return ""
	return "ATTACK!  BREAK IT" if _asked == "" else ""


## The trunk comes through.
func _blow() -> void:
	if not going:
		return
	match _what():
		"rush":
			var hit := false
			for w in _men.duplicate():
				if w.foot.x - ele.x < REACH:
					hit = true
					_men.erase(w)
					w.fall(true, 1.0)
					Combat3D.impact(w.global_position + Vector3(0, 1.1, 0), Vector3(1, 0.5, 0))
			if hit:
				Audio.sfx("heavy", 0.05, 0.0)
				Combat3D.rumble(6.0, 70)
				Combat3D.hitstop(0.05)
				_passes("rush")
				_wait = -99.0
				_scatter()
				at += 1
		"bar":
			if WAY[at][1] - ele.x < REACH:
				_struck(at)


func _struck(i: int) -> void:
	var b: Dictionary = _bars[i]
	b.blows += 1
	_wait = 0.0
	var mid := Vector3(WAY[i][1], lv.y(WAY[i][1]) + 1.1, 0)
	Combat3D.splinters(mid, Vector3(1, 0.6, 0.2))
	Combat3D.dust(mid, 2.0)
	Audio.sfx("gate", 0.08, -1.0)
	Combat3D.rumble(6.0, 70)
	lv.cam.shake(5.0)
	if b.blows < b.need:
		for p in b.parts:
			var n: Node3D = p[0]
			var tw := n.create_tween().set_parallel(true)
			tw.tween_property(n, "position:x", n.position.x + randf_range(0.15, 0.4), 0.12)
			tw.tween_property(n, "rotation:z", n.rotation.z - randf_range(0.10, 0.24), 0.12)
		return
	Audio.sfx("crumble", 0.05, 1.0)
	Audio.sfx("branch", 0.05, 0.0)
	Combat3D.hitstop(0.07)
	for k in 3:
		Combat3D.splinters(mid + Vector3(0, 0.2, k - 1.0), Vector3(1, 0.7, 0.2 * (k - 1)))
	for p in b.parts:
		_fly(p[0])
	for w: Warrior in b.men:
		if w.foot.x < WAY[i][1] + 4.4:
			w.fall(true, 1.0)
		else:
			_run_off(w, 0.1)
	b.men.clear()
	_passes("bar")
	at += 1


func _fly(n: Node3D) -> void:
	var from := n.position
	var to := from + Vector3(randf_range(2.0, 6.0), 0, 0)
	to.z = (-1.0 if from.z < 0.3 else 1.0) * randf_range(2.6, 4.2)
	to.y = side(lv, to.x, to.z) + 0.1
	var turn := n.rotation
	var spin := Vector3(randf_range(-1.0, 1.0), randf_range(-1.6, 1.6), -1.4)
	if n is MeshInstance3D:                       # the beam comes down flat
		spin = Vector3(0, randf_range(-0.9, 0.9), 0)
	var tw := n.create_tween()
	tw.tween_method(func(k: float):
		n.position = from.lerp(to, k) + Vector3(0, sin(k * PI) * 2.2, 0)
		n.rotation = turn + spin * k, 0.0, 1.0, 0.75)
	tw.tween_callback(func(): Combat3D.dust(n.position, 1.8))


# ------------------------------------------------------------------ arrows

## They step up on the ridge and hold their arrows into the fire.
func _line_up(i: int) -> void:
	if _bowmen.any(func(m): return m[1] == i):
		return
	for k in 4:
		var bx: float = WAY[i][1] + 12.5 + k * 2.1
		var w := Warrior.enlist(lv, "paidal" if k != 2 else "sipahi", Vector2(bx, -6.2 - 0.7 * (k % 2)), -1.0, false, true)
		_bowmen.append([w, i])


## How many come in this flight, and how many of them at the animal.
func _flight(i: int) -> int:
	var n := 0
	for k in i:
		if WAY[k][0] == "bows":
			n += 1
	return n


func _volley(i: int) -> void:
	_raining = true
	_rains += 1
	var mine := _rains
	var no := _flight(i)
	lv.hud.prompt("FIRE ARROWS!  HOLD BLOCK")
	Audio.sfx("warn", 0.03, -5.0)
	_step_back(true)
	var men: Array = _bowmen.filter(func(m): return m[1] == i and is_instance_valid(m[0])).map(func(m): return m[0])
	for w: Warrior in men:
		w.bend(w.bow_at() + Vector3(-6.0, 5.2, 1.0), 0.8)
		w._holding = 5.5
		var f := FortKit.flame(0.36)
		w.add_child(f)
		f.global_position = w.bow_at() + Vector3(-0.35, 0.55, 0)
		f.add_child(Kumbhalgarh._glow(1.6, Color(1.0, 0.45, 0.14), 0.4))
		var tw := f.create_tween()
		tw.tween_interval(1.25)
		tw.tween_callback(f.queue_free)
	await lv.wait(1.05)
	var before := rain.hits
	var many: int = [16, 20, 24, 28][mini(no, 3)]
	for k in many:
		if not going or mine != _rains or lv.hero.state == Hero3D.S.DEAD:
			break
		var from: Vector3
		if k < 4 and k < men.size() and is_instance_valid(men[k]):
			from = (men[k] as Warrior).bow_at()
			(men[k] as Warrior)._hold.loose()
		else:                                         # the rest come from behind the wall
			from = Vector3(ele.x + randf_range(6.0, 20.0), lv.y(ele.x) + 6.0, -26.0)
		if k % 5 == 0:
			Audio.sfx("arrow_volley", 0.08, -6.0)
		var long := randf_range(1.75, 2.25)
		match k % 5:
			0, 2:
				rain.shoot(from, "beast", [Vector3(-0.80, 2.55, 0.4), Vector3(-0.86, 2.3, -0.8), Vector3(-0.30, 3.25, 1.1), Vector3(-0.55, 2.95, -1.05), Vector3(-0.50, 2.9, 1.8),
					Vector3(-0.88, 2.0, 0.1)][randi() % 6] + Vector3(randf_range(-0.1, 0.1), randf_range(-0.2, 0.1), randf_range(-0.2, 0.2)), long)
			3 when k % 2 == 1:
				rain.shoot(from, "man", Vector3.ZERO, long, 6.0 * _eased())
			_:
				var g := Vector3(ele.x + randf_range(-3.0, 9.0), 0, [-3.4, 2.3, -2.4, 2.9][randi() % 4] + randf_range(-0.5, 0.5))
				g.y = lv.ground_at(g.x, g.z)
				rain.shoot(from, "ground", g, long)
		await lv.wait(0.10 if k < 4 else 0.085)
	while rain and rain.flying() > 0 and mine == _rains:
		await get_tree().physics_frame
	if mine != _rains or ele == null:
		return
	_step_back(false)
	_raining = false
	_answer(men)
	if not going:
		return
	var through := rain.hits - before
	if through > 2:
		_loses("bows", "Fire arrows. Hold BLOCK until the last of them is down.")
		if going and ele.clip == "" and _asked == "":
			ele.act("struck", 0.15, 1.7)
	else:
		_passes("bows")


## The picture opens, so that one sees them come.
func _step_back(on: bool) -> void:
	if _view:
		_view.kill()
	_view = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	_view.tween_property(lv.cam, "distance", 15.6 if on else 13.0, 0.9)
	_view.tween_property(lv.cam, "look_up", 3.7 if on else 2.7, 0.9)


## His two archers send something back, and the ridge empties.
func _answer(men: Array) -> void:
	men = men.filter(func(w): return is_instance_valid(w) and not w.fallen)
	if men.is_empty():
		return
	var mark: Variant = men[0]
	for w in _ours:
		if is_instance_valid(w) and w._hold:
			w.face(1.0)
			w.bend(mark.global_position + Vector3(0, 3.0, 0), 0.4)
			w._holding = 0.9
	await lv.wait(0.55)
	for w in _ours:
		if is_instance_valid(w) and w._hold:
			w._hold.loose()
			if is_instance_valid(mark):
				var p := Projectile3D.fire(lv, "arrow", w.bow_at(), Combat3D.ballistic(w.bow_at(), mark.global_position + Vector3(0, 1.2, 0), 27.0, 9.8), 0.0, null)
				p.collides = false
				p.life = 0.75
				Audio.sfx("bow", 0.1, -8.0)
	await lv.wait(0.62)
	for w in men:
		if is_instance_valid(w):
			if w == mark and going:
				w.fall(false, 1.0)
			else:
				_run_off(w, randf_range(0.1, 0.5))


# ------------------------------------------------------------------ it goes down

func _goes_down() -> void:
	going = false
	floored = true
	_rains += 1
	_raining = false
	_step_back(false)
	_asked = ""
	lv.hud.prompt("")
	lv.hud._boss_box.visible = false
	lv.cinematic(true)
	ele.sink()
	for w in _men:
		if is_instance_valid(w):
			_run_off(w, 0.5)
	_men.clear()
	await lv.wait(0.55)
	if ele == null:
		return
	var hero := lv.hero
	if hero.mount == ele:                        # clear of it as the knees touch the ground
		var from := hero.global_position
		hero.dismount(from)
		hero.rotation.y = -PI * 0.5
		hero.set_physics_process(false)
		hero._act("air", 0.12)
		var to := Vector3(ele.x + 5.6, lv.y(ele.x + 5.6), 0)
		var leap := create_tween()
		leap.tween_method(func(k: float): hero.global_position = from.lerp(to, k) + Vector3(0, sin(k * PI) * 1.3, 0), 0.0, 1.0, 0.72)
		leap.tween_callback(func():
			hero.set_physics_process(true)
			hero.velocity = Vector3.ZERO
			hero.rotation.y = PI * 0.5              # he looks back at it
			Combat3D.dust(to + Vector3(0, 0.05, 0), 1.2)
			Audio.sfx("land", 0.05, -2.0))
	Audio.sfx("dodge", 0.05, -3.0)
	await lv.wait(1.0)
	lv.hud.caption("IT CAN GO NO FURTHER", "Too many arrows. Hold BLOCK when the fire comes down:\nPratap's dhal has to cover it.", 3.0)
	await lv.wait(2.6)
	var tw := create_tween()
	tw.tween_property(lv.hud.fade, "color:a", 1.0, 0.6)
	await tw.finished
	if ele == null:
		return
	lv.cinematic(false)
	again()
	var up := create_tween()
	up.tween_property(lv.hud.fade, "color:a", 0.0, 0.6)


# ------------------------------------------------------------------ after a fall

## On its neck again, a little before the place; what was broken stays broken.
## A flight of arrows that felled it or him is flown again.
func again() -> void:
	falls += 1
	floored = false
	_rains += 1
	rain.clear()
	ele.rise()
	ele.gait.tired = 0.0
	ele.clip = ""
	ele.speed = 0.0
	_told.erase("weak")
	for m in _bowmen:
		if is_instance_valid(m[0]):
			m[0].queue_free()
	_bowmen.clear()
	if at > 0 and WAY[at - 1][0] == "bows" and ele.x < WAY[at - 1][1] + 14.0:
		at -= 1
	for w in _men:
		if is_instance_valid(w):
			w.queue_free()
	_men.clear()
	_lit.clear()
	_asked = ""
	_wait = 0.0
	_shied = 0
	_raining = false
	_backing = false
	if at < WAY.size():
		ele.x = minf(ele.x, WAY[at][1] - 10.0)
	ele._stand()
	_mount()
	lv.cam.target = ele
	lv.hud.prompt("")
	going = true
	lv.hud.show_boss(ele)
	_step_back(false)


## Everyone and everything of it leaves the stage.
func close() -> void:
	going = false
	var hero := lv.hero
	hero.instead_of_cut = Callable()
	if hero.mount == ele:
		hero.dismount(Vector3(ele.x, lv.y(ele.x) + 0.1, 0))
	lv.hud.set_riding(false)
	lv.hud.show_only([])
	var all: Array = _men + _ours + _bowmen.map(func(m): return m[0])
	for i in _bars:
		all.append_array(_bars[i].men)
	for w in all:
		if is_instance_valid(w):
			w.queue_free()
	_rains += 1
	_left = heart
	lv.hud._boss_box.visible = false
	rain.clear()
	rain.queue_free()
	rain = null
	ele.queue_free()
	ele = null
	visible = false
