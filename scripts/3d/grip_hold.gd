class_name GripHold
extends SkeletonModifier3D
## Both hands on something: an oar, a tiller, a rope. The clip moves the rest of
## him; the hands go where they are told.

var left := Vector3.ZERO          ## world space
var right := Vector3.ZERO
var k := 1.0
var _b := {}


static func give(model: Node) -> GripHold:
	var sk := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null or sk.find_bone("LeftHand") < 0:
		return null
	var h := GripHold.new()
	sk.add_child(h)
	return h


func _ready() -> void:
	var sk := get_skeleton()
	for s in ["Left", "Right"]:
		for n in ["Arm", "ForeArm", "Hand", "FingerBase", "HandFinger1"]:
			_b[s + n] = sk.find_bone(s + n)


func _process_modification_with_delta(_delta: float) -> void:
	if not is_inside_tree():             # the chapter is being taken down: nobody left to ask
		return
	var sk := get_skeleton()
	if sk == null or _b.is_empty() or left == Vector3.ZERO:
		return
	var inv := sk.global_transform.affine_inverse()
	for side in ["Left", "Right"]:
		var out := Vector3(1.0 if side == "Left" else -1.0, 0, 0)
		BowHold._reach(sk, _b[side + "Arm"], _b[side + "ForeArm"], _b[side + "Hand"], inv * (left if side == "Left" else right), out * 0.7 + Vector3(0, -1.0, -0.2), k)
		for f in [["FingerBase", 0.9], ["HandFinger1", 1.3]]:
			var i: int = _b[side + f[0]]
			if i >= 0:
				sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion(Vector3.RIGHT, f[1] * k))
