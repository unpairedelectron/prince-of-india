class_name ClimbHold
extends SkeletonModifier3D
## Hands and feet on the rungs of a ladder. No climbing clip exists in the
## library, so the limbs are placed: each holds its rung while the body goes up
## past it, then lets go and takes the next but one, right hand with left foot.

const RUNG := 0.36
const OFFSET := 0.30          ## height of the first rung (build_kumbhal.py: ladder)
const OUT := 0.40             ## how far his body hangs from the ladder

var ladder := Transform3D.IDENTITY   ## y up the ladder, z away from the wall
var at := 0.0                 ## height of his feet along it
var guard := 0.0              ## 1: shield over his head
var aside := 0.0              ## -1..1: swung out to one side
var loose := 0.0              ## 1: his feet have lost the rungs
var _t := 0.0
var _b := {}


static func give(model: Node) -> ClimbHold:
	var sk := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null or sk.find_bone("LeftHand") < 0:
		return null
	var h := ClimbHold.new()
	h.name = "ClimbHold"
	sk.add_child(h)
	return h


func _ready() -> void:
	var sk := get_skeleton()
	for s in ["Left", "Right"]:
		for n in ["Arm", "ForeArm", "Hand", "FingerBase", "HandFinger1", "UpLeg", "Leg", "Foot", "ToeBase"]:
			_b[s + n] = sk.find_bone(s + n)
	for n in ["Head", "Neck", "Spine1", "Spine", "LowerBack"]:
		_b[n] = sk.find_bone(n)


## Where the body belongs for this height on the ladder.
func body() -> Transform3D:
	# he goes up in pulls, his weight over the foot that stands
	var c := (at + OFFSET * 0.4) / (RUNG * 2.0) * TAU
	var o := ladder * Vector3(aside * 0.34 + 0.045 * sin(c), at + 0.03 * sin(c * 2.0) - 0.10 * loose, OUT + 0.05 * loose)
	return Transform3D(ladder.basis * Basis(Vector3.FORWARD, aside * 0.10 + 0.045 * sin(c) + 0.10 * loose * sin(_t * 9.0)), o)


## Which grip this is: it changes with every hand that closes on a rung.
func grip() -> int:
	return floori((at + OFFSET * 0.4) / RUNG)


## Height above his feet of the rung this limb is on or reaching for.
func _rung(top: float, half: float) -> Vector2:
	var c := (at + OFFSET * 0.4) / (RUNG * 2.0) + half
	var f := c - floorf(c)
	var s := smoothstep(0.58, 1.0, f)
	var rel := top - RUNG * 2.0 * (f - s)
	# exactly on a rung while he holds it
	var w := at + rel
	var on := roundf((w - OFFSET) / RUNG) * RUNG + OFFSET
	return Vector2(lerpf(on, w, sin(s * PI)) if s > 0.0 else on, sin(s * PI))


func _process_modification_with_delta(delta: float) -> void:
	_t += delta
	if not is_inside_tree():             # the chapter is being taken down: nobody left to ask
		return
	var sk := get_skeleton()
	if sk == null or _b.is_empty():
		return
	var inv := sk.global_transform.affine_inverse()
	for bone in [["Neck", -0.20], ["Head", -0.22]]:          # he looks up the ladder
		var i: int = _b[bone[0]]
		if i >= 0:
			var g := sk.get_bone_global_pose(i)
			g.basis = Basis(Vector3.RIGHT, bone[1] * (1.0 - guard)) * g.basis
			sk.set_bone_global_pose(i, g)
	for side in ["Left", "Right"]:
		var s := -1.0 if side == "Left" else 1.0             # his left is ours: we see his back
		var out := Vector3(1.0 if side == "Left" else -1.0, 0, 0)
		var hand := _rung(1.86, 0.0 if side == "Right" else 0.5)
		var foot := _rung(0.44, 0.5 if side == "Right" else 0.0)
		var up := guard if side == "Left" else 0.0
		var p := inv * (ladder * Vector3(s * 0.17, hand.x - 0.03, 0.05 + 0.09 * hand.y))
		if up > 0.0:
			var over := sk.get_bone_global_pose(_b.Head).origin + Vector3(-0.10, 0.36, 0.10)
			p = p.lerp(over, up)
		BowHold._reach(sk, _b[side + "Arm"], _b[side + "ForeArm"], _b[side + "Hand"], p, (out * 0.8 + Vector3(0, -0.7, -0.35)).lerp(out + Vector3(0, 0.5, 0.2), up), 1.0)
		for f in [["FingerBase", 0.9], ["HandFinger1", 1.3]]:
			var i: int = _b[side + f[0]]
			if i >= 0:
				sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion(Vector3.RIGHT, f[1] * (1.0 - 0.7 * hand.y)))
		var level := sk.get_bone_global_rest(_b[side + "Foot"]).basis
		var q := inv * (ladder * Vector3(s * 0.12, foot.x + 0.10, 0.17 + 0.08 * foot.y))
		if loose > 0.0:                                      # they kick for a hold
			q += Vector3(out.x * 0.10, -0.10 + 0.16 * sin(_t * 15.0 + s * 1.6), -0.16) * loose
		BowHold._reach(sk, _b[side + "UpLeg"], _b[side + "Leg"], _b[side + "Foot"], q, out * 0.45 + Vector3(0, 0.25, 1.0), 1.0)
		var g := sk.get_bone_global_pose(_b[side + "Foot"])
		g.basis = Basis(Vector3.RIGHT, 0.15) * level
		sk.set_bone_global_pose(_b[side + "Foot"], g)
