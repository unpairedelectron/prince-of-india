class_name LivingBody
extends SkeletonModifier3D
## What the recorded clips leave out: a man breathes, looks at the man he is
## fighting, leans into his run, gives where he is struck; he blinks, frowns behind
## his shield, bares his teeth in a cut, and his mouth moves when he speaks.
## Laid over every clip, before the arms are placed (ShieldHold and the others).
## The face needs a model with shapes (tools/character_pipeline/face_shapes.py).

const FAR := 9.0                 ## he takes notice of a man this near
const TURN := 1.2                ## radians his head goes round
const SEEN := 0.55               ## he shows the watcher so much of his face
const EYES := 0.436              ## one unit of the eye shapes: 25 degrees
const OPEN := 0.45               ## the jaw's furthest: beyond it the beard tears

var man: Node3D                  ## Hero3D, Foe3D or Warrior
var mark: Node3D                 ## whom he looks at
var said := PackedByteArray()    ## how loud the line is, 25 times a second
var _said_t := 0.0
var _t := randf() * 10.0
var _wind := 0.0                 ## out of breath, 0..1
var _turn := Quaternion.IDENTITY
var _rest := Vector3.BACK        ## where the face points, seen from the head bone
var _rest_inv := Basis.IDENTITY
var _lean := 0.0
var _side := 0.0
var _jolt := Vector3.ZERO        ## the blow still in him
var _jolt_v := Vector3.ZERO
var _blink := randf_range(0.5, 3.0)
var _seek := 0.0
var _b := {}
var _skin: Array[MeshInstance3D] = []
var _eyes: Array[MeshInstance3D] = []
var _at := {}                    ## shape -> [now, last drawn]
var _full := false


static func give(model: Node, whose: Node3D) -> LivingBody:
	var sk := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null or sk.find_bone("Spine1") < 0 or sk.find_bone("Head") < 0:
		return null
	var l := LivingBody.new()
	l.name = "LivingBody"
	l.man = whose
	for n in ["LowerBack", "Spine", "Spine1", "Neck", "Neck1", "Head", "LeftShoulder", "RightShoulder"]:
		l._b[n] = sk.find_bone(n)
	l._rest_inv = sk.get_bone_global_rest(l._b.Head).basis.orthonormalized().inverse()
	l._rest = l._rest_inv * Vector3.BACK
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh.get_blend_shape_count() == 0:
			continue
		(l._eyes if mi.find_blend_shape_by_name("look_x") >= 0 else l._skin).append(mi)
	l._full = not l._skin.is_empty()
	sk.add_child(l)
	if l._full:
		_smooth(model.find_child("AnimationPlayer", true, false))
	return l


static var _smoothed := {}

## The joints go through their recorded places in a curve, not in straight pieces:
## it shows where a cut is slowed down.
static func _smooth(p: AnimationPlayer) -> void:
	if p == null:
		return
	for n in p.get_animation_list():
		var a := p.get_animation(n)
		if _smoothed.has(a.get_rid()):
			continue
		_smoothed[a.get_rid()] = true
		for i in a.get_track_count():
			if a.track_get_type(i) == Animation.TYPE_ROTATION_3D and a.track_get_interpolation_type(i) == Animation.INTERPOLATION_LINEAR:
				a.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC)


## A blow from there, so hard (0..1).
func struck(dir: Vector3, power: float) -> void:
	var d := man.global_basis.inverse() * dir.normalized() if dir.length() > 0.01 else Vector3(0, 0, 1)
	_jolt_v += Vector3(d.z * 7.0, d.x * 5.0, -d.x * 6.0) * power
	_blink = 0.0


func speak(loud: PackedByteArray) -> void:
	said = loud
	_said_t = 0.0


func speaking() -> bool:
	return _said_t * 25.0 < said.size()


func _state(names: Array) -> bool:
	var s: Variant = man.get("state")
	if s == null:
		return false
	var e: Dictionary = Foe3D.S if man is Foe3D else Hero3D.S
	return names.any(func(n): return e.has(n) and e[n] == s)


func _find() -> void:
	mark = null
	if man is Foe3D:
		mark = man.hero if man.hero != null and not man.watching else null
		return
	var best := FAR
	for f: Node3D in get_tree().get_nodes_in_group("foe3d"):
		var d := f.global_position.distance_to(man.global_position)
		if d < best and f.alive():
			best = d
			mark = f


func _process_modification_with_delta(delta: float) -> void:
	if not is_instance_valid(man) or not man.is_inside_tree():
		return
	_t += delta
	var dead := _state(["DEAD"])
	_seek -= delta
	if _seek <= 0.0 or not is_instance_valid(mark):
		_seek = 0.3
		_find()
	var sk := get_skeleton()
	var v: Vector3 = man.velocity if man is CharacterBody3D else Vector3.ZERO
	var fast := clampf(Vector2(v.x, v.z).length() / 5.6, 0.0, 1.3)
	var at_work := _state(["ATTACK", "HEAVY", "SPECIAL", "DODGE", "TRICK"])
	_wind = move_toward(_wind, 1.0 if at_work or fast > 0.9 else 0.0, delta * (0.35 if at_work else 0.12))
	if dead:
		_face(delta, true, at_work, 0.0, 0.0)
		return
	# --- how he leans: into his run, back when he stops
	var f := man.global_basis.inverse() * v
	_lean = lerpf(_lean, clampf(-f.z / 5.6, -1.0, 1.2) * 0.10, minf(1.0, delta * 5.0))
	_side = lerpf(_side, clampf(f.x / 5.6, -1.0, 1.0) * 0.08, minf(1.0, delta * 5.0))
	# --- the blow swings out of him like a spring
	_jolt_v += (-_jolt * 160.0 - _jolt_v * 14.0) * delta
	_jolt += _jolt_v * delta
	_jolt = _jolt.limit_length(0.45)
	var breath := sin(_t * TAU * lerpf(0.27, 0.62, _wind)) * lerpf(0.012, 0.035, _wind)
	_bend(sk, "LowerBack", Vector3(_lean * 0.5 + _jolt.x * 0.3, _jolt.y * 0.3, _side * 0.5 + _jolt.z * 0.3))
	_bend(sk, "Spine1", Vector3(_lean * 0.5 - breath + _jolt.x * 0.5, _jolt.y * 0.5, _side * 0.5 + _jolt.z * 0.4))
	_bend(sk, "Neck1", Vector3(breath * 0.6 - _lean * 0.4 - _jolt.x * 0.3, 0.0, 0.0))
	_bend(sk, "Head", Vector3(-_lean * 0.5 - _jolt.x * 0.5, -_jolt.y * 0.4, 0.0))
	var left := _gaze(sk, delta, at_work)
	_face(delta, false, at_work, left.x, left.y)


## The clips were recorded with nobody there: heads hang, or look past him. The head
## is brought round to the man he faces, and a little to those who watch; the neck
## does two fifths of it. Returns what is left for the eyes, sideways and up.
func _gaze(sk: Skeleton3D, delta: float, at_work: bool) -> Vector2:
	var i: int = _b.Head
	var g := sk.get_bone_global_pose(i)
	var now := (g.basis.orthonormalized() * _rest).normalized()
	var want := Quaternion.IDENTITY
	var left := Vector2.ZERO
	var near := is_instance_valid(mark) and man.global_position.distance_to(mark.global_position) < FAR
	if man.get("mount") == null and not _state(["DODGE"]) and not (man is Hero3D and not (man as Hero3D).is_on_floor()):
		var ahead := man.global_basis.z * -4.0
		var to := ahead
		if near:
			to = mark.global_position - man.global_position
			to.y = clampf(to.y, -1.5, 1.5) - 0.05
			if to.length() < 1.2:
				to = to.normalized() * 1.2
			if to.normalized().dot(-man.global_basis.z) < -0.2:       # behind him: he does not wring his neck
				to = ahead
		to.z += to.length() * SEEN
		var aim := (sk.global_basis.inverse() * to).normalized()
		if now.dot(aim) > -0.95:
			want = Quaternion(now, aim)
			if want.get_angle() > 0.001:
				want = Quaternion(want.get_axis(), minf(want.get_angle() * (0.45 if at_work else 0.9) * (1.0 if near else 0.6), TURN))
			var o := g.basis.orthonormalized().inverse() * (want.inverse() * aim)
			left = Vector2(atan2(-o.dot(_rest_inv * Vector3.LEFT), 1.0), atan2(o.dot(_rest_inv * Vector3.UP), 1.0))
	_turn = _turn.slerp(want, minf(1.0, delta * 9.0)).normalized()
	for part: Array in [["Neck1", 0.4], ["Head", 0.6]]:
		var n: int = _b[part[0]]
		if n < 0:
			continue
		var h := sk.get_bone_global_pose(n)
		h.basis = Basis(Quaternion.IDENTITY.slerp(_turn, part[1])) * h.basis
		sk.set_bone_global_pose(n, h)
	return left


## About the axes of his own body (x: forward and back, y: round, z: sideways); the
## model faces +Z in its skeleton.
func _bend(sk: Skeleton3D, bone: String, by: Vector3) -> void:
	var i: int = _b[bone]
	if i < 0 or by.length_squared() < 0.000001:
		return
	var g := sk.get_bone_global_pose(i)
	g.basis = Basis.from_euler(by) * g.basis
	sk.set_bone_global_pose(i, g)


func _face(delta: float, dead: bool, at_work: bool, ex: float, ey: float) -> void:
	if not _full:
		return
	var want := {"blink": 0.0, "frown": 0.12, "lift": 0.0, "open": 0.0, "snarl": 0.0, "round": 0.0}
	_blink -= delta
	if _blink < 0.0:
		want.blink = 1.0
		if _blink < -0.11:
			_blink = randf_range(1.6, 5.0)
	var low: bool = man.get("hp") != null and man.get("hp") < (man.max_hp if man is Foe3D else 100.0) * 0.3
	if dead:
		want.blink = 1.0
		want.open = 0.22
		want.frown = 0.0
	elif _state(["HURT", "STAGGER"]):
		want.frown = 0.9
		want.blink = maxf(want.blink, 0.45)
		want.snarl = 0.7
		want.open = 0.3
	elif at_work or _state(["TELEGRAPH"]):
		want.frown = 1.0
		want.snarl = 0.8
		want.open = 0.16
	elif _state(["BLOCK", "GUARD"]):
		want.frown = 0.9
		want.snarl = 0.25
	elif is_instance_valid(mark):
		want.frown = 0.5
	if not dead and _wind > 0.55 or low and not dead:
		want.open = maxf(want.open, 0.12 + 0.08 * sin(_t * 4.0))
	if speaking() and not dead:
		var i := int(_said_t * 25.0)
		_said_t += delta
		var k := (said[i] - 48) / 9.0
		want.open = maxf(want.open * 0.4, k * OPEN)
		want.round = clampf(sin(_t * 9.0) * 0.5, 0.0, 0.5) * k
		want.snarl *= 0.4
		want.lift = 0.35 * k
	want.look_x = clampf(ex / EYES, -1.0, 1.0)
	want.look_y = clampf(-ey / EYES, -0.7, 0.7)
	for s: String in want:
		if not _at.has(s):
			_at[s] = [0.0, -1.0]
		var a: Array = _at[s]
		var pace := 30.0 if s == "blink" else (22.0 if s in ["open", "round"] else 11.0)
		a[0] = lerpf(a[0], want[s], minf(1.0, delta * pace))
		if absf(a[0] - a[1]) < 0.015:
			continue
		a[1] = a[0]
		for mi in (_eyes if s.begins_with("look") else _skin):
			if is_instance_valid(mi):
				var n := mi.find_blend_shape_by_name(s)
				if n >= 0:
					mi.set_blend_shape_value(n, a[0])
