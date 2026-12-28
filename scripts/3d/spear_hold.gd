class_name SpearHold
extends SkeletonModifier3D
## A spear in both hands, whatever the rest of the man is doing: he stands
## side-on behind the point, draws it back, and drives it home. As with BowHold
## the clips are sword clips; only the arms, hips and spine change.

const REAR := Vector3(-0.17, 0.98, 0.02)  ## the hand at the hip, in the skeleton's space (he looks along +Z)
const FORE := Vector3(0.02, 1.13, 0.42)   ## and the one that guides
const GRIP := 0.62                        ## from the rear hand to the middle of the shaft

var push := 0.0              ## -1 drawn back, 0 on guard, 1 driven home
var spear: Node3D
var _goal := 0.0
var _rate := 4.0
var _b := {}


static func give(model: Node) -> SpearHold:
	var sk := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null or sk.find_bone("LeftHand") < 0 or sk.find_bone("LeftFingerBase") < 0:
		return null
	var h := SpearHold.new()
	h.name = "SpearHold"
	sk.add_child(h)
	return h


func _ready() -> void:
	var sk := get_skeleton()
	for n in ["Hips", "LowerBack", "Spine1", "Neck", "Head", "LeftArm", "LeftForeArm", "LeftHand", "LeftFingerBase", "LeftHandFinger1",
			"RightArm", "RightForeArm", "RightHand", "RightFingerBase", "RightHandFinger1"]:
		_b[n] = sk.find_bone(n)
	spear = Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = Bhala.model()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spear.add_child(mi)
	add_child(spear)


func draw_back(seconds: float) -> void:
	_goal = -1.0
	_rate = 1.0 / maxf(0.08, seconds)


func thrust() -> void:
	_goal = 1.0
	_rate = 2.0 / 0.13


func guard() -> void:
	_goal = 0.0
	_rate = 3.2


func tip() -> Vector3:
	return spear.global_transform * Vector3(0, 0, -Bhala.LEN * 0.5 - 0.34)


func _process_modification_with_delta(delta: float) -> void:
	if not is_inside_tree():             # the chapter is being taken down: nobody left to ask
		return
	push = move_toward(push, _goal, _rate * delta)
	var sk := get_skeleton()
	if sk == null or _b.is_empty() or _b.LeftHand < 0 or spear == null:
		return
	var side := 0.75 - 0.45 * maxf(push, 0.0) + 0.15 * maxf(-push, 0.0)       # the left shoulder leads; the thrust turns him in
	_turn(sk, _b.Hips, -0.40 * side)
	_turn(sk, _b.LowerBack, -0.25 * side)
	_turn(sk, _b.Spine1, -0.30 * side)
	_turn(sk, _b.Neck, 0.45 * side)
	_turn(sk, _b.Head, 0.45 * side)
	var hips := sk.get_bone_global_pose(_b.Hips).origin
	var low := Vector3(hips.x, hips.y - 0.94, hips.z)                         # he crouches, runs, reels: the spear goes with him
	var dir := (FORE - REAR).normalized().slerp(Vector3(0, 0.04, 1).normalized(), clampf(push, 0.0, 1.0))
	var rear := low + REAR + dir * (0.50 * maxf(push, 0.0) - 0.26 * maxf(-push, 0.0)) + Vector3(0, 0.16, 0) * maxf(push, 0.0)
	var fore := rear + dir * lerpf(0.46, 0.34, maxf(push, 0.0))
	var at := rear + dir * GRIP
	BowHold._reach(sk, _b.RightArm, _b.RightForeArm, _b.RightHand, rear - dir * 0.07, Vector3(-0.7, -0.4, -0.8), 1.0)
	BowHold._reach(sk, _b.LeftArm, _b.LeftForeArm, _b.LeftHand, fore - dir * 0.05 + Vector3(0, -0.03, 0), Vector3(0.6, -1.0, 0.1), 1.0)
	_close(sk, "Right")
	_close(sk, "Left")
	spear.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), at)


func _turn(sk: Skeleton3D, bone: int, angle: float) -> void:
	if bone < 0:
		return
	var g := sk.get_bone_global_pose(bone)
	g.basis = Basis(Vector3.UP, angle) * g.basis
	sk.set_bone_global_pose(bone, g)


func _close(sk: Skeleton3D, side: String) -> void:
	for f in [["FingerBase", 0.9], ["HandFinger1", 1.3]]:
		var i: int = _b[side + f[0]]
		if i >= 0:
			sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion(Vector3.RIGHT, f[1]))


## Out of his hands: whole, or cut through. It lies where it falls for a while.
func let_go(world: Node, ground: float, dir: Vector3, cut := false) -> void:
	var was := spear.global_transform.orthonormalized()
	for half in ([-1.0, 1.0] if cut else [0.0]):
		var n := Node3D.new()
		var mi := MeshInstance3D.new()
		mi.mesh = Bhala.model() if not cut or half < 0.0 else _stump()
		if cut and half > 0.0:
			mi.rotation.x = -PI * 0.5
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if cut and half < 0.0:                      # the front half, with the head
			mi.scale.z = 0.5
		n.add_child(mi)
		world.add_child(n)
		n.global_transform = was.translated_local(Vector3(0, 0, half * Bhala.LEN * 0.25))
		var to := n.global_position + dir * randf_range(0.4, 0.9) + Vector3(0, 0, randf_range(-0.7, 0.4))
		to.y = ground + 0.04
		var flat := Basis(Vector3.UP, randf_range(-0.5, 0.5) + (PI * 0.5 if was.basis.z.x > 0.0 else -PI * 0.5))
		var tw := n.create_tween().set_parallel(true)
		tw.tween_property(n, "global_position:x", to.x, 0.5)
		tw.tween_property(n, "global_position:z", to.z, 0.5)
		tw.tween_property(n, "global_position:y", to.y, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(n, "quaternion", flat.get_rotation_quaternion(), 0.5)
		tw.chain().tween_interval(5.0)
		tw.chain().tween_property(n, "global_position:y", ground - 0.2, 1.0)
		tw.chain().tween_callback(n.queue_free)
	spear.visible = false
	queue_free()


static var _half: CylinderMesh


static func _stump() -> Mesh:
	if _half == null:
		_half = CylinderMesh.new()
		_half.top_radius = 0.013
		_half.bottom_radius = 0.017
		_half.height = Bhala.LEN * 0.5
		_half.radial_segments = 7
		_half.material = Projectile3D._mat(Color("5d3d24"), 0.0, 0.6)
	return _half
