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

## A spear in the right hand: held upright at the stirrup, raised to the ear, or
## just thrown. `hand` is where the hand ended up, in skeleton space.
var spear := 0.0
var raised := 0.0
var cast := 0.0
var hand := Vector3.ZERO
var _cast := 0.0

## Pratap's own pieces (RideTricks). The model's right is -X, and rides nearest the camera.
var hang := 0.0         ## 0..1: down along the right flank, one leg over the saddle
var stand := 0.0        ## 0..1: on his feet on the saddle
var over := -1.0        ## 0..1: through a somersault above it; below 0 = none

## In or out of the saddle (Saddling): how much of him the clip has back, and how
## far his left leg has gone over the horse's back to the near side.
var loose := 0.0
var leg := 0.0

var _ids := {}


## Seats a man whose model has an "idle" clip, whatever he sits on.
static func onto(man: Node3D) -> RidePose:
	for mi in man.find_children("*skirt_*", "MeshInstance3D", true, false):
		(mi as Node3D).visible = "_rideskirt" in mi.name
	var sk: Skeleton3D = man.find_child("Skeleton3D", true, false)
	var a: Animation = (man.find_child("AnimationPlayer", true, false) as AnimationPlayer).get_animation("idle")
	var r := RidePose.new()
	var blade := Combat3D.blade_of(man)
	r.blade_bone = blade.get("bone", -1)
	if not blade.is_empty():
		r.blade_dir = (blade.tip as Vector3).normalized()
	var hips := sk.find_bone("Hips")
	r.seat = Transform3D(Basis(sk.get_bone_rest(hips).basis.get_rotation_quaternion()), sk.get_bone_rest(hips).origin)
	for i in a.get_track_count():
		if a.track_get_path(i).get_concatenated_subnames() == "Hips":
			if a.track_get_type(i) == Animation.TYPE_POSITION_3D:
				r.seat.origin = a.position_track_interpolate(i, 0.0) * sk.motion_scale
			elif a.track_get_type(i) == Animation.TYPE_ROTATION_3D:
				r.seat.basis = Basis(a.rotation_track_interpolate(i, 0.0))
	r.seated = true
	sk.add_child(r)
	return r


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


func _spear_arm(sk: Skeleton3D) -> void:
	_cast = move_toward(_cast, cast, 0.14)
	var k := raised * raised * (3.0 - 2.0 * raised)
	var upper := (Vector3.DOWN * 0.85 + Vector3.LEFT * 0.42 + forward * 0.05).slerp(Vector3.LEFT * 0.72 + Vector3.UP * 0.42 - forward * 0.42, k)
	var fore := (forward * 0.85 + Vector3.UP * 0.18 + Vector3.LEFT * 0.30).slerp(Vector3.UP * 0.92 - forward * 0.12 + Vector3.RIGHT * 0.18, k)
	upper = upper.lerp(forward * 0.85 + Vector3.UP * 0.42 + Vector3.LEFT * 0.25, _cast)
	fore = fore.lerp(forward * 0.95 + Vector3.UP * 0.10, _cast)
	_aim(sk, _ids["RightArm"], _ids["RightForeArm"], upper, spear)
	_aim(sk, _ids["RightForeArm"], _ids["RightHand"], fore, spear)
	hand = sk.get_bone_global_pose(_ids["RightHand"]).origin + fore.normalized() * 0.07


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


const HANG_ROLL := deg_to_rad(48.0)      ## out over the flank,
const HANG_DOWN := deg_to_rad(58.0)      ## and forward along the shoulder
const TUCK := 0.45                 ## the middle of a man rolled up, above his hips

func _trick(sk: Skeleton3D) -> void:
	var hips := sk.get_bone_global_pose(_ids["Hips"])
	var h := hang * hang * (3.0 - 2.0 * hang)
	var s := stand * stand * (3.0 - 2.0 * stand)
	var down := Vector3.DOWN
	if h > 0.0:
		hips.origin += Vector3(-0.42, -0.30, -0.10) * h
		hips.basis = Basis(Vector3.RIGHT, HANG_DOWN * h) * Basis(forward, HANG_ROLL * h) * hips.basis
		sk.set_bone_global_pose(_ids["Hips"], hips)
		# the left leg stays hooked over the saddle, the right one is in the stirrup
		_aim(sk, _ids["LeftUpLeg"], _ids["LeftLeg"], Vector3.RIGHT * 0.8 + Vector3.UP * 0.35 + forward * 0.35, h)
		_aim(sk, _ids["LeftLeg"], _ids["LeftFoot"], Vector3.RIGHT * 0.75 + down * 0.6 - forward * 0.3, h)
		_aim(sk, _ids["RightUpLeg"], _ids["RightLeg"], forward * 0.75 + down * 0.65 + Vector3.LEFT * 0.12, h)
		_aim(sk, _ids["RightLeg"], _ids["RightFoot"], down * 0.9 - forward * 0.55, h)
		_aim(sk, _ids["RightFoot"], sk.find_bone("RightToeBase"), forward + down * 0.2, h)
	if s > 0.0:
		hips.origin += Vector3(0.0, 0.60 + bob * 0.6, -0.04) * s
		hips.basis = Basis(Vector3.RIGHT, 0.16 * s) * hips.basis
		sk.set_bone_global_pose(_ids["Hips"], hips)
		_aim(sk, _ids["LeftUpLeg"], _ids["LeftLeg"], down * 0.92 + forward * 0.62 + Vector3.RIGHT * 0.10, s)
		_aim(sk, _ids["LeftLeg"], _ids["LeftFoot"], down * 0.95 - forward * 0.30, s)
		_aim(sk, _ids["RightUpLeg"], _ids["RightLeg"], down * 0.98 + forward * 0.16 + Vector3.LEFT * 0.12, s)
		_aim(sk, _ids["RightLeg"], _ids["RightFoot"], down * 0.88 - forward * 0.52, s)
		for f in ["Left", "Right"]:
			_aim(sk, _ids[f + "Foot"], sk.find_bone(f + "ToeBase"), forward + down * 0.30, s)
	if over >= 0.0:
		var turn := smoothstep(0.08, 0.90, over) * TAU
		var tuck := minf(clampf(over / 0.22, 0.0, 1.0), clampf((1.0 - over) / 0.22, 0.0, 1.0))
		hips = sk.get_bone_global_pose(_ids["Hips"])
		var q := Basis(Vector3.RIGHT, turn)
		var mid := Vector3.UP * TUCK * 0.6
		hips.origin += Vector3.UP * 1.05 * 4.0 * over * (1.0 - over) + mid - q * mid
		hips.basis = q * hips.basis
		sk.set_bone_global_pose(_ids["Hips"], hips)
		for side in [["Left", 1.0], ["Right", -1.0]]:
			var n: String = side[0]
			var out := Vector3(side[1], 0, 0)
			_aim(sk, _ids[n + "UpLeg"], _ids[n + "Leg"], q * (forward * 0.9 + Vector3.UP * 0.55 + out * 0.14), tuck)
			_aim(sk, _ids[n + "Leg"], _ids[n + "Foot"], q * (down * 0.9 - forward * 0.65), tuck)


func _process_modification() -> void:
	if not is_inside_tree():             # the chapter is being taken down: nobody left to ask
		return
	var sk := get_skeleton()
	if sk == null or _ids.is_empty() or _ids["LeftUpLeg"] < 0:
		return
	if seated:
		sk.set_bone_pose_position(_ids["Hips"], seat.origin.lerp(sk.get_bone_pose_position(_ids["Hips"]), loose))
		sk.set_bone_pose_rotation(_ids["Hips"], seat.basis.get_rotation_quaternion().slerp(sk.get_bone_pose_rotation(_ids["Hips"]), loose))
	var down := Vector3.DOWN
	for side in [["Left", 1.0], ["Right", -1.0]]:
		var s: String = side[0]
		var out := Vector3(side[1], 0, 0)
		var thigh := (forward * 0.85 + down * 0.25 + out * spread).normalized()
		var shin := (down * 1.0 - forward * 0.35 + out * 0.18).normalized()
		if leg > 0.0 and s == "Left":              # back and up, over the crupper, and down on the near side
			var a := smoothstep(0.0, 0.55, leg)
			var b := smoothstep(0.55, 1.0, leg)
			thigh = thigh.slerp((out * 0.75 - forward * 0.55 + Vector3.UP * 0.10).normalized(), a).slerp((down + forward * 0.22 + out * 0.05).normalized(), b)
			shin = shin.slerp((out * 0.45 - forward * 0.85 + Vector3.UP * 0.05).normalized(), a).slerp((down - forward * 0.25).normalized(), b)
		elif leg > 0.0:                            # he stands in the other stirrup
			var a := smoothstep(0.0, 0.5, leg)
			thigh = thigh.slerp((down + forward * 0.18 + out * 0.12).normalized(), a)
			shin = shin.slerp((down - forward * 0.12).normalized(), a)
		_aim(sk, _ids[s + "UpLeg"], _ids[s + "Leg"], thigh, 1.0 - loose)
		_aim(sk, _ids[s + "Leg"], _ids[s + "Foot"], shin, 1.0 - loose)
		_aim(sk, _ids[s + "Foot"], sk.find_bone(s + "ToeBase"), forward * 1.0 + down * 0.25, 1.0 - loose)
	if leg > 0.0:                                  # and leans over the horse's neck as it goes
		var g := sk.get_bone_global_pose(_ids["Spine"])
		g.basis = Basis(Vector3.RIGHT, 0.55 * sin(PI * minf(1.0, leg)) * (1.0 - 0.5 * loose)) * g.basis
		sk.set_bone_global_pose(_ids["Spine"], g)
	if hang > 0.0 or stand > 0.0 or over >= 0.0:
		_trick(sk)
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
	elif spear > 0.0:
		_spear_arm(sk)
	if blade_bone >= 0:
		blade_pose = sk.get_bone_global_pose(blade_bone)
