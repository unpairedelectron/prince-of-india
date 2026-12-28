class_name Chhatra
extends SkeletonModifier3D
## The royal umbrella, held upright in the left hand of the man who carries it,
## whatever the rest of him is doing. It leans a little toward whoever walks in
## front of him, and swings when he runs.

const GRIP := 1.12           ## how far up the pole his hand is

var lean := 0.16             ## forward, in radians
var gap := 0.0               ## how far his palm is from the pole (for the tests)
var _pole: Node3D
var _hand := Vector3.ZERO
var _swing := 0.0
var _was := Vector3.INF
var _t := randf() * 6.0
var _b := {}


static func give(model: Node, lean_by := 0.16) -> Chhatra:
	var sk := model.find_child("Skeleton3D", true, false) as Skeleton3D
	for n in model.find_children("*shield*", "MeshInstance3D", true, false):
		(n as Node3D).visible = false              # that hand is taken
	var c := Chhatra.new()
	c.name = "Chhatra"
	c.lean = lean_by
	sk.add_child(c)
	return c


func _ready() -> void:
	var sk := get_skeleton()
	for n in ["Spine1", "LeftArm", "LeftForeArm", "LeftHand", "LeftFingerBase", "LeftHandFinger1"]:
		_b[n] = sk.find_bone(n)
	_pole = Node3D.new()
	add_child(_pole)
	for part in Scenery._load("chhatra0"):
		var mi := MeshInstance3D.new()
		mi.mesh = part[0]
		mi.transform = part[1]
		mi.material_override = Scenery.material(part[2])
		_pole.add_child(mi)


## Where its crown is, for the camera and the tests.
func crown() -> Vector3:
	return _pole.global_transform * Vector3(0, 2.2, 0)


func _process_modification_with_delta(delta: float) -> void:
	if not is_inside_tree():             # the chapter is being taken down: nobody left to ask
		return
	var sk := get_skeleton()
	if sk == null or _b.is_empty() or _b.LeftHand < 0:
		return
	_t += delta
	var at := sk.global_position
	var run := 0.0 if _was == Vector3.INF or delta <= 0.0 else clampf((at - _was).length() / delta / 5.0, 0.0, 1.0)
	_was = at
	_swing = lerpf(_swing, run, minf(1.0, 5.0 * delta))
	var to := sk.get_bone_global_pose(_b.Spine1).origin + Vector3(0.19, -0.03, 0.27)
	_hand = to if _hand == Vector3.ZERO else _hand.lerp(to, 1.0 - exp(-9.0 * delta))
	var tilt := lean + 0.02 * sin(_t * 1.3) + _swing * (0.05 + 0.05 * sin(_t * 9.0))
	var turn := Basis(Vector3.RIGHT, tilt) * Basis(Vector3.BACK, 0.02 * sin(_t * 1.7) + 0.035 * _swing * sin(_t * 7.3))
	_pole.transform = Transform3D(turn, _hand - turn.y * GRIP)
	var palm := sk.get_bone_global_pose(_b.LeftHand).origin.lerp(sk.get_bone_global_pose(_b.LeftFingerBase).origin, 1.1)
	BowHold._reach(sk, _b.LeftArm, _b.LeftForeArm, _b.LeftHand, _hand - (palm - sk.get_bone_global_pose(_b.LeftHand).origin), Vector3(0.7, -1.0, 0.0), 1.0)
	gap = _hand.distance_to(sk.get_bone_global_pose(_b.LeftHand).origin.lerp(sk.get_bone_global_pose(_b.LeftFingerBase).origin, 1.1))
	for f in [["LeftFingerBase", 0.9], ["LeftHandFinger1", 1.3]]:
		var i: int = _b[f[0]]
		if i >= 0:
			sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion(Vector3.RIGHT, f[1]))
