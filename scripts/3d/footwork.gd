class_name Footwork
extends SkeletonModifier3D
## What his legs do between the recorded clips. The library has one hanging pose for
## a whole leap, and nothing for stopping, for turning round in full run or for coming
## down: here a knee drives him up, the stride opens at the top, the feet reach for
## the ground, the knees give by how far he fell, and a foot is planted when he stops.
## It changes only how he looks: where he is and what he may do stay as they were.

const UP := 6.2                  ## Hero3D.JUMP
const RUN := 5.6
const GIVE := 0.27               ## so far his hips go down at the most
const SKID := 1.6                ## slower than this he just comes to a stand

var planted := Callable()        ## a foot digs in: (how far ahead of him)
var gives := 0.0                 ## how far the hips are down now
var air := 0.0                   ## how much of the leap's pose he has
var skid := 0.0                  ## how much of the stop's
var stride := 1.0                ## how much longer his steps are than the recorded ones
var stops := 0                   ## for the tests
var landings := 0

var blade_bone := -1
var blade := Vector3.UP          ## hilt to tip, in that bone's space

var _v := Vector3.ZERO           ## in his own directions: z ahead, y up
var _off := false
var _free := false               ## his legs are his own: no cut, no roll
var _arms := false               ## and his sword arm too
var _told := -9
var _lead := 1.0                 ## 1: the left knee goes up first
var _give_v := 0.0
var _dig := 1.0                  ## the side he slides to: 1 ahead of him
var _was := false                ## digging in a moment ago
var _push := 0.0
var _b := {}


static func give(model: Node) -> Footwork:
	var sk := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null or sk.find_bone("LeftToeBase") < 0:
		return null
	var f := Footwork.new()
	f.name = "Footwork"
	for n in ["Hips", "LowerBack", "Spine1", "Head", "LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]:
		f._b[n] = sk.find_bone(n)
	sk.add_child(f)
	return f


## Every step of the world, from the one whose legs they are. `wish`: where he wants
## to go along his lane, -1..1.
func tell(man: Node3D, v: Vector3, on_ground: bool, free: bool, arms: bool, wish: float) -> void:
	_told = Engine.get_physics_frames()
	var ahead := -man.global_basis.z
	var was_off := _off
	var fell := -_v.y
	_v = Vector3(0, v.y, v.x * ahead.x + v.z * ahead.z)
	_off = not on_ground
	_free = free
	_arms = arms
	if was_off and on_ground and fell > 1.5:
		landings += 1
		# running on he takes it in his stride; standing he goes down into his knees
		_give_v += clampf(fell, 0.0, 11.0) * lerpf(0.62, 0.40, clampf(absf(_v.z) / RUN, 0.0, 1.0))
		_lead = -_lead
	var digs := free and on_ground and absf(v.x) > SKID and wish * signf(v.x) < 0.1
	if digs and not _was:
		stops += 1
		_dig = signf(_v.z) if absf(_v.z) > 0.1 else 1.0
		if planted.is_valid() and absf(v.x) > 3.6:
			planted.call(signf(v.x) * 0.45)
	if digs:                          # he may turn round while he still slides
		_dig = signf(_v.z) if absf(_v.z) > 0.3 else _dig
	_was = digs
	_push = 1.0 if free and on_ground and wish * v.x > 0.0 and absf(v.x) < RUN * 0.8 and absf(wish) > 0.6 else 0.0


var _lean := 0.0
var _long := 1.0


## A walk over the ground at `pace` with a clip that walks at `clip` m/s: half of the
## difference is made up by longer steps, the rest by quicker ones, so that no foot
## slides. Gives back how fast the clip must run.
func walk(pace: float, clip: float) -> float:
	var more := pace / clip
	stride = clampf(1.0 + (more - 1.0) * 0.42, 1.0, 1.35)
	return clampf(more / stride, 0.5, 1.9)


func _process_modification_with_delta(delta: float) -> void:
	if not is_inside_tree() or _b.is_empty():
		return
	var sk := get_skeleton()
	var mine := _free and Engine.get_physics_frames() - _told < 4
	air = move_toward(air, 1.0 if mine and _off else 0.0, delta * (11.0 if _off else 9.0))
	skid = move_toward(skid, 1.0 if mine and _was else 0.0, delta * (13.0 if _was else 5.5))
	_lean = lerpf(_lean, _push if mine else 0.0, minf(1.0, delta * 9.0))
	_long = move_toward(_long, stride if Engine.get_physics_frames() - _told < 4 and not _off else 1.0, delta * 2.5)
	# the hips on their spring
	var left := minf(delta, 0.25)          # in small steps: after a long frame a spring overshoots, and he would kneel
	while left > 0.0:
		var d := minf(left, 0.02)
		_give_v += (-gives * 210.0 - _give_v * 19.0) * d
		gives = clampf(gives + _give_v * d, -0.02, GIVE)
		left -= d
	if not mine and air <= 0.0 and skid <= 0.0 and absf(gives) < 0.004 and _long < 1.01:
		return
	var hips := sk.get_bone_global_pose(_b.Hips)
	var feet := [sk.get_bone_global_pose(_b.LeftFoot), sk.get_bone_global_pose(_b.RightFoot)]
	var low := gives * (1.0 - air) + 0.11 * skid + 0.13 * (_long - 1.0)
	if low > 0.002 or low < -0.002:
		var h := hips
		h.origin.y -= low
		h.origin.z -= 0.05 * skid * _dig
		sk.set_bone_global_pose(_b.Hips, h)
		hips = h
	var up := clampf(_v.y / UP, -1.2, 1.0)
	var fast := clampf(absf(_v.z) / RUN, 0.0, 1.0)
	# --- the trunk: long on the way up, over his knees on the way down
	var bow := air * (lerpf(0.10, -0.10, clampf(up, 0.0, 1.0)) if up > 0.0 else lerpf(0.10, 0.24, clampf(-up, 0.0, 1.0)))
	bow += maxf(0.0, gives) * 1.7 * (1.0 - air) - 0.20 * skid * _dig + 0.13 * _lean
	for n in [["LowerBack", 0.5], ["Spine1", 0.5], ["Head", -0.55]]:
		var i: int = _b[n[0]]
		var g := sk.get_bone_global_pose(i)
		g.basis = Basis(Vector3.RIGHT, bow * n[1]) * g.basis
		sk.set_bone_global_pose(i, g)
	# --- the legs
	for k in 2:
		var side := "Left" if k == 0 else "Right"
		var out := 1.0 if k == 0 else -1.0
		var first := _lead * out > 0.0
		var foot: Transform3D = feet[k]
		var to := foot.origin
		to.z = hips.origin.z + (to.z - hips.origin.z) * _long
		if air > 0.0:
			to = to.lerp(hips.origin + Vector3(out * 0.13, 0, 0) + _leap(up, fast, first), air)
		if skid > 0.0:                    # the far foot digs in, the near one bends under him
			var dig := Vector3(out * 0.13, 0.10, 0.50 * _dig) if first else Vector3(out * 0.13, 0.12, -0.10 * _dig)
			to = to.lerp(dig, skid * (1.0 - air))
		BowHold._reach(sk, _b[side + "UpLeg"], _b[side + "Leg"], _b[side + "Foot"], to, Vector3(out * 0.16, 0.12, 1.0), 1.0)
		var g := sk.get_bone_global_pose(_b[side + "Foot"])
		var level := sk.get_bone_global_rest(_b[side + "Foot"]).basis
		var tip := Basis(Vector3.RIGHT, lerpf(0.55, 0.05, clampf(-up + 0.2, 0.0, 1.0)) if not first else 0.15)      # toes hang, then come level
		if skid > air:
			tip = Basis(Vector3.RIGHT, -0.32 * _dig if first else 0.30)
		var w := maxf(air, skid)
		g.basis = Basis(foot.basis.get_rotation_quaternion().slerp((tip * level).get_rotation_quaternion(), w))
		sk.set_bone_global_pose(_b[side + "Foot"], g)
	# --- the arms keep his balance: the sword goes out and back, the dhal comes in front
	if _arms and air > 0.0:
		var r := sk.get_bone_global_pose(_b.RightArm).origin
		var l := sk.get_bone_global_pose(_b.LeftArm).origin
		var open := clampf(-up, 0.0, 1.0)
		BowHold._reach(sk, _b.RightArm, _b.RightForeArm, _b.RightHand, r + Vector3(-0.26 - 0.16 * open, -0.36 + 0.30 * open, -0.20 + 0.06 * open), Vector3(-0.6, -0.3, -0.8), air * 0.85)
		if blade_bone >= 0:                # and its edge goes with it, clear of his own throat
			var g := sk.get_bone_global_pose(blade_bone)
			var now := (g.basis * blade).normalized()
			var to := Vector3(-0.60, 0.18 + 0.40 * open, -0.74 + 0.25 * open).normalized()
			g.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(now, to), air)) * g.basis
			sk.set_bone_global_pose(blade_bone, g)
		BowHold._reach(sk, _b.LeftArm, _b.LeftForeArm, _b.LeftHand, l + Vector3(0.20 + 0.18 * open, -0.22 + 0.16 * open, 0.26 - 0.06 * open), Vector3(0.8, -0.6, 0.0), air * 0.85)


## Where a foot is in the leap, from the hips. `up` 1 as he leaves the ground, 0 at the
## top, -1 as he comes down.
static func _leap(up: float, fast: float, first: bool) -> Vector3:
	var start := Vector3(0, -0.56, 0.34) if first else Vector3(0, -0.98, -0.40)
	var top := (Vector3(0, -0.66, 0.20) if first else Vector3(0, -0.70, -0.16)).lerp(Vector3(0, -0.76, 0.52) if first else Vector3(0, -0.62, -0.46), fast)
	var down := (Vector3(0, -0.98, 0.10) if first else Vector3(0, -0.90, 0.0)).lerp(Vector3(0, -0.95, 0.34) if first else Vector3(0, -0.84, -0.20), fast)
	return top.lerp(start, smoothstep(0.0, 1.0, up)) if up > 0.0 else top.lerp(down, smoothstep(0.0, 1.0, minf(1.0, -up)))
