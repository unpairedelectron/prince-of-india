class_name LedgeCatch
extends SkeletonModifier3D
## A leap that falls a little short is not lost: his hands close on the edge, his body
## swings down against the wall, and he pulls himself up and over. The library has no
## such clip: the body goes its way in `_physics_process`, hands and feet are placed on
## the edge and the wall. The hero's own steps wait meanwhile. It goes when he stands.

signal up

const DROP := 0.20               ## until his weight hangs in his arms
const HANG := 0.14               ## and so long he hangs there, unless he is told to go
const PULL := 0.52
const OUT := 0.40                ## his body from the wall
const ON := 0.46                 ## where he stands in the end

var hero: Hero3D
var edge := Vector3.ZERO
var dir := 1.0
var deep := 2.1                  ## how far below the edge his feet hang
var t := 0.0
var _from := Vector3.ZERO
var _pull := 0.0                 ## 0..1 over the edge
var _b := {}
var _sink := 0.0                 ## his weight in his arms


## Within reach of the edge, coming down towards it, out of a leap?
static func near(h: Hero3D, edge_at: Vector3, towards: float, lowest: float) -> bool:
	var gap := (edge_at.x - h.global_position.x) * towards
	var below := edge_at.y - h.global_position.y
	return h.velocity.y < 0.0 and (h.velocity.x * towards > 0.6 or h._move_input().x * towards > 0.3) and gap > -0.1 and gap < 0.80 and below > 0.12 and below < lowest and h.state != Hero3D.S.DEAD


static func reach(h: Hero3D, edge_at: Vector3, towards: float, how_deep := 2.1) -> LedgeCatch:
	var sk := h._model.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null or sk.find_bone("LeftToeBase") < 0:
		return null
	var c := LedgeCatch.new()
	c.name = "LedgeCatch"
	c.hero = h
	c.edge = edge_at
	c.dir = signf(towards)
	c.deep = how_deep
	c._from = h.global_position
	for n in ["Hips", "LowerBack", "Spine1", "Neck1", "Head", "LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot",
			"LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand", "LeftFingerBase", "LeftHandFinger1"]:
		c._b[n] = sk.find_bone(n)
	h.set_physics_process(false)
	h._go(Hero3D.S.MOVE)
	h._buf = ""
	h.velocity = Vector3.ZERO
	h._iframes = 9.0
	h.rotation.y = -PI * 0.5 * c.dir
	h._anim.speed_scale = 1.0
	h._play(h._clip("air", "jump"), 0.1)
	if h.dhal and h.dhal.raised:
		h.dhal.raise(false)
	sk.add_child(c)
	Combat3D.dust(edge_at + Vector3(0, 0.05, 0), 0.6)
	Audio.sfx("land", 0.06, -5.0, 1.15)
	h._feel(0.0, 2.0, 22)
	return c


func _exit_tree() -> void:
	# the chapter was left, or something else took him: his steps are his own again
	if is_instance_valid(hero) and hero.is_inside_tree() and not hero.is_physics_processing() and _pull < 1.0:
		hero.set_physics_process(true)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero):
		queue_free()
		return
	t += delta
	var hang := edge + Vector3(-dir * OUT, -deep, 0)
	if t < DROP:
		var k := t / DROP
		var way := 1.0 - (1.0 - k) * (1.0 - k)
		hero.global_position = _from.lerp(hang, way)
		_sink = way
		return
	if _pull <= 0.0:
		if t < DROP + HANG and not (hero.input_enabled and Input.is_action_pressed("jump")):
			hero.global_position = hang + Vector3(0, -0.05 * sin((t - DROP) / HANG * PI), 0)
			return
		Audio.sfx("step", 0.05, -2.0, 0.8)
	_pull = minf(1.0, _pull + delta / PULL)
	# first up along the wall, then forward over the edge
	var rise := smoothstep(0.0, 0.86, _pull)
	var over := smoothstep(0.42, 1.0, _pull)
	hero.global_position = edge + Vector3(lerpf(-dir * OUT, dir * ON, over), lerpf(-deep, 0.02, rise), 0)
	if _pull > 0.72:
		hero._play("idle", 0.16)
	if _pull >= 1.0:
		_stand()


func _stand() -> void:
	hero.set_physics_process(true)
	hero._iframes = 0.35
	hero._was_air = false
	var stick := hero._move_input().x
	hero.velocity = Vector3(dir * 2.6 if stick * dir > 0.3 else 0.0, 0, 0)
	if hero.feet:
		hero.feet._give_v = 1.6          # up on one knee, and out of it
	Combat3D.dust(edge + Vector3(dir * ON, 0.05, 0), 0.5)
	Audio.sfx("step", 0.05, -4.0)
	up.emit()
	queue_free()


func _process_modification_with_delta(_delta: float) -> void:
	if not is_inside_tree() or not is_instance_valid(hero):
		return
	var sk := get_skeleton()
	var inv := sk.global_transform.affine_inverse()
	var hold := smoothstep(0.0, 0.5, t / DROP) * (1.0 - smoothstep(0.70, 0.95, _pull))
	var legs := smoothstep(0.2, 1.0, t / DROP) * (1.0 - smoothstep(0.86, 1.0, _pull))
	# he looks up at the edge, then leans over it
	var bow := -0.16 * _sink * (1.0 - _pull) + 0.75 * sin(PI * clampf((_pull - 0.2) / 0.8, 0.0, 1.0))
	for n in [["LowerBack", 0.45], ["Spine1", 0.55], ["Head", -0.5 if _pull > 0.3 else 0.9]]:
		var g := sk.get_bone_global_pose(_b[n[0]])
		g.basis = Basis(Vector3.RIGHT, bow * n[1]) * g.basis
		sk.set_bone_global_pose(_b[n[0]], g)
	# --- the legs: feet against the wall, then one knee on the edge and the other after it
	for k in 2:
		var side := "Left" if k == 0 else "Right"
		var out := 1.0 if k == 0 else -1.0
		var z := -dir * -out * 0.12
		var first := k == 0
		var wall := Vector3(edge.x - dir * 0.13, hero.global_position.y + (0.52 if first else 0.20), edge.z + z)
		var on := smoothstep(0.38 if first else 0.60, 0.74 if first else 0.92, _pull)
		var top := edge + Vector3(dir * (0.42 if first else 0.20), 0.09, z)
		var goal := wall.lerp(top, on) + Vector3(-dir * 0.14, 0.12, 0) * sin(PI * on)
		var foot := sk.get_bone_global_pose(_b[side + "Foot"])
		BowHold._reach(sk, _b[side + "UpLeg"], _b[side + "Leg"], _b[side + "Foot"], foot.origin.lerp(inv * goal, legs), Vector3(out * 0.25, 0.5, 1.0), 1.0)
		var g := sk.get_bone_global_pose(_b[side + "Foot"])
		var level := sk.get_bone_global_rest(_b[side + "Foot"]).basis
		g.basis = Basis(g.basis.get_rotation_quaternion().slerp((Basis(Vector3.RIGHT, lerpf(-0.75, 0.1, on)) * level).get_rotation_quaternion(), legs))
		sk.set_bone_global_pose(_b[side + "Foot"], g)
	# --- the hands on the edge
	for k in 2:
		var side := "Left" if k == 0 else "Right"
		var out := 1.0 if k == 0 else -1.0
		var grip := edge + Vector3(dir * 0.07, 0.05, -dir * -out * 0.23)
		var hand := sk.get_bone_global_pose(_b[side + "Hand"])
		BowHold._reach(sk, _b[side + "Arm"], _b[side + "ForeArm"], _b[side + "Hand"], hand.origin.lerp(inv * grip, hold), Vector3(out * 0.7, -0.5 + 0.9 * _pull, -0.5), 1.0)
		if side == "Left":
			for f in [["LeftFingerBase", 0.7], ["LeftHandFinger1", 1.1]]:
				if _b[f[0]] >= 0:
					sk.set_bone_pose_rotation(_b[f[0]], sk.get_bone_pose_rotation(_b[f[0]]) * Quaternion(Vector3.RIGHT, f[1] * hold))
	# the sword lies on the edge under his hand, point forward
	if hero.feet and hero.feet.blade_bone >= 0 and hold > 0.0:
		var g := sk.get_bone_global_pose(hero.feet.blade_bone)
		var now := (g.basis * hero.feet.blade).normalized()
		g.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(now, Vector3(-0.35, 0.10, 0.93).normalized()), hold)) * g.basis
		sk.set_bone_global_pose(hero.feet.blade_bone, g)
