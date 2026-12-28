class_name ElephantGait
extends SkeletonModifier3D
## How four tons walk. A foot that is down stays where it is on the ground until
## its turn comes; hind left, fore left, hind right, fore right, never more than
## two in the air. The legs are bent to reach their feet, whatever the ground
## does. Body, head, trunk, ears and cloth hang on springs: every footfall goes
## up through the shoulder, nods the head and swings the trunk after it.
## It can also go down: on its knees, then on its belly (`sink`).

signal trod(at: Vector3, front: bool)

const LEGS := ["HL", "FL", "HR", "FR"]
const TURN := {"HL": 0.0, "FL": 0.25, "HR": 0.5, "FR": 0.75}
const SOLE := 0.18                 ## from the ankle to the ground
const FORE_Z := 1.16
const HIND_Z := -1.24
const GIVE := 0.97                 ## how straight a leg gets

var e: Elephant
var feet := {}                     ## leg -> where it is, in the world
var knees := 0.0                   ## 0..1: down in front
var haunches := 0.0                ## and behind
var lean := 0.0                    ## to the far side, once it lies
var tired := 0.0                   ## 0..1: its head hangs, it drags its feet
var _from := {}
var _air := {}                     ## leg -> 0..1 on its way, -1 when it is down
var _free := {}                    ## leg -> it steps without the rhythm, to stand square again
var _phase := 0.0
var _late := {}                    ## leg -> how far on the beat was when it went up
var _was := Vector3.INF
var _v := 0.0
var _acc := 0.0
var _b := {}
var _home := {}                    ## leg -> hip, knee, ankle at rest
var _grade := Vector2.ZERO         ## how much higher the ground is under its shoulders, metres
var _fore := Vector2.ZERO          ## heave at the shoulders and its speed
var _hind := Vector2.ZERO
var _roll := Vector2.ZERO
var _sway := Vector2.ZERO
var _nod := Vector2.ZERO
var _ears := Vector2.ZERO
var _hem := Vector2.ZERO
var _trunk: Array[Vector2] = []
var _side: Array[Vector2] = []


static func onto(ele: Elephant) -> ElephantGait:
	var g := ElephantGait.new()
	g.name = "Gait"
	g.e = ele
	(ele._model.find_child("Skeleton3D", true, false) as Skeleton3D).add_child(g)
	return g


func _ready() -> void:
	var sk := get_skeleton()
	for i in sk.get_bone_count():
		_b[sk.get_bone_name(i)] = i
	for l in LEGS:
		_home[l] = [sk.get_bone_global_rest(_b[l + "up"]).origin, sk.get_bone_global_rest(_b[l + "lo"]).origin, sk.get_bone_global_rest(_b[l + "ft"]).origin]
		_air[l] = -1.0
		_free[l] = false
	for i in 7:
		_trunk.append(Vector2.ZERO)
		_side.append(Vector2.ZERO)


## A spring: x is where it is, y how fast it goes.
static func _spring(s: Vector2, to: float, stiff: float, damp: float, dt: float) -> Vector2:
	s.y += ((to - s.x) * stiff - s.y * damp) * dt
	s.x += s.y * dt
	return s


## Where a foot belongs when it stands square.
func _spot(l: String) -> Vector3:
	var at: Vector3 = _home[l][2]
	var h := e.heading()
	var p := Vector3(e.x, 0, e.z) + h * at.z + Vector3(h.z, 0, -h.x) * at.x
	p.y = e.level.ground_at(p.x, p.z)
	return p


func square() -> void:
	for l in LEGS:
		feet[l] = _spot(l)
		_air[l] = -1.0
		_free[l] = false


## A blow or a fright goes through all of it.
func jolt(k: float) -> void:
	_nod.y -= 2.4 * k
	_ears.y += 9.0 * k
	_roll.y += 0.5 * k * (1.0 if randf() < 0.5 else -1.0)
	_fore.y += 0.5 * k
	_trunk[0].y += 3.0 * k


## Once for every step of the world, after the animal has been moved.
func tick(dt: float) -> void:
	var here := Vector3(e.x, 0, e.z)
	if feet.is_empty() or here.distance_to(_was) > 1.5:
		square()
		_was = here
		_v = 0.0
	var v := (here - _was).dot(e.heading()) / dt
	_was = here
	_acc = lerpf(_acc, clampf((v - _v) / dt, -12.0, 12.0), minf(1.0, 8.0 * dt))
	_v = lerpf(_v, v, minf(1.0, 14.0 * dt))
	var fast := clampf((absf(_v) - 2.6) / 5.0, 0.0, 1.0)
	var stride := 1.12 + 0.36 * absf(_v)
	var duty := lerpf(0.70, 0.52, fast)
	var going := absf(_v) > 0.15 and knees < 0.05
	if going:
		_phase = fmod(_phase + absf(_v) * dt / stride, 1.0)
	var up := 0
	var heavy_side := 0.0
	for l: String in LEGS:
		var u := fposmod(_phase - TURN[l], 1.0)
		var spot := _spot(l)
		if going and not _free[l]:
			var way := e.heading() * signf(_v)
			var s := (u - duty) / (1.0 - duty)
			if u >= duty and _air[l] < 0.0:       # it goes up only when two others and more carry
				if _aloft() > 1:
					continue
				_from[l] = feet[l]
				_late[l] = s
				if s > 0.45:                      # too late for this beat: a short step of its own
					_free[l] = true
					_air[l] = 0.0
					up += 1
					heavy_side -= 1.0 if l[1] == "L" else -1.0
					continue
			if u >= duty:
				s = clampf((s - _late[l]) / (1.0 - _late[l]), 0.0, 1.0)
				_air[l] = s
				_swing(l, spot + way * (stride * duty * 0.5 + (1.0 - s) * (1.0 - duty) * stride), s, lerpf(0.24, 0.36, fast) * (1.0 - 0.4 * tired))
			elif _air[l] >= 0.0:
				_down(l)
		elif _air[l] >= 0.0:                      # it has stopped: this one still comes down
			_free[l] = true
			_air[l] += dt / 0.42
			_swing(l, spot + e.heading() * _v * 0.2, minf(1.0, _air[l]), 0.16)
			if _air[l] >= 1.0:
				_down(l)
		elif not going and knees < 0.05 and up == 0 and _flat(feet[l], spot) > 0.24 and not LEGS.any(func(o): return _air[o] >= 0.0):
			_from[l] = feet[l]
			_air[l] = 0.0
			_free[l] = true
		if _air[l] >= 0.0:
			up += 1
			heavy_side -= 1.0 if l[1] == "L" else -1.0
		elif knees < 0.05 and not going and _flat(feet[l], spot) > 0.9:       # pushed about by a scene
			feet[l] = spot
	# --- what the springs carry
	var ahead := e.heading()
	var rise := e.level.ground_at(e.x + ahead.x * FORE_Z, e.z + ahead.z * FORE_Z) - e.level.ground_at(e.x + ahead.x * HIND_Z, e.z + ahead.z * HIND_Z)
	_grade = _spring(_grade, clampf(rise, -0.9, 0.9) * 0.75, 30.0, 10.0, dt)
	_fore = _spring(_fore, -0.035 * minf(1.0, absf(_v)) - 0.03 * fast, 90.0, 9.0, dt)
	_hind = _spring(_hind, -0.030 * minf(1.0, absf(_v)) - 0.02 * fast, 90.0, 9.0, dt)
	_sway = _spring(_sway, heavy_side * 0.045 * (1.0 - fast * 0.5), 26.0, 7.0, dt)
	_roll = _spring(_roll, -heavy_side * 0.030, 30.0, 7.0, dt)
	_nod = _spring(_nod, 0.16 * tired + clampf(_acc * 0.012, -0.1, 0.1) + 0.02 * minf(1.0, absf(_v)), 42.0, 6.0, dt)
	_ears = _spring(_ears, 0.10 * fast, 38.0, 4.5, dt)
	_hem = _spring(_hem, -_roll.x * 1.5 - _sway.y * 0.35, 30.0, 3.6, dt)
	for i in 7:                                   # each joint swings after the one above it
		var lead := _nod.x * 1.3 - clampf(_acc, -6.0, 6.0) * 0.012 if i == 0 else _trunk[i - 1].x
		var over := -_sway.y * 0.6 - _roll.x * 1.2 if i == 0 else _side[i - 1].x
		_trunk[i] = _spring(_trunk[i], lead * 1.04, 60.0, 9.0, dt)
		_side[i] = _spring(_side[i], over * 1.08, 50.0, 8.0, dt)


## How many feet are off the ground.
func _aloft() -> int:
	return LEGS.reduce(func(n, l): return n + (1 if _air[l] >= 0.0 else 0), 0)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _swing(l: String, to: Vector3, s: float, high: float) -> void:
	var a: Vector3 = _from[l]
	var k := s * s * (3.0 - 2.0 * s)
	var p := a.lerp(to, k)
	p.y = lerpf(a.y, e.level.ground_at(p.x, p.z), minf(1.0, s * 3.0)) + high * pow(sin(PI * pow(s, 0.85)), 1.2)
	feet[l] = p


func _down(l: String) -> void:
	_air[l] = -1.0
	_free[l] = false
	var p: Vector3 = feet[l]
	p.y = e.level.ground_at(p.x, p.z)
	feet[l] = p
	var k := clampf(absf(_v) / 2.6, 0.25, 1.8)
	if l[0] == "F":
		_fore.y -= 0.34 * k
		_nod.y += 0.42 * k
		_ears.y += 0.9 * k
	else:
		_hind.y -= 0.28 * k
	trod.emit(p, l[0] == "F")


# ------------------------------------------------------------------ the bones

func _process_modification_with_delta(_dt: float) -> void:
	if not is_inside_tree():             # the chapter is being taken down: nobody left to ask
		return
	var sk := get_skeleton()
	if sk == null or feet.is_empty() or not _b.has("FLup"):
		return
	var f := _fore.x - 0.84 * knees + _grade.x * 0.5             # its back goes with the hill
	var h := _hind.x - 0.82 * haunches - _grade.x * 0.5
	var tilt := -atan2(f - h, FORE_Z - HIND_Z)
	var pivot := sk.get_bone_global_rest(_b.body).origin
	var mid := Vector3(pivot.x, pivot.y, (FORE_Z + HIND_Z) * 0.5)
	var move := Transform3D(Basis(Vector3.BACK, _roll.x + lean) * Basis(Vector3.RIGHT, tilt), Vector3.ZERO)
	move.origin = mid - move.basis * mid + Vector3(_sway.x - lean * 1.1, (f + h) * 0.5, 0)
	var body := sk.get_bone_global_pose(_b.body)
	sk.set_bone_global_pose(_b.body, move * body)
	var hang := sk.get_bone_global_pose(_b.body) * sk.get_bone_global_rest(_b.body).affine_inverse()
	_rock("head", _nod.x - tilt * 0.6 - 0.04 * knees, 0.0)
	for i in 7:
		var lie: float = knees * [0.42, 0.34, 0.24, 0.10, -0.10, -0.24, -0.20][i]      # on the ground it lies out before him
		_rock("trunk%d" % (i + 1), (_trunk[i].x * 0.5 if i else _trunk[0].x) * 0.5 - lie, _side[i].x * 0.35)
	_ear("earL", -_ears.x)
	_ear("earR", _ears.x)
	for n in ["hemL", "hemR"]:
		var out := 1.0 if n == "hemL" else -1.0      # it swings away from the flank, never into it
		var a := out * clampf(0.05 * minf(1.0, absf(_v)) + 0.09 * maxf(knees, haunches) + out * _hem.x, 0.0, 0.26)
		sk.set_bone_pose_rotation(_b[n], sk.get_bone_pose_rotation(_b[n]) * _about(sk, _b[n], Vector3.BACK, a))
	var back := sk.global_transform.affine_inverse()
	for l: String in LEGS:
		_leg(sk, l, hang, back * (feet[l] as Vector3))


## The same turn, said in the bone's own axes.
func _about(sk: Skeleton3D, bone: int, axis: Vector3, a: float) -> Quaternion:
	var r := sk.get_bone_global_rest(bone).basis.orthonormalized()
	return Quaternion((r.inverse() * axis).normalized(), a)


func _rock(n: String, down: float, across: float) -> void:
	var sk := get_skeleton()
	var i: int = _b[n]
	sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * _about(sk, i, Vector3.RIGHT, down) * _about(sk, i, Vector3.BACK, across))


func _ear(n: String, a: float) -> void:
	var sk := get_skeleton()
	var i: int = _b[n]
	sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * _about(sk, i, Vector3.UP, clampf(a, -0.7, 0.7)))


## Hip, knee and foot. An elephant's joints both give way to the front.
func _leg(sk: Skeleton3D, l: String, hang: Transform3D, on: Vector3) -> void:
	var rest: Array = _home[l]
	var front := l[0] == "F"
	var down := knees if front else haunches
	var hip: Vector3 = hang * (rest[0] as Vector3)
	var ankle := on + Vector3(0, SOLE, 0)
	var off := ankle.z - (rest[2] as Vector3).z
	hip.z += clampf(off * 0.30, -0.34, 0.34) * (1.0 - down)        # the shoulder blade glides with it
	if down > 0.0:                                 # folded under him
		ankle = ankle.lerp(Vector3(hip.x * 1.05, on.y + 0.16, hip.z - (0.44 if front else 0.10)), smoothstep(0.0, 1.0, down))
	var a := (rest[1] as Vector3).distance_to(rest[0])
	var b := (rest[2] as Vector3).distance_to(rest[1])
	var most := (a + b) * GIVE
	var flat := Vector2(ankle.x - hip.x, ankle.z - hip.z).length()
	if flat > most * 0.9:                          # further than it can reach: it is dragged
		ankle.z = hip.z + signf(ankle.z - hip.z) * most * 0.9
		flat = most * 0.9
	hip.y = minf(hip.y, ankle.y + sqrt(maxf(0.01, most * most - flat * flat)))
	var way := ankle - hip
	var d := clampf(way.length(), absf(a - b) + 0.05, a + b - 0.002)
	way = way.normalized()
	var pole := Vector3(0, 0, 1)
	pole = (pole - way * pole.dot(way)).normalized()
	var along := (a * a - b * b + d * d) / (2.0 * d)
	var knee := hip + way * along + pole * sqrt(maxf(0.0, a * a - along * along))
	_lay(sk, _b[l + "up"], hip, (rest[1] as Vector3) - rest[0], knee - hip)
	_lay(sk, _b[l + "lo"], knee, (rest[2] as Vector3) - rest[1], ankle - knee)
	# the foot: flat while it carries, the toes last on the ground, hanging in the air
	var toe := 0.0
	var s: float = _air[l]
	if s >= 0.0:
		toe = (0.75 if front else 0.5) * sin(PI * minf(1.0, s * 1.15)) * (1.0 if s < 0.87 else 0.0) + 0.25 * maxf(0.0, 1.0 - s * 5.0)
	else:
		toe = clampf((-off - 0.45) * 0.7, 0.0, 0.25)
	toe = lerpf(toe, 1.35 if front else 0.3, down)
	var g := sk.get_bone_global_rest(_b[l + "ft"])
	g.basis = Basis(Vector3.RIGHT, toe) * g.basis
	g.origin = ankle
	sk.set_bone_global_pose(_b[l + "ft"], g)


func _lay(sk: Skeleton3D, bone: int, at: Vector3, was: Vector3, now: Vector3) -> void:
	var g := sk.get_bone_global_rest(bone)
	g.basis = Basis(Quaternion(was.normalized(), now.normalized())) * g.basis
	g.origin = at
	sk.set_bone_global_pose(bone, g)


# ------------------------------------------------------------------ down, and up again

## It gives way in front, then behind, and lies there.
func sink() -> void:
	jolt(1.4)
	var tw := create_tween()
	tw.tween_property(self, "knees", 1.0, 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): _thump(FORE_Z + 0.5, 1.0))
	tw.tween_interval(0.16)
	tw.tween_property(self, "haunches", 1.0, 0.70).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): _thump(HIND_Z, 0.8))
	tw.tween_property(self, "lean", -0.16, 0.8).set_trans(Tween.TRANS_SINE)


func _thump(z: float, k: float) -> void:
	_fore.y -= 0.7 * k
	_hind.y -= 0.5 * k
	_nod.y += 0.8 * k
	_ears.y += 6.0 * k
	var at := e.global_position + e.heading() * z
	at.y = e.level.ground_at(at.x, at.z) + 0.1
	for i in 4:
		Combat3D.dust(at + Vector3(randf_range(-0.9, 0.9), 0, randf_range(-0.6, 1.0)), 2.6 * k)
	Audio.sfx("fall", 0.04, 3.0 * k, 0.55)
	Audio.sfx("elephant_step", 0.03, 3.0, 0.7)
	Combat3D.rumble(10.0 * k, 140)


func rise() -> void:
	knees = 0.0
	haunches = 0.0
	lean = 0.0
	square()
