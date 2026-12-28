class_name HorseGait
extends SkeletonModifier3D
## How a horse goes: a hoof that is down stays on its spot of ground until it is
## lifted. The clips give the body, the flight of the hooves and their order; here
## the length and the beat of the stride are fitted to the speed, and the legs are
## bent to reach. Walk in four beats, trot in two (made here: there is no clip for
## it), canter and gallop in four, one running into the other.
## For Chetak, the riders and the ponies: they stand on the same bones.

signal trod(at: Vector3, front: bool)

const LEGS := ["HL", "FL", "HR", "FR"]
const BONES := {
	"HL": ["BackLeg.L", "BackUpperLeg.L", "BackLowerLeg.L", "FFB.L", "IKBackLeg.L"], "HR": ["BackLeg.R", "BackUpperLeg.R", "BackLowerLeg.R", "FFB.R", "IKBackLeg.R"],
	"FL": ["", "FrontUpperLeg.L", "FrontLowerLeg.L", "FF.L", "IKFrontLeg.L"], "FR": ["", "FrontUpperLeg.R", "FrontLowerLeg.R", "FF.R", "IKFrontLeg.R"],
}
## Where in the clip each hoof comes down, and for how much of it it stays down.
const WALK := {"HL": [0.27, 0.42], "FL": [0.50, 0.41], "HR": [0.77, 0.43], "FR": [0.0, 0.42]}
const GALLOP := {"HL": [0.583, 0.22], "FL": [0.0, 0.14], "HR": [0.45, 0.20], "FR": [0.84, 0.16]}
const TROT_AT := {"HL": 0.27, "FR": 0.27, "HR": 0.77, "FL": 0.77}
## The bones lie on their back: his front is their -Y, up is their Z. So "along" is -y.
const FORE := Vector3(0, -1, 0)
const N := 48                      ## pictures of each clip that are kept

const TROT_FROM := 2.35            ## m/s
const GALLOP_FROM := 5.7

static var _paths := {}            ## clip -> leg -> N times [the hoof, its turn against the shin]

var speed := 0.0
var phase := 0.0
var weight := 0.0                  ## 0: the clip alone; 1: the hooves hold the ground
var _on := false
var _anim: AnimationPlayer
var _b := {}
var _trot := 0.0
var _gallop := 0.0
var _down := {}
var _drop := 0.0                   ## how far the body is let down so that the legs reach
var _need := 0.0
var _unit := 1.0                   ## metres in one unit of the skeleton's own root


static func onto(model: Node3D) -> HorseGait:
	var g := HorseGait.new()
	g.name = "Gait"
	g._anim = model.find_child("AnimationPlayer", true, false)
	(model.find_child("Skeleton3D", true, false) as Skeleton3D).add_child(g)
	return g


func _ready() -> void:
	var sk := get_skeleton()
	for l in LEGS:
		_b[l] = BONES[l].map(func(n): return sk.find_bone(n) if n != "" else -1)
		_down[l] = false
	_b.body = sk.find_bone("Body")
	if _paths.is_empty():
		for c in ["walk", "gallop"]:
			_paths[c] = _learn(sk, _anim.get_animation(c))


## The way of the four hooves through a clip, read from its tracks.
func _learn(sk: Skeleton3D, a: Animation) -> Dictionary:
	var tracks := {}
	for i in a.get_track_count():
		var bone := String(a.track_get_path(i).get_concatenated_subnames())
		if a.track_get_type(i) in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D]:
			tracks["%s %d" % [bone, a.track_get_type(i)]] = i
	var out := {}
	for l in LEGS:
		out[l] = []
		for k in N:
			var t := a.length * k / N
			var hoof := _at(sk, a, tracks, _b[l][3], t)
			var shin := _at(sk, a, tracks, _b[l][2], t)
			out[l].append([hoof, (shin.basis.orthonormalized().inverse() * hoof.basis.orthonormalized()).get_rotation_quaternion()])
	return out


## A bone in the skeleton's space at one moment of a clip.
static func _at(sk: Skeleton3D, a: Animation, tracks: Dictionary, bone: int, t: float) -> Transform3D:
	var x := Transform3D()
	while bone >= 0:
		var y := sk.get_bone_rest(bone)
		var p: int = tracks.get("%s %d" % [sk.get_bone_name(bone), Animation.TYPE_POSITION_3D], -1)
		var r: int = tracks.get("%s %d" % [sk.get_bone_name(bone), Animation.TYPE_ROTATION_3D], -1)
		if p >= 0:
			y.origin = a.position_track_interpolate(p, t) * sk.motion_scale
		if r >= 0:
			y.basis = Basis(a.rotation_track_interpolate(r, t)).scaled(y.basis.get_scale())
		x = y * x
		bone = sk.get_bone_parent(bone)
	return x


func _path(clip: String, l: String, at: float) -> Transform3D:
	var f := fposmod(at, 1.0) * N
	var i := int(f) % N
	var list: Array = _paths[clip][l]
	return (list[i][0] as Transform3D).interpolate_with(list[(i + 1) % N][0], f - floorf(f))


## How the hoof hangs from the shin there.
func _hang(clip: String, l: String, at: float) -> Quaternion:
	var f := fposmod(at, 1.0) * N
	var i := int(f) % N
	var list: Array = _paths[clip][l]
	return (list[i][1] as Quaternion).slerp(list[(i + 1) % N][1], f - floorf(f))


## One stride at this speed, in metres (for a horse of Chetak's size).
static func stride(v: float) -> float:
	v = absf(v)
	if v < TROT_FROM:
		return 0.80 + 0.33 * v
	if v < GALLOP_FROM:
		return lerpf(1.75, 2.60, (v - TROT_FROM) / (GALLOP_FROM - TROT_FROM))
	return minf(6.2, 1.55 + 0.41 * v)


## How much of the stride a hoof stays down.
static func duty(v: float) -> float:
	v = absf(v)
	if v < TROT_FROM:
		return lerpf(0.58, 0.48, v / TROT_FROM)
	if v < GALLOP_FROM:
		return lerpf(0.40, 0.30, (v - TROT_FROM) / (GALLOP_FROM - TROT_FROM))
	return clampf(0.80 / stride(v), 0.13, 0.22)


func gait_now() -> String:
	return "stand" if not _on or absf(speed) < 0.25 else "gallop" if _gallop > 0.5 else "trot" if _trot > 0.5 else "walk"


## Leaves the horse to whatever clip is playing (a jump, rearing, a stumble).
func rest(delta: float) -> void:
	_on = false
	weight = move_toward(weight, 0.0, delta / 0.12)
	for l in LEGS:
		_down[l] = false


## Once for every step of the world, when he goes on his own four feet. Negative: backwards.
func step(delta: float, v: float) -> void:
	_on = true
	speed = v
	var fast := absf(v)
	var going := fast > 0.25
	weight = move_toward(weight, 1.0 if going else 0.0, delta / (0.16 if going else 0.30))
	var over := 0.35 if _gallop > 0.5 else 0.0
	_gallop = move_toward(_gallop, 1.0 if fast > GALLOP_FROM - over else 0.0, delta / 0.22)
	_trot = move_toward(_trot, 1.0 if fast > TROT_FROM - (0.25 if _trot > 0.5 else 0.0) and fast <= GALLOP_FROM + 0.4 else 0.0, delta / 0.22)
	var clip := "idle"
	if going:
		clip = "gallop" if _gallop > 0.5 else "walk"
	var size := get_skeleton().global_transform.basis.get_scale().x / 48.0
	if not is_finite(size) or size <= 0.0:
		size = 1.0
	var beat := v / (stride(v / size) * size)      # strides a second
	if going:
		phase = fposmod(phase + beat * delta, 1.0)
	if _anim.current_animation != clip:
		_anim.play(clip, 0.25)
		if going:
			_anim.seek(phase * _anim.current_animation_length)
	if going:
		var whole := _anim.current_animation_length
		_anim.speed_scale = beat * whole
		var off := fposmod(phase - _anim.current_animation_position / whole + 0.5, 1.0) - 0.5
		if absf(off) > 0.03:
			_anim.seek(phase * whole)
		_listen(v)
	else:
		_anim.speed_scale = 1.0


## Where in its own round a leg is: 0 as it comes down.
func _turn(l: String) -> float:
	var a := fposmod(phase - float(WALK[l][0]), 1.0)
	if _trot > 0.5:
		a = fposmod(phase - TROT_AT[l], 1.0)
	if _gallop > 0.5:
		a = fposmod(phase - float(GALLOP[l][0]), 1.0)
	return a


func _listen(v: float) -> void:
	var d := duty(v)
	for l: String in LEGS:
		var on := _turn(l) < d
		if on and not _down[l] and weight > 0.5:
			var sk := get_skeleton()
			trod.emit(sk.global_transform * sk.get_bone_global_pose(_b[l][3]).origin, l[0] == "F")
		_down[l] = on


## Where the clip's own hoof belongs, with our stride laid under it.
func _hoof(clip: String, l: String, turn: float, d: float, reach: float) -> Array:
	var c: Array = (WALK if clip == "walk" else GALLOP)[l]
	var at := turn / d * float(c[1]) if turn < d else float(c[1]) + (turn - d) / (1.0 - d) * (1.0 - float(c[1]))
	var x := _path(clip, l, float(c[0]) + at)
	var from := -_path(clip, l, float(c[0])).origin.y
	var to := -_path(clip, l, float(c[0]) + float(c[1])).origin.y
	var mid := (from + to) * 0.5
	if turn < d:
		x.origin.y = -(mid + reach * (0.5 - turn / d))
	else:
		var s := (turn - d) / (1.0 - d)
		x.origin.y -= lerpf(mid - reach * 0.5 - to, mid + reach * 0.5 - from, smoothstep(0.0, 1.0, s))
	# on the ground it lies as the ground does, in the air it hangs from the leg
	var flat := 1.0 - smoothstep(0.72, 1.0, turn / d) if turn < d else smoothstep(0.86, 1.0, (turn - d) / (1.0 - d))
	return [x, _hang(clip, l, float(c[0]) + at), flat]


static func _mix(a: Array, b: Array, k: float) -> Array:
	return [(a[0] as Transform3D).interpolate_with(b[0], k), (a[1] as Quaternion).slerp(b[1], k), lerpf(a[2], b[2], k)]


func _process_modification_with_delta(delta: float) -> void:
	if not is_inside_tree() or weight <= 0.0 or not _b.has("body") or _paths.is_empty():
		return
	var sk := get_skeleton()
	var one := 1.0 / maxf(0.0001, sk.global_transform.basis.get_scale().x)     # a metre, as the bones count
	var v := speed
	var size := 1.0 / (one * 48.0)
	var d := duty(v / size)
	var reach := stride(v / size) * size * d * one
	var hooves := {}
	for l: String in LEGS:
		var x := _hoof("walk", l, fposmod(phase - float(WALK[l][0]), 1.0), d, reach)
		if _trot > 0.0:
			x = _mix(x, _hoof("walk", l, fposmod(phase - TROT_AT[l], 1.0), d, reach), _trot)
		if _gallop > 0.0:
			x = _mix(x, _hoof("gallop", l, fposmod(phase - float(GALLOP[l][0]), 1.0), d, reach), _gallop)
		hooves[l] = [sk.get_bone_global_pose(_b[l][3]).interpolate_with(x[0], weight), x[1], x[2]]
	# the body: down far enough for the fore legs, and up and down with the trot
	var need := 0.0
	for l in ["FL", "FR"]:
		if _down[l]:
			var g := sk.get_bone_global_pose(_b[l][1]).origin
			var low := sk.get_bone_global_pose(_b[l][2]).origin
			var a := g.distance_to(low)
			var b := low.distance_to(sk.get_bone_global_pose(_b[l][3]).origin)
			var h: Vector3 = hooves[l][0].origin
			var most := a + b * 0.99
			var side := maxf(0.0, absf(h.y - g.y) - 0.10 * one)
			need = maxf(need, g.z - h.z - sqrt(maxf(0.0, most * most - side * side)))
	_need = lerpf(_need, clampf(need, 0.0, 0.035 * one), minf(1.0, 14.0 * delta))
	var hop := sin((phase - 0.05) * TAU * 2.0) * 0.028 * one * _trot * (1.0 - _gallop)
	var body := sk.get_bone_global_pose(_b.body)
	body.origin.z += (hop - _need) * weight
	sk.set_bone_global_pose(_b.body, body)
	for l: String in LEGS:
		_leg(sk, l, hooves[l][0], hooves[l][1], hooves[l][2], one)


## Bends a leg to its hoof: the knee gives to the front, the hock to the back.
func _leg(sk: Skeleton3D, l: String, hoof: Transform3D, hang: Quaternion, flat: float, one: float) -> void:
	var ids: Array = _b[l]
	var front := l[0] == "F"
	var was := sk.get_bone_global_pose(ids[3]).origin
	if front:                                      # the shoulder glides with the leg
		var g := sk.get_bone_global_pose(ids[1])
		g.origin.y += clampf((hoof.origin.y - g.origin.y) * 0.24, -0.10 * one, 0.10 * one) * weight
		sk.set_bone_global_pose(ids[1], g)
	else:                                          # and half of a hind leg's swing comes from the hip
		var g := sk.get_bone_global_pose(ids[0])
		var q := Quaternion((was - g.origin).normalized(), (hoof.origin - g.origin).normalized())
		g.basis = Basis(Quaternion.IDENTITY.slerp(q, 0.55)) * g.basis
		sk.set_bone_global_pose(ids[0], g)
	var up := sk.get_bone_global_pose(ids[1])
	var lo := sk.get_bone_global_pose(ids[2])
	var end := lo * (sk.get_bone_global_rest(ids[2]).affine_inverse() * sk.get_bone_global_rest(ids[3]).origin)
	var a := up.origin.distance_to(lo.origin)
	var b := lo.origin.distance_to(end)
	var way := hoof.origin - up.origin
	var far := clampf(way.length(), absf(a - b) * 1.02, (a + b) * 0.998)
	if way.length() > far:                         # further than he can reach: the hoof gives way, not the leg
		hoof.origin = up.origin + way.normalized() * far
	way = way.normalized()
	var pole := FORE if front else -FORE
	pole = (pole - way * pole.dot(way)).normalized()
	var along := (a * a - b * b + far * far) / (2.0 * far)
	var knee := up.origin + way * along + pole * sqrt(maxf(0.0, a * a - along * along))
	up.basis = Basis(Quaternion((lo.origin - up.origin).normalized(), (knee - up.origin).normalized())) * up.basis
	var turn := Basis(Quaternion((end - lo.origin).normalized(), (hoof.origin - knee).normalized()))
	sk.set_bone_global_pose(ids[1], up)
	lo.basis = turn * lo.basis
	lo.origin = knee
	sk.set_bone_global_pose(ids[2], lo)
	var size := hoof.basis.get_scale()
	var hung := lo.basis.orthonormalized().get_rotation_quaternion() * hang
	hoof.basis = Basis(hoof.basis.orthonormalized().get_rotation_quaternion().slerp(hung, weight * (1.0 - flat))).scaled(size)
	sk.set_bone_global_pose(ids[4], hoof * sk.get_bone_pose(ids[3]).affine_inverse())      # its own root, and the hoof with it
