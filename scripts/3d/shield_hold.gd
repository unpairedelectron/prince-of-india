class_name ShieldHold
extends SkeletonModifier3D
## The dhal does the shielding. The library only has a block made with the sword,
## so the shield arm is placed over the clip: the left shoulder comes forward, the
## elbow goes out and the face of the shield is turned to the enemy, while the
## sword waits behind it. A blow that lands on it knocks the arm back.

const UP := 13.0                 ## how fast it comes up and goes down (a second)
const DOWN := 7.0

var raised := false              ## wanted
var over := 0.0                  ## 0: before the chest, 1: over the head
var k := 0.0                     ## how far up it is
var _over := 0.0
var _push := 0.0                 ## < 0 driven in by a blow, > 0 thrust out at him
var _speed := 0.0
var _left := 0.0                 ## stays up at least this long
var _b := {}
var _turn := Basis.IDENTITY      ## of the forearm: at rest the shield looks along +X
var _mesh: MeshInstance3D        ## null: part of his body, always there


## Only for those who carry one; whoever has none goes on using the sword.
static func give(model: Node) -> ShieldHold:
	var sk := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null or sk.find_bone("LeftForeArm") < 0:
		return null
	var was := sk.get_node_or_null("ShieldHold") as ShieldHold
	if was:
		return was
	var own := model.find_children("*_LeftForeArm", "MeshInstance3D", true, false)
	if own.is_empty() and not _part_of_him(sk):
		return null
	var h := ShieldHold.new()
	h.name = "ShieldHold"
	h.active = false
	sk.add_child(h)
	return h


static var _known := {}

## Is there a round thing half a metre across fixed to his forearm?
static func _part_of_him(sk: Skeleton3D) -> bool:
	var bone := sk.find_bone("LeftForeArm")
	for mi: MeshInstance3D in sk.find_children("*_metal*", "MeshInstance3D", true, false):
		var id := mi.mesh.get_rid()
		if not _known.has(id):
			_known[id] = false
			for s in mi.mesh.get_surface_count():
				var a := mi.mesh.surface_get_arrays(s)
				if a[Mesh.ARRAY_BONES] == null:
					continue
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var per: int = a[Mesh.ARRAY_BONES].size() / v.size()
				var low := INF
				var top := -INF
				for i in v.size():
					if a[Mesh.ARRAY_BONES][i * per] == bone and a[Mesh.ARRAY_WEIGHTS][i * per] > 0.99:
						low = minf(low, v[i].y)
						top = maxf(top, v[i].y)
				if top - low > 0.35:
					_known[id] = true
		if _known[id]:
			return true
	return false


func _ready() -> void:
	var sk := get_skeleton()
	for n in ["LeftArm", "LeftForeArm", "LeftHand", "FingerBase", "HandFinger1", "Spine", "Spine1", "Neck", "Head"]:
		_b[n] = sk.find_bone(("Left" if n in ["FingerBase", "HandFinger1"] else "") + n)
	var a := sk.get_bone_global_rest(_b.LeftForeArm)
	_turn = _frame(Vector3.RIGHT, sk.get_bone_global_rest(_b.LeftHand).origin - a.origin).inverse() * a.basis.orthonormalized()


## Has he still got it? It can be thrown away, or broken.
func there() -> bool:
	var own := get_skeleton().find_children("*_LeftForeArm", "MeshInstance3D", false, false)
	return own.is_empty() or own.any(func(m): return m.visible)


func raise(on := true) -> void:
	raised = on
	if on:
		active = true


## Up for a moment by itself: somebody else's blow is coming.
func flash(seconds: float) -> void:
	_left = maxf(_left, seconds)
	active = true


## A blow lands on it.
func jolt(hard := 1.0) -> void:
	_speed = -7.0 * hard
	active = true


## He drives it at the man in front of him.
func shove() -> void:
	_speed = 9.0
	_push = maxf(_push, 0.0)
	active = true


static func _frame(face: Vector3, along: Vector3) -> Basis:
	var x := face.normalized()
	var y := (along - x * along.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


func _twist(sk: Skeleton3D, bone: int, by: Basis) -> void:
	if bone >= 0:
		var g := sk.get_bone_global_pose(bone)
		g.basis = by * g.basis
		sk.set_bone_global_pose(bone, g)


func _process_modification_with_delta(delta: float) -> void:
	if not is_inside_tree():             # the chapter is being taken down: nobody left to ask
		return
	_left -= delta
	var want := raised or _left > 0.0
	k = move_toward(k, 1.0 if want else 0.0, (UP if want else DOWN) * delta)
	_over = move_toward(_over, over, 7.0 * delta)
	var step := minf(delta, 0.03)
	_speed += (-_push * 260.0 - _speed * 20.0) * step
	_push = clampf(_push + _speed * step, -1.0, 1.0)
	if k <= 0.0:
		if not want:
			active = false
			_push = 0.0
			_speed = 0.0
		return
	var sk := get_skeleton()
	if sk == null or _b.is_empty():
		return
	var w := k * k * (3.0 - 2.0 * k)
	# the picture is seen from one side: the shield is turned a little towards it
	var seen := signf((sk.global_transform.basis.inverse() * Vector3.BACK).x)
	# left shoulder forward, and his eyes stay on the enemy over the rim
	_twist(sk, _b.Spine, Basis(Vector3.UP, -0.26 * w) * Basis(Vector3.RIGHT, (0.10 - _push * 0.10) * w))
	_twist(sk, _b.Spine1, Basis(Vector3.UP, -0.22 * w))
	_twist(sk, _b.Neck, Basis(Vector3.UP, 0.44 * w) * Basis(Vector3.RIGHT, (-0.04 - 0.16 * _over) * w))
	var elbow := Vector3(0.18, -0.50 + 0.10 * _push, 0.85).lerp(Vector3(0.16, 0.92, 0.36), _over)
	elbow += Vector3(0.10, -0.25, -0.85) * maxf(0.0, -_push) + Vector3(0, 0.22, 0.25) * maxf(0.0, _push)
	var face := Vector3(0.34 * seen, 0.10 - 0.25 * _push, 0.94).lerp(Vector3(0.26 * seen, 0.90, 0.36), _over)
	var fore := face.normalized() * 0.5 + _frame(face, Vector3(-0.75, 0.66, 0.0).lerp(Vector3(-0.9, 0.1, 0.45), _over)).y * 0.866
	var a := sk.get_bone_global_pose(_b.LeftArm)
	var b := sk.get_bone_global_pose(_b.LeftForeArm)
	var q := Quaternion((b.origin - a.origin).normalized(), elbow.normalized())
	a.basis = Basis(Quaternion.IDENTITY.slerp(q, w)) * a.basis
	sk.set_bone_global_pose(_b.LeftArm, a)
	b = sk.get_bone_global_pose(_b.LeftForeArm)
	var size := b.basis.get_scale()
	var goal := (_frame(face, fore) * _turn).get_rotation_quaternion()
	b.basis = Basis(b.basis.get_rotation_quaternion().slerp(goal, w)).scaled_local(size)
	sk.set_bone_global_pose(_b.LeftForeArm, b)
	for f in [["FingerBase", 0.9], ["HandFinger1", 1.3]]:
		var i: int = _b[f[0]]
		if i >= 0:
			sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(sk.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, f[1]), w))
