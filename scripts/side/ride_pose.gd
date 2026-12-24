class_name RidePose
extends SkeletonModifier3D
## Seats a MakeHuman / CMU-rigged character in the saddle: after the
## animation has posed the body, the legs are bent into a riding position
## (thighs forward and apart, shins down along the horse's flanks). The upper
## body keeps its animation, so the normal sword clips become mounted slashes.

## Skeleton space: the MakeHuman model faces +Z.
var forward := Vector3(0, 0, 1)
var spread := 0.62      ## how far the knees go out around the horse's barrel
var bob := 0.0          ## set by the horse: gallop bounce (applied to the hips)

var _ids := {}


func _ready() -> void:
	var sk := get_skeleton()
	for n in ["Hips", "LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]:
		_ids[n] = sk.find_bone(n) if sk else -1


func _aim(sk: Skeleton3D, bone: int, child: int, want: Vector3) -> void:
	if bone < 0 or child < 0:
		return
	var g := sk.get_bone_global_pose(bone)
	var c := sk.get_bone_global_pose(child)
	var d := c.origin - g.origin
	if d.length() < 0.001:
		return
	var q := Quaternion(d.normalized(), want.normalized())
	g.basis = Basis(q) * g.basis
	sk.set_bone_global_pose(bone, g)


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or _ids.is_empty() or _ids["LeftUpLeg"] < 0:
		return
	var down := Vector3.DOWN
	for side in [["Left", 1.0], ["Right", -1.0]]:
		var s: String = side[0]
		var out := Vector3(side[1], 0, 0)
		_aim(sk, _ids[s + "UpLeg"], _ids[s + "Leg"], forward * 0.85 + down * 0.25 + out * spread)
		_aim(sk, _ids[s + "Leg"], _ids[s + "Foot"], down * 1.0 - forward * 0.35 + out * 0.18)
		_aim(sk, _ids[s + "Foot"], sk.find_bone(s + "ToeBase"), forward * 1.0 + down * 0.25)
	if bob != 0.0 and _ids["Hips"] >= 0:
		var h := sk.get_bone_global_pose(_ids["Hips"])
		h.origin.y += bob
		sk.set_bone_global_pose(_ids["Hips"], h)
