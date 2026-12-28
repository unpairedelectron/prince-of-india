class_name BowHold
extends SkeletonModifier3D
## Puts the bow in an archer's left hand, whatever the rest of him is doing,
## and draws it: he turns side-on, the bow arm goes out toward the mark, the
## other hand takes the string back to his cheek with an arrow on it.
## The animation clips are sword clips; only the arms, hips and spine change.

const REST := Vector3(-0.02, 0.03, 0)   ## the arrow lies here, over his fist
const REACH := 0.96          ## how straight the bow arm gets

var draw := 0.0              ## 0: carried at his side, 1: string at the cheek
var pitch := 0.06            ## up or down toward the mark, in radians
var aside := false            ## he needs his left arm: the bow is in the other hand meanwhile
var over_head := 0.0        ## up at the sky: his face goes with it
var bow: Node3D
var _goal := 0.0
var _rate := 3.0
var _arrow: Node3D
var _line: Array[MeshInstance3D] = []
var _b := {}
var _limbs: Array[ShaderMaterial] = []
var _bent := 0.0             ## how far the limbs are drawn
var _bent_v := 0.0
var _hum := 0.0              ## the string sings after the shot
var _kick := 0.0             ## and the bow jumps forward in his fist
var _held_t := 0.0


static func give(model: Node) -> BowHold:
	var sk := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null or sk.find_bone("LeftHand") < 0 or sk.find_bone("LeftFingerBase") < 0:
		return null
	var h := BowHold.new()
	h.name = "BowHold"
	sk.add_child(h)
	return h


func _ready() -> void:
	var sk := get_skeleton()
	for n in ["Hips", "LowerBack", "Spine1", "Neck", "Head", "LeftArm", "LeftForeArm", "LeftHand", "LeftFingerBase", "LeftHandFinger1",
			"RightArm", "RightForeArm", "RightHand", "RightFingerBase", "RightHandFinger1"]:
		_b[n] = sk.find_bone(n)
	bow = Foe3D.make_bow()
	for i in (bow as MeshInstance3D).mesh.get_surface_count():
		var m := (bow as MeshInstance3D).mesh.surface_get_material(i).duplicate() as ShaderMaterial
		(bow as MeshInstance3D).set_surface_override_material(i, m)
		_limbs.append(m)
	add_child(bow)
	for i in 2:
		var s := MeshInstance3D.new()
		s.mesh = Foe3D.bow_string()
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bow.add_child(s)
		_line.append(s)
	_string(Vector3(0, 0, Foe3D.STRING_Z))
	_arrow = Projectile3D.arrow_model()
	_arrow.visible = false
	add_child(_arrow)


## Bend it, over `seconds`.
func bend(seconds := 0.6, up := 0.06) -> void:
	pitch = clampf(up, -0.7, 0.7)
	_goal = 1.0
	_rate = 1.0 / maxf(0.05, seconds)


## The arrow is gone: the string is home at once, the arms come down after it.
func loose() -> void:
	if draw > 0.5 and _goal > 0.0:
		_hum = 1.0
		_kick = 1.0
	_goal = 0.0
	_rate = 2.6
	if _arrow:
		_arrow.visible = false
		_string(Vector3(0, 0, Foe3D.STRING_Z))


## The limbs follow the string while he draws; let go, they fly back past their
## rest and settle, and the string hums between them.
func _spring_home(delta: float) -> void:
	var want := smoothstep(0.35, 1.0, draw) if _goal > 0.0 else 0.0
	if _goal > 0.0:
		_bent = want
		_bent_v = 0.0
	else:
		var n := clampi(ceili(delta / 0.005), 1, 12)
		for i in n:
			_bent_v += (-_bent * 5200.0 - _bent_v * 34.0) * minf(delta, 0.06) / n
			_bent += _bent_v * minf(delta, 0.06) / n
	_held_t = _held_t + delta if draw >= 1.0 else 0.0
	_hum = move_toward(_hum, 0.0, 2.6 * delta)
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-9.0 * delta))
	for m in _limbs:
		m.set_shader_parameter("limb", clampf(_bent, -0.25, 1.1))
	if _goal <= 0.0:
		_string(Vector3(0, 0, Foe3D.STRING_Z + 0.105 * _bent * 0.6 + 0.030 * _hum * _hum * sin(_hum * 190.0)))


func bent() -> bool:
	return _goal > 0.0


func _process_modification_with_delta(delta: float) -> void:
	if not is_inside_tree():             # the chapter is being taken down: nobody left to ask
		return
	draw = move_toward(draw, _goal, _rate * delta)
	_spring_home(delta)
	var sk := get_skeleton()
	if sk == null or _b.is_empty() or _b.LeftHand < 0:
		return
	var up := smoothstep(0.0, 0.55, draw)          # first the bow comes up,
	var back := smoothstep(0.35, 1.0, draw)        # then the string goes back
	if up > 0.0:
		_turn(sk, _b.Hips, -0.55 * up)
		_turn(sk, _b.LowerBack, -0.25 * up)
		_turn(sk, _b.Spine1, -0.30 * up)
		_turn(sk, _b.Neck, 0.55 * up)
		_turn(sk, _b.Head, 0.45 * up)
		if over_head > 0.0:
			for n in ["Neck", "Head"]:
				var g := sk.get_bone_global_pose(_b[n])
				g.basis = Basis(Vector3.RIGHT, -0.30 * over_head * up) * g.basis
				sk.set_bone_global_pose(_b[n], g)
		var aim := Vector3(0, sin(pitch), cos(pitch))
		var ls := sk.get_bone_global_pose(_b.LeftArm).origin
		var arm := ls.distance_to(sk.get_bone_global_pose(_b.LeftForeArm).origin) + sk.get_bone_global_pose(_b.LeftForeArm).origin.distance_to(sk.get_bone_global_pose(_b.LeftHand).origin)
		# straight ahead of the cheek, as far as the arm goes: then the arrow points at the mark
		var from := _cheek(sk) - REST
		var off := from - ls
		var along := off.dot(aim)
		var out := from + aim * (sqrt(maxf(0.04, along * along - off.length_squared() + arm * arm * REACH * REACH)) - along)
		_reach(sk, _b.LeftArm, _b.LeftForeArm, _b.LeftHand, out, Vector3(0.5, -1.0, 0.0), up)
		var miss := _palm(sk, "Left") - from           # his palm, not his wrist, belongs on that line
		_reach(sk, _b.LeftArm, _b.LeftForeArm, _b.LeftHand, sk.get_bone_global_pose(_b.LeftHand).origin - (miss - aim * miss.dot(aim)), Vector3(0.5, -1.0, 0.0), up)
	if aside:
		var hand := _palm(sk, "Right")
		var along := (sk.get_bone_global_pose(_b.RightHand).origin - sk.get_bone_global_pose(_b.RightForeArm).origin).normalized()
		bow.transform = Transform3D(Basis(_frame(along, along.cross(Vector3.RIGHT))), hand)
		_close(sk, "Right", 1.0)
		_arrow.visible = false
		return
	var grip := _palm(sk, "Left")
	# carried, the stave lies across his fist; bent, it stands up toward the mark
	var fore := (sk.get_bone_global_pose(_b.LeftHand).origin - sk.get_bone_global_pose(_b.LeftForeArm).origin).normalized()
	var held := _frame(fore, fore.cross(Vector3.RIGHT))
	var aimed := _frame(Vector3(0, sin(pitch), cos(pitch)), Vector3(-0.16, 1, 0))
	# the string has thrown its arrow: the bow goes on after it, and its top tips forward
	var jump := _kick * up
	bow.transform = Transform3D(Basis(held.slerp(aimed, up)) * Basis(Vector3.RIGHT, -0.38 * jump), grip + Vector3(0, sin(pitch), cos(pitch)) * 0.05 * jump)
	_close(sk, "Left", 1.0)
	if _goal > 0.0 and up > 0.0:
		var home := bow.transform * Vector3(0, 0, Foe3D.STRING_Z)
		var nock := home.lerp(_cheek(sk), back)
		if draw >= 1.0:                            # held at full draw, even his arm trembles
			nock += Vector3(sin(_held_t * 47.0), sin(_held_t * 39.0 + 1.0), 0) * 0.0045 * smoothstep(0.4, 1.6, _held_t)
		_reach(sk, _b.RightArm, _b.RightForeArm, _b.RightHand, nock + (nock - grip).normalized() * 0.08, Vector3(-0.6, -0.12, -0.9), up)
		_close(sk, "Right", 0.8 * up)
		_string(bow.transform.affine_inverse() * nock)
		_arrow.visible = up > 0.5
		var way := (grip + REST - nock).normalized()
		_arrow.transform = Transform3D(Basis.looking_at(way, Vector3.UP), nock + way * 0.40)
	elif up > 0.0:
		var rest := sk.get_bone_global_pose(_b.RightHand).origin
		_reach(sk, _b.RightArm, _b.RightForeArm, _b.RightHand, rest.lerp(sk.get_bone_global_pose(_b.Head).origin + Vector3(-0.2, -0.05, -0.05), up), Vector3(-0.7, 0.1, -0.8), up)


func _cheek(sk: Skeleton3D) -> Vector3:
	return sk.get_bone_global_pose(_b.Head).origin + Vector3(-0.055, -0.045, 0.085)


func _palm(sk: Skeleton3D, side: String) -> Vector3:
	return sk.get_bone_global_pose(_b[side + "Hand"]).origin.lerp(sk.get_bone_global_pose(_b[side + "FingerBase"]).origin, 1.25)


## A bow's own axes: its back to the front (-z), its upper limb along `up`.
func _frame(front: Vector3, up: Vector3) -> Quaternion:
	var z := -front.normalized()
	var x := up.cross(z).normalized()
	return Basis(x, z.cross(x), z).get_rotation_quaternion()


func _turn(sk: Skeleton3D, bone: int, angle: float) -> void:
	if bone < 0:
		return
	var g := sk.get_bone_global_pose(bone)
	g.basis = Basis(Vector3.UP, angle) * g.basis
	sk.set_bone_global_pose(bone, g)


## Fingers round what he holds.
func _close(sk: Skeleton3D, side: String, k: float) -> void:
	for f in [["FingerBase", 0.9], ["HandFinger1", 1.3]]:
		var i: int = _b[side + f[0]]
		if i >= 0:
			sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion(Vector3.RIGHT, f[1] * k))


## Two bones and a target: shoulder and elbow turn until the hand is there.
static func _reach(sk: Skeleton3D, upper: int, lower: int, hand: int, to: Vector3, elbow: Vector3, k: float) -> void:
	var a := sk.get_bone_global_pose(upper)
	var b := sk.get_bone_global_pose(lower)
	var c := sk.get_bone_global_pose(hand)
	var goal := c.origin.lerp(to, k)
	var l1 := a.origin.distance_to(b.origin)
	var l2 := b.origin.distance_to(c.origin)
	var line := goal - a.origin
	var d := clampf(line.length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.999)
	var dir := line.normalized()
	var pole := (b.origin - a.origin).normalized().lerp(elbow.normalized(), k)
	pole = (pole - dir * pole.dot(dir))
	if pole.length() < 0.01:
		return
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var joint := a.origin + dir * along + pole.normalized() * sqrt(maxf(0.0, l1 * l1 - along * along))
	a.basis = Basis(Quaternion((b.origin - a.origin).normalized(), (joint - a.origin).normalized())) * a.basis
	sk.set_bone_global_pose(upper, a)
	b = sk.get_bone_global_pose(lower)
	c = sk.get_bone_global_pose(hand)
	b.basis = Basis(Quaternion((c.origin - b.origin).normalized(), (a.origin + dir * d - b.origin).normalized())) * b.basis
	sk.set_bone_global_pose(lower, b)


## The string runs from both tips to where it is held, in the bow's own space.
func _string(at: Vector3) -> void:
	for i in 2:
		var tip := Vector3(0, Foe3D.TIP.y * (1.0 if i == 0 else -1.0) * (1.0 - 0.115 * _bent), Foe3D.TIP.z + 0.105 * _bent)
		var l := tip.distance_to(at)
		_line[i].transform = Transform3D(Basis(Quaternion(Vector3.UP, (tip - at) / l)) * Basis.from_scale(Vector3(1, l, 1)), (tip + at) / 2.0)
