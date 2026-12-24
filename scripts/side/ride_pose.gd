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

var lean := 0.0         ## 0..1: out to the right and down, behind a cut

const LEAN := deg_to_rad(36.0)

## The sword bone as finally posed. Modifiers change only what is drawn, so the
## skeleton itself still reports the upright pose to anyone who asks.
var blade_bone := -1
var blade_pose := Transform3D.IDENTITY

## Where the hips sit, in the Hips bone's own space. The sword clips step and
## crouch; a man in the saddle does not, so his hips are held here throughout.
var seat := Transform3D.IDENTITY
var seated := false

var _ids := {}


func _ready() -> void:
	var sk := get_skeleton()
	for n in ["Hips", "LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot", "Spine", "Spine1", "RightArm", "RightForeArm", "RightHand"]:
		_ids[n] = sk.find_bone(n) if sk else -1


## The mounted cut. The sword clips are made for a man on his feet and pass over
## the heads of men beside a horse, so in the saddle the arm is driven here:
## sword raised behind the shoulder, then down and back along the horse's flank.
var cut_t := -1.0                  ## seconds into the cut; below 0 = no cut
var blade_dir := Vector3.UP        ## hilt to tip, in the sword bone's space

const CUT_KEYS := [[0.0, 95.0], [0.13, 128.0], [0.2, 60.0], [0.27, -40.0], [0.34, -95.0], [0.5, -125.0], [0.72, -110.0]]


func _cut_angle(t: float) -> float:
	for i in range(1, CUT_KEYS.size()):
		if t <= CUT_KEYS[i][0]:
			return lerpf(CUT_KEYS[i - 1][1], CUT_KEYS[i][1], (t - CUT_KEYS[i - 1][0]) / (CUT_KEYS[i][0] - CUT_KEYS[i - 1][0]))
	return CUT_KEYS[-1][1]


func _swing_arm(sk: Skeleton3D) -> void:
	var w := minf(clampf(cut_t / 0.08, 0.0, 1.0), clampf((0.78 - cut_t) / 0.2, 0.0, 1.0))
	if w <= 0.0:
		return
	var a := deg_to_rad(_cut_angle(cut_t))
	var d := (forward * cos(a) + Vector3.UP * sin(a) + Vector3.LEFT * 0.55).normalized()
	var bend := (forward * cos(a + 0.35) + Vector3.UP * sin(a + 0.35) + Vector3.LEFT * 0.45).normalized()
	_aim(sk, _ids["RightArm"], _ids["RightForeArm"], bend, w)
	_aim(sk, _ids["RightForeArm"], _ids["RightHand"], d, w)
	if blade_bone >= 0:
		var g := sk.get_bone_global_pose(blade_bone)
		var now := (g.basis * blade_dir).normalized()
		var lead := (forward * cos(a - 0.25) + Vector3.UP * sin(a - 0.25) + Vector3.LEFT * 0.55).normalized()
		g.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(now, lead), w)) * g.basis
		sk.set_bone_global_pose(blade_bone, g)


func _aim(sk: Skeleton3D, bone: int, child: int, want: Vector3, weight := 1.0) -> void:
	if bone < 0 or child < 0:
		return
	var g := sk.get_bone_global_pose(bone)
	var c := sk.get_bone_global_pose(child)
	var d := c.origin - g.origin
	if d.length() < 0.001:
		return
	var q := Quaternion(d.normalized(), want.normalized())
	g.basis = Basis(Quaternion.IDENTITY.slerp(q, weight)) * g.basis
	sk.set_bone_global_pose(bone, g)


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or _ids.is_empty() or _ids["LeftUpLeg"] < 0:
		return
	if seated:
		sk.set_bone_pose_position(_ids["Hips"], seat.origin)
		sk.set_bone_pose_rotation(_ids["Hips"], seat.basis.get_rotation_quaternion())
	var down := Vector3.DOWN
	for side in [["Left", 1.0], ["Right", -1.0]]:
		var s: String = side[0]
		var out := Vector3(side[1], 0, 0)
		_aim(sk, _ids[s + "UpLeg"], _ids[s + "Leg"], forward * 0.85 + down * 0.25 + out * spread)
		_aim(sk, _ids[s + "Leg"], _ids[s + "Foot"], down * 1.0 - forward * 0.35 + out * 0.18)
		_aim(sk, _ids[s + "Foot"], sk.find_bone(s + "ToeBase"), forward * 1.0 + down * 0.25)
	if lean > 0.0:
		# shared by two joints of the spine; the model's right is -X
		var e := lean * lean * (3.0 - 2.0 * lean)
		for b in ["Spine", "Spine1"]:
			if _ids[b] >= 0:
				var g := sk.get_bone_global_pose(_ids[b])
				g.basis = Basis(forward, LEAN * 0.5 * e) * Basis(Vector3.RIGHT, 0.12 * e) * g.basis
				sk.set_bone_global_pose(_ids[b], g)
	if bob != 0.0 and _ids["Hips"] >= 0:
		var h := sk.get_bone_global_pose(_ids["Hips"])
		h.origin.y += bob
		sk.set_bone_global_pose(_ids["Hips"], h)
	if cut_t >= 0.0:
		_swing_arm(sk)
	if blade_bone >= 0:
		blade_pose = sk.get_bone_global_pose(blade_bone)
