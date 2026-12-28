class_name HandTorch
extends SkeletonModifier3D
## A torch in a man's left hand: a stick with a burning head. After the clip has
## posed him the arm carries it, the fingers close round it, and the stick goes
## where the hand is. The other arm keeps its clip, sword and all.

const LONG := 0.62               ## from the middle of his fist to the fire
const STICK := 0.86
const CARRIED := Vector3(0.24, -0.02, 0.40)      ## his hand from his shoulder: out, up, ahead
const HELD_OUT := Vector3(0.42, 0.26, 0.34)      ## towards what he sets alight

var torch: Node3D                ## the stick; -y is its foot
var fire: Node3D
var out := 0.0                   ## 0..1: held out to the side, to set something alight
var gap := 0.0                   ## his palm from the stick, for tests
var _b := {}
var _t := randf() * 9.0
var _out := 0.0

static var _stick: ArrayMesh


static func give(model: Node, size := 0.5, glow := 2.6) -> HandTorch:
	var sk := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null or sk.find_bone("LeftHand") < 0 or sk.find_bone("LeftFingerBase") < 0:
		return null
	var h := HandTorch.new()
	h.name = "HandTorch"
	for n in ["Hips", "LeftArm", "LeftForeArm", "LeftHand", "LeftFingerBase", "LeftHandFinger1"]:
		h._b[n] = sk.find_bone(n)
	h.torch = Node3D.new()
	h.add_child(h.torch)
	var mi := MeshInstance3D.new()
	mi.mesh = _model()
	mi.material_override = FortKit.material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.torch.add_child(mi)
	h.fire = FortKit.flame(size)
	h.fire.position.y = LONG - 0.04
	h.torch.add_child(h.fire)
	var g := Kumbhalgarh._glow(glow, Color(1.0, 0.42, 0.12), 0.34)
	g.position.y = LONG + 0.18
	h.torch.add_child(g)
	sk.add_child(h)
	return h


## Where it burns.
func tip() -> Vector3:
	return torch.global_transform * Vector3(0, LONG, 0)


func _process_modification_with_delta(delta: float) -> void:
	if not is_inside_tree():
		return
	var sk := get_skeleton()
	if sk == null:
		return
	_t += delta
	_out = move_toward(_out, out, 5.0 * delta)
	var k := smoothstep(0.0, 1.0, _out)
	var shoulder := sk.get_bone_global_pose(_b.LeftArm).origin
	var sway := Vector3(0.012 * sin(_t * 1.7), 0.016 * sin(_t * 2.3), 0.0)
	BowHold._reach(sk, _b.LeftArm, _b.LeftForeArm, _b.LeftHand, shoulder + CARRIED.lerp(HELD_OUT, k) + sway, Vector3(0.45, -1.0, -0.15), 1.0)
	# the fist stands upright, thumb to the fire, and closes
	var up := Vector3(0.12, 1.0, 0.20).lerp(Vector3(0.55, 1.0, 0.10), k).normalized()
	for f in [["LeftFingerBase", 0.9], ["LeftHandFinger1", 1.3]]:
		var i: int = _b[f[0]]
		if i >= 0:
			sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion(Vector3.RIGHT, f[1]))
	var palm := sk.get_bone_global_pose(_b.LeftHand).origin.lerp(sk.get_bone_global_pose(_b.LeftFingerBase).origin, 1.1)
	var x := up.cross(Vector3.BACK).normalized()
	torch.global_transform = sk.global_transform * Transform3D(Basis(x, up, x.cross(up)), palm)
	gap = (sk.global_transform * palm).distance_to(torch.global_position)


## A hazel stick, its head wound with cloth and tarred.
static func _model() -> ArrayMesh:
	if _stick:
		return _stick
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foot := LONG - STICK
	var rings := [[foot, 0.013, 0], [foot + 0.02, 0.018, 0], [0.12, 0.017, 0], [LONG - 0.17, 0.021, 0],
		[LONG - 0.17, 0.034, 1], [LONG - 0.12, 0.047, 1], [LONG - 0.05, 0.050, 1], [LONG + 0.01, 0.036, 1], [LONG + 0.03, 0.0, 1]]
	var tone := [Color(0.20, 0.115, 0.055, 0.5), Color(0.050, 0.034, 0.026, 0.04)]
	for i in rings.size() - 1:
		for s in 8:
			var a := TAU * s / 8.0
			var b := TAU * (s + 1) / 8.0
			var p := func(r: Array, at: float) -> Vector3: return Vector3(cos(at) * r[1], r[0], sin(at) * r[1])
			for v in [[i, a], [i + 1, a], [i + 1, b], [i, a], [i + 1, b], [i, b]]:
				var bump := 1.0 if rings[v[0]][2] == 0 else 0.92 + 0.08 * sin(v[1] * 2.0 + v[0] * 2.4)
				st.set_color(tone[rings[i + 1][2]])
				st.set_normal(Vector3(cos(v[1]), 0.25, sin(v[1])).normalized())
				st.set_uv(Vector2(v[1] / TAU, rings[v[0]][0]))
				st.add_vertex((p.call(rings[v[0]], v[1]) as Vector3) * Vector3(bump, 1, bump))
	st.generate_tangents()
	_stick = st.commit()
	return _stick
