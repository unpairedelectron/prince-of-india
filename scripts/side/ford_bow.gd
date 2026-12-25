class_name FordBow
extends Node3D
## GAMEPLAY - FICTIONAL. The villages are behind the palisade, but some of the
## vanguard go round by the stream with torches, to burn the empty houses.
## Pratap stands on a rock above the ford with a bow.
##   hold ATTACK: the bow bends, and the mark on the ground goes farther out
##   let go: the arrow flies there, and it is on fire
## There are two heaps of dry wood by the water: a burning arrow lights them, and
## whoever is near runs. A man who gets through burns a house. The last house
## always stands, and the men beside him shoot too: nobody can lose this.

signal over

const FROM := 1064.0
const TO := 1190.0
const STAND := 1081.2             ## Pratap, on the rock
const LEDGE := 4.5
const HOUSES := [1085.6, 1088.4, 1091.2, 1094.4, 1097.2, 1100.2]
const DEEP := [-8.8, -14.2, -9.4, -15.0, -8.8, -14.4]
const STREAM := Vector2(1101.0, 1107.0)
const HEAPS := [1097.6, 1108.0]
const NEAR := 6.5                 ## how far the arrow goes with the bow hardly bent,
const FAR := 27.4                 ## and with the string at his cheek
const BEND := 1.35                ## seconds from one to the other
const FLY := 27.0
const HIT := 1.35                 ## metres: a thumb is not a ruler
## [seconds after the one before, who, how fast]
const WAY := [[0.5, "torch", 1.7], [3.6, "torch", 1.7], [3.2, "torch", 2.0], [3.0, "torch", 1.8],
	[6.0, "bow", 2.6], [1.2, "torch", 1.9], [1.0, "torch", 1.9], [3.6, "shield", 1.5], [3.4, "torch", 2.2],
	[6.0, "bow", 2.6], [0.8, "torch", 2.0], [0.5, "torch", 2.0], [0.5, "torch", 2.0], [4.2, "shield", 1.5], [2.0, "torch", 2.6], [2.4, "torch", 2.6]]
const LAND := [Vector2(FROM - 10.0, LEDGE), Vector2(1082.6, LEDGE), Vector2(1084.2, 0.2), Vector2(1097.0, 0.1), Vector2(STREAM.x, -0.1), Vector2(1102.8, -0.62), Vector2(1105.2, -0.62),
	Vector2(STREAM.y, -0.1), Vector2(1116.0, 0.3), Vector2(TO + 10.0, 1.2)]

var lv: Chavand
var going := false
var burning := 0
var shot := 0
var struck := 0
var left := WAY.size()            ## of them, still to be dealt with
var lit := 0
var held := -1.0                  ## seconds the string has been going back; below 0: at rest
var reach := NEAR
var _men: Array = []              ## [Warrior, kind, pace, wounds, torch flames, next shot]
var _all: Array = []             ## everyone who came, fallen and fled too
var _next := 0
var _wait := 1.2
var _bow: BowHold
var _hidden: Array = []
var _ring: MeshInstance3D
var _dots: Array[MeshInstance3D] = []
var _rest := 0.0
var _heaps: Array = []            ## [x, lit]
var _friends: Array[Warrior] = []
var _helped := 0.0
var _burnt := {}
var _eye: Node3D
var _shafts: Array = []
var _was_down := false
var _said := 0


static func plan(level: Chavand) -> FordBow:
	var f := FordBow.new()
	f.name = "FordBow"
	f.lv = level
	level.add_child(f)
	return f


static func line() -> PackedVector2Array:
	return PackedVector2Array(LAND)


## The rock is a spur: behind it the ground lies as low as the ford.
static func side(x: float, z: float) -> float:
	var h := SideLevel.height_at(line(), x)
	if x < 1084.6:
		h = lerpf(0.4, h, smoothstep(-6.4, -3.2, z))
	var n := SideLevel._hills.get_noise_2d(x * 0.9, z * 1.2)
	return h + smoothstep(-15.0, -34.0, z) * (3.4 + 2.4 * n) * (1.0 - 0.7 * smoothstep(6.0, 2.0, absf(x - 1104.0))) - smoothstep(3.0, 8.0, z) * 0.6 * (0.0 if x < 1084.6 else 1.0)


# ------------------------------------------------------------------ the ford (built with the level, out of sight)

func _ready() -> void:
	var kit := lv.kit
	for i in HOUSES.size():
		var z := DEEP[i] as float
		kit.put(["hut", "hut_b", "kothi", "hut", "hut_b", "hut"][i], Vector3(HOUSES[i], side(HOUSES[i], z), z), [0.1, -0.12, 0.0, 0.14, -0.08, 0.05][i])
	kit.put("cart", Vector3(1092.6, side(1092.6, -5.0), -5.0), 0.3)
	kit.put("sacks", Vector3(1096.0, side(1096.0, -5.6), -5.6), 0.2, Vector3.ONE * 0.8)
	for h in HEAPS:
		_heaps.append([h, false])
		kit.put("beacon", Vector3(h, side(h, -1.9), -1.9), 0.3, Vector3(1.15, 0.72, 1.15))
	lv._fire(Vector3(1094.6, side(1094.6, -6.2), -6.2), 0.9)
	lv._fire(Vector3(1087.6, side(1087.6, -5.2), -5.2), 0.6, "torch")
	lv._fire(Vector3(1110.6, side(1110.6, -3.4), -3.4), 0.6, "torch")
	lv._fire(Vector3(STAND - 2.5, LEDGE, -1.7), 0.75, "torch")     # he is seen from the ford, and does not mind
	for c in [[1082.6, 2.7, 2.2], [1083.7, 1.9, 1.5], [1084.6, 0.9, 1.2], [1084.0, -2.4, 1.9], [1081.0, 3.4, 2.3], [1079.0, 3.2, 2.6], [1084.9, 2.9, 1.3], [1082.4, 3.9, 1.7], [1085.4, -2.0, 1.1]]:
		var g := side(c[0], c[1])                 # the face of the rock
		lv.scenery.add("rock%d" % (int(c[0] * 10.0) % 6), Vector3(c[0], minf(g, LEDGE - 1.1 * c[2]) - 0.3, c[1]), Vector3(1.0, 1.25, 1.0) * c[2], c[0] * 7.0)
	var x := FROM - 4.0
	while x < TO:
		if absf(x - 1104.0) > 4.5 and (x > 1102.0 or x < 1081.0):
			lv._put(["teak0", "teak1", "teak2", "dhok1"].pick_random(), x, randf_range(-13.0, -8.0) if x > 1102.0 else randf_range(-20.0, -13.0), Vector3.ONE * randf_range(0.85, 1.2))
		lv._put(["dhok0", "teak1", "teak2"].pick_random(), x + 2.0, randf_range(-32.0, -18.0), Vector3.ONE * randf_range(1.0, 1.35))
		x += randf_range(4.0, 7.0)
	x = 1084.8
	while x < TO:
		var z := randf_range(-7.0, -3.4)
		if HOUSES.all(func(h): return absf(h - x) > 1.0) or z > -5.0:
			lv._put("rock%d" % (randi() % 6) if randf() < 0.5 else "shrub%d" % (randi() % 2), x, z, Vector3.ONE * randf_range(0.5, 1.0))
		if randf() < 0.6:
			lv._put("rock%d" % (randi() % 6), x, randf_range(3.6, 5.4), Vector3(0.8, 0.5, 0.6) * randf_range(0.6, 1.1), 0.1)
		x += randf_range(2.2, 4.2)
	x = 1083.0
	while x < 1112.0:                             # the meadow between us and the ford, lit like the rest
		var fz := randf_range(6.0, 14.0)
		var what: String = "grass%d" % (randi() % 4) if randf() < 0.72 else ("fern%d" % (randi() % 3) if randf() < 0.75 else "rock%d" % (randi() % 6))
		lv._put(what, x, fz, Vector3.ONE * (randf_range(0.7, 1.3) if not what.begins_with("rock") else randf_range(0.2, 0.45)))
		x += randf_range(0.3, 0.7)
		if x > STREAM.x - 0.5 and x < STREAM.y + 0.5:
			x = STREAM.y + 0.6
	for k in 9:                                   # stones in the water
		lv._put("rock%d" % (randi() % 6), randf_range(STREAM.x, STREAM.y), [-8.0, -5.6, -3.6, 3.0, 4.6][k % 5] + randf_range(-0.6, 0.6), Vector3.ONE * randf_range(0.5, 0.9))
	for k in 8:                                   # and round the foot of the rock
		lv._put("rock%d" % (randi() % 6), 1084.6 + randf_range(-0.4, 1.6), [-2.6, 2.6, 3.6, -3.4][k % 4], Vector3.ONE * randf_range(0.7, 1.4), 0.2)
	for i in 420:
		var gx := randf_range(FROM, TO)
		var gz := randf_range(-13.0, 6.0)
		if absf(gz) < 1.7 or (gx > STREAM.x and gx < STREAM.y):
			continue
		lv._put("grass%d" % (randi() % 4), gx, gz, Vector3.ONE * randf_range(0.6, 1.1))
	for k in 2:
		lv._strip(load("res://assets/env/nal_b.webp") if k == 0 else load("res://assets/env/nal_a.webp"), 1040.0 + k * 170.0, -6.0, -70, 190, 0.32, 0.46, k == 1, -30, 0.26)
	var l := OmniLight3D.new()                    # of the torch behind him
	l.light_color = Color(1.0, 0.62, 0.32)
	l.light_energy = 2.4
	l.omni_range = 6.0
	add_child(l)
	l.position = Vector3(STAND + 0.2, LEDGE + 2.0, 2.4)
	_water()
	_eye = Node3D.new()
	add_child(_eye)
	_eye.position = Vector3(1094.2, 0.0, 0.0)


func _water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 17:
		var a := -30.0 + i * 3.0
		for k in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
			var p := Vector3(lerpf(STREAM.x - 0.2, STREAM.y + 0.2, k[1]), -0.30, a + 3.0 * k[0])
			st.set_color(Color(0.35, 0, 0))
			st.set_uv(Vector2(p.z, k[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/stream.gdshader")
	m.set_shader_parameter("ripple", FortKit.noise())
	m.set_shader_parameter("deep", Color(0.05, 0.08, 0.14))
	m.set_shader_parameter("sky", Color(0.30, 0.42, 0.62))
	m.set_shader_parameter("foam", Color(0.55, 0.65, 0.80))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# ------------------------------------------------------------------ Pratap with a bow

## The screen is black when this is called.
func open() -> void:
	var hero := lv.hero
	hero.global_position = Vector3(STAND, LEDGE + 0.05, 0)
	hero.velocity = Vector3.ZERO
	hero.rotation.y = -PI * 0.5
	hero._go(Hero3D.S.MOVE)
	for hand in ["*_RightHand", "*_LeftForeArm"]:
		for mi in hero._model.find_children(hand, "MeshInstance3D", true, false):
			if (mi as Node3D).visible:
				(mi as Node3D).visible = false
				_hidden.append(mi)
	_bow = BowHold.give(hero._model)
	for i in 2:
		var w := Warrior.enlist(lv, "bhil", Vector2(STAND - 1.7 - i * 1.5, -0.9 - i * 0.5), 1.0, false)
		w.rest = "idle"
		_friends.append(w)
	lv.cam.target = _eye
	lv.cam.focus = null
	lv.cam.bounds = Vector2(-INF, INF)
	lv.cam._x = _eye.position.x
	_marks()


func go() -> void:
	going = true
	lv.hero.input_enabled = false             # the bow reads the thumb itself
	lv.hud.show_only(["attack"])
	lv.hud.prompt("HOLD ATTACK, THEN LET GO")
	_count()


func _count() -> void:
	lv.hud.objective("Keep the torches from the houses.  Standing: %d of %d" % [HOUSES.size() - burning, HOUSES.size()])


func _marks() -> void:
	Kumbhalgarh._glow(1.0, Color.WHITE, 1.0).free()
	_ring = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3.0, 2.6)
	_ring.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = Kumbhalgarh._halo
	m.disable_fog = true
	_ring.material_override = m
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_ring.visible = false
	var dot := StandardMaterial3D.new()
	dot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dot.disable_fog = true
	for i in 16:
		var d := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.10
		s.height = 0.20
		s.radial_segments = 8
		s.rings = 4
		d.mesh = s
		d.material_override = dot
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.visible = false
		add_child(d)
		_dots.append(d)


func _from() -> Vector3:
	return lv.hero.global_transform * Vector3(0.02, 1.45, -0.6)


func _flight(to: Vector3) -> float:
	var v := Combat3D.ballistic(_from(), to, FLY, 9.8)
	return (to.x - _from().x) / maxf(1.0, v.x)


## Where a man will be when an arrow loosed now comes down.
func _then(m: Array, secs: float) -> float:
	var w: Warrior = m[0]
	return w.foot.x - (m[2] * secs if w.moving() else 0.0)


## Who is struck if the arrow goes to `x`.
func aim_at(x: float) -> Array:
	var secs := _flight(Vector3(x, side(x, 0.0), 0))
	var best: Array = []
	for m in _men:
		if not is_instance_valid(m[0]) or m[0].fallen or m[6] <= 0:
			continue
		var d := absf(_then(m, secs) - x)
		if d < HIT and (best.is_empty() or d < absf(_then(best, secs) - x)):
			best = m
	return best


func _heap_at(x: float) -> int:
	for i in _heaps.size():
		if not _heaps[i][1] and absf(_heaps[i][0] - x) < 1.1:
			return i
	return -1


func _physics_process(delta: float) -> void:
	if not going or lv.hero == null:
		return
	_send(delta)
	_their_arrows(delta)
	_help(delta)
	_shoot(delta)
	if _next >= WAY.size() and left <= 0:
		going = false
		held = -1.0
		_bow.loose()
		_ring.visible = false
		for d in _dots:
			d.visible = false
		lv.hud.prompt("")
		over.emit()


func _shoot(delta: float) -> void:
	_rest -= delta
	var down := Input.is_action_pressed("attack") and not lv.hud._cine
	if held < 0.0:
		if down and not _was_down and _rest <= 0.0:
			held = 0.0
			_bow.bend(0.45, 0.1)
			Audio.sfx("branch", 0.2, -16.0)
		_was_down = down
		return
	_was_down = down
	held += delta
	var k := fmod(held / BEND, 2.0)               # held too long, his arm gives a little, and comes back
	reach = lerpf(NEAR, FAR, k if k <= 1.0 else 2.0 - k)
	var x := STAND + reach
	var to := Vector3(x, side(x, 0.0) + 0.1, 0)
	var from := _from()
	var v := Combat3D.ballistic(from, to, FLY, 9.8)
	_bow.pitch = clampf(atan2(v.y, v.x), -0.7, 0.7)
	var gold := not aim_at(x).is_empty() or _heap_at(x) >= 0
	var c := Color(1.0, 0.72, 0.18) if gold else Color(0.62, 0.74, 1.0)
	_ring.visible = true
	_ring.position = to
	_ring.scale = Vector3.ONE * (1.25 if gold else 1.0)
	(_ring.material_override as StandardMaterial3D).albedo_color = Color(c, 1.0 if gold else 0.85)
	(_dots[0].material_override as StandardMaterial3D).albedo_color = c
	var secs := (to.x - from.x) / maxf(1.0, v.x)
	for i in _dots.size():
		var t := secs * (i + 1.5) / (_dots.size() + 1)
		_dots[i].visible = true
		_dots[i].position = from + v * t + Vector3(0, -4.9 * t * t, 0)
	if down or held < 0.12:
		return
	_loose(x)


func _loose(x: float) -> void:
	held = -1.0
	_rest = 0.35
	shot += 1
	_bow.loose()
	_ring.visible = false
	for d in _dots:
		d.visible = false
	Audio.sfx("bow", 0.06, -1.0)
	if shot == 2:
		lv.hud.prompt("")
	var m := aim_at(x)
	var to := Vector3(x, side(x, 0.0) + 0.05, randf_range(-0.2, 0.2))
	var secs := _flight(to)
	if not m.is_empty():
		m[6] -= 1                                 # this one has his name on it
		to = Vector3(_then(m, secs), side(_then(m, secs), m[0].foot.y) + 1.15, m[0].foot.y)
	var heap := _heap_at(x)
	if m.is_empty() and heap >= 0:
		to = Vector3(_heaps[heap][0], side(_heaps[heap][0], -1.9) + 0.8, -1.9)
	_fly(_from(), to, true)
	await lv.wait(_flight(to))
	if not is_inside_tree():
		return
	if not m.is_empty() and is_instance_valid(m[0]):
		_hit(m)
	if heap >= 0:
		_light(heap)
	if m.is_empty() and heap < 0:
		Audio.sfx("spike", 0.15, -12.0)
		Combat3D.dust(to, 0.7)


func _fly(from: Vector3, to: Vector3, fire: bool) -> void:
	var p := Projectile3D.fire(lv, "arrow", from, Combat3D.ballistic(from, to, FLY, 9.8), 0.0, null)
	p.friendly = true
	p.drag = 0.0
	if fire:
		var f := FortKit.flame(0.5)
		p.add_child(f)
		f.add_child(Kumbhalgarh._glow(4.0, Color(1.0, 0.5, 0.16), 0.5))
	_shafts.append(p)
	await lv.wait(_flight(to) if from.x < to.x else from.distance_to(to) / FLY)
	await lv.wait(0.02 if side(to.x, 0.0) + 0.5 < to.y else 1.6)
	if is_instance_valid(p):
		p.queue_free()


# ------------------------------------------------------------------ those who come

func _send(delta: float) -> void:
	if _next >= WAY.size():
		return
	_wait -= delta
	if _men.is_empty() and _wait > 1.6:           # he is quick: the next do not keep him waiting
		_wait = 1.6
	if _wait > 0.0:
		return
	var o: Array = WAY[_next]
	_next += 1
	if _next < WAY.size():
		_wait = WAY[_next][0]
	var w := Warrior.enlist(lv, "sipahi" if o[1] == "shield" else "paidal", Vector2(1113.4, [-0.7, 0.4, -0.1, 0.9][_next % 4]), -1.0, true, o[1] == "bow")
	var m := [w, o[1], o[2], 2 if o[1] == "shield" else 1, [], 2.2, 2 if o[1] == "shield" else 1]
	_men.append(m)
	_all.append(w)
	if o[1] == "bow":
		w.go(Vector2(1107.8, w.foot.y), o[2])
		if _said == 0:
			_said = 1
			lv.hud.toast("An archer. He stands where the light ends.", 2.4)
		return
	_torch(m)
	if o[1] == "shield" and _said < 2:
		_said = 2
		lv.hud.toast("He has a shield. It takes two.", 2.4)
	var i := _next_house()
	w.go(Vector2(HOUSES[i] + 0.6, w.foot.y), o[2])
	w.arrived.connect(func(): _burn(m, i), CONNECT_ONE_SHOT)


func _next_house() -> int:
	for i in range(HOUSES.size() - 1, 0, -1):     # the nearest to them first; the one below the rock never
		if not _burnt.has(i):
			return i
	return 1


func _torch(m: Array) -> void:
	var hold := BoneAttachment3D.new()
	hold.bone_name = "LeftHand"
	(m[0]._model.find_child("Skeleton3D", true, false) as Skeleton3D).add_child(hold)
	var fl := FortKit.flame(0.72)
	hold.add_child(fl)
	fl.position = Vector3(0, 0.12, 0)
	fl.add_child(Kumbhalgarh._glow(3.2, Color(1.0, 0.42, 0.12), 0.40))
	m[4].append(fl)


func _douse(m: Array) -> void:
	for f in m[4]:
		if is_instance_valid(f):
			f.queue_free()
	m[4].clear()


func _hit(m: Array) -> void:
	var w: Warrior = m[0]
	if w.fallen:
		return
	m[3] -= 1
	Combat3D.impact(w.global_position + Vector3(0, 1.2, 0), Vector3(1, 0.2, 0))
	if m[3] > 0:
		Audio.sfx("block", 0.05, 0.0)
		Combat3D.sparks(w.global_position + Vector3(-0.4, 1.2, 0), Vector3(-1, 0.4, 0), 18)
		lv.hud.toast("The shield is split. Once more!", 1.4)
		return
	struck += 1
	Audio.sfx("hit", 0.08, -1.0)
	_douse(m)
	w.fall(true, 1.0)
	_gone(m)


func _gone(m: Array) -> void:
	if m in _men:
		_men.erase(m)
		left -= 1


func _flee(m: Array) -> void:
	var w: Warrior = m[0]
	for c in w.arrived.get_connections():
		w.arrived.disconnect(c.callable)
	_douse(m)
	_gone(m)
	w.go(Vector2(1117.0, w.foot.y - 1.0), 5.4)
	await w.arrived
	if is_instance_valid(w):
		w.queue_free()


func _light(i: int) -> void:
	if _heaps[i][1]:
		return
	_heaps[i][1] = true
	lit += 1
	var x: float = _heaps[i][0]
	Audio.sfx("mount", 0.1, 1.0, 0.7)
	Combat3D.flash(Vector3(x, 1.4, -1.0), Color(1.0, 0.6, 0.25), 4.0, 0.0, 0.2)
	for k in 3:
		lv._flame(Vector3(x + (k - 1) * 0.5, side(x, -1.8) + 0.65, -1.7 + 0.1 * k), [1.3, 2.0, 1.4][k])
	var n := 0
	for m in _men.duplicate():
		if is_instance_valid(m[0]) and absf(m[0].foot.x - x) < 3.8:
			n += 1
			_flee(m)
	if n > 0:
		lv.hud.toast("They run from the fire" if n > 1 else "He runs from the fire", 1.6)


func _burn(m: Array, i: int) -> void:
	var w: Warrior = m[0]
	if w.fallen or not m in _men:
		return
	_douse(m)
	m[6] = 0
	w.face(-1.0)
	w.act("cleave", 0.1, 1.2)
	var from := w.global_position + Vector3(0, 1.6, 0)
	if burning < HOUSES.size() - 1 and not _burnt.has(i):
		_burnt[i] = true
		burning += 1
		_count()
		var z := DEEP[i] as float
		var to := Vector3(HOUSES[i], side(HOUSES[i], z) + 2.6, z + 1.9)
		var spark := FortKit.flame(0.6)
		add_child(spark)
		var tw := create_tween()
		tw.tween_method(func(t: float): spark.global_position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 1.8, 0), 0.0, 1.0, 0.7)
		tw.tween_callback(func():
			spark.queue_free()
			Audio.sfx("mount", 0.1, 0.0, 0.7)
			for k in 4:
				lv._flame(to + Vector3((k - 1.5) * 0.9, -0.5 + 0.5 * (k % 2), 0.1 * k), 1.5 + 0.5 * (k % 2)))
		if burning <= 2:
			lv.hud.toast(["A house burns. Let go when the mark turns gold.", "Another one. The mark shows where he will be."][burning - 1], 2.6)
	await lv.wait(0.8)
	if is_instance_valid(w) and not w.fallen:
		_flee(m)


## Their archers stand beyond the water. They sting, and no more than that.
func _their_arrows(delta: float) -> void:
	for m in _men:
		if m[1] != "bow" or not is_instance_valid(m[0]) or m[0].moving():
			continue
		m[5] -= delta
		if m[5] > 0.0:
			continue
		m[5] = 3.8
		var w: Warrior = m[0]
		w.set_meta("loosed", w.get_meta("loosed", 0) + 1)
		w.bend(lv.hero.global_position + Vector3(0, 1.1, 0), 0.8)
		w._holding = 1.6
		get_tree().create_timer(1.0, false).timeout.connect(func():
			if not going or not is_instance_valid(w) or w.fallen:
				return
			if w._hold:
				w._hold.loose()
			Audio.sfx("bow", 0.1, -6.0)
			var hero := lv.hero
			var at := hero.global_position + Vector3(0, 1.1, 0)
			_fly(w.bow_at(), at, false)
			await lv.wait(w.bow_at().distance_to(at) / FLY)
			if going and hero.hp > 30.0:
				hero.hp -= 6.0
				hero.health_changed.emit(hero.hp, hero.MAX_HP)
				Audio.sfx("hurt", 0.05, -5.0)
				lv.cam.shake(3.0))


## The two beside him: they shoot when houses burn, and what stands about too long.
func _help(delta: float) -> void:
	_helped -= delta
	if _helped > 0.0:
		return
	for m in _men:
		var w: Warrior = m[0]
		if not is_instance_valid(w) or w.fallen or m[6] <= 0:
			continue
		if (m[1] == "bow" and w.get_meta("loosed", 0) > 2) or (m[1] != "bow" and burning >= 2 and w.foot.x < 1102.0):
			_helped = 6.5 if burning < 4 else 4.0
			var f := _friends[randi() % _friends.size()]
			f.bend(w.global_position + Vector3(0, 1.2, 0), 0.5)
			f._holding = 1.3
			m[6] = 0
			await lv.wait(0.7)
			if is_instance_valid(f) and f._hold:
				f._hold.loose()
			if is_instance_valid(w) and not w.fallen and m in _men:
				_fly(f.bow_at(), w.global_position + Vector3(-0.5, 1.1, 0), false)
				await lv.wait(f.global_position.distance_to(w.global_position) / FLY)
				if is_instance_valid(w) and m in _men:
					m[3] = 1
					_hit(m)
					struck -= 1
			return


## Everyone and everything of it leaves the stage, and he has his sword again.
func close() -> void:
	going = false
	if is_instance_valid(_bow):
		_bow.queue_free()
	for mi in _hidden:
		if is_instance_valid(mi):
			mi.visible = true
	_hidden.clear()
	for w in _friends + _all:
		if is_instance_valid(w):
			w.queue_free()
	for s in _shafts:
		if is_instance_valid(s):
			s.queue_free()
	lv.hud.show_only([])
	_ring.visible = false
