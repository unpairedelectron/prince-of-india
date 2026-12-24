class_name Bhala
extends Node3D
## The spear Pratap carries on horseback. While he holds it, his sword is out
## of sight and RidePose bends his arm to it; `aim` lifts it to his ear, `fling`
## sends it. It points along its own -Z.

const LEN := 2.5
static var _mesh: ArrayMesh

var by: Hero3D
var aim := 0.0                  ## 0 carried upright at the stirrup, 1 lifted to throw
var mark := Vector3.ZERO        ## what he aims at
var flying := false
var _want := 0.0


static func give(h: Hero3D) -> Bhala:
	var b := Bhala.new()
	b.by = h
	h.get_parent().add_child(b)
	var mi := MeshInstance3D.new()
	mi.mesh = model()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(mi)
	for id in WarPrizes.ARMS:
		if WarPrizes.ARMS[id].slot == "sword":
			for m in h._model.find_children("*" + WarPrizes.ARMS[id].mesh + "*", "MeshInstance3D", true, false):
				(m as Node3D).visible = false
	h._ride.spear = 1.0
	return b


## Shaft, leaf-shaped head, brass collar and a tuft of red below it.
static func model() -> ArrayMesh:
	if _mesh:
		return _mesh
	_mesh = ArrayMesh.new()
	var turn := Basis(Vector3.RIGHT, -PI * 0.5)            # a cylinder's top looks along -Z
	for p in [[0.013, 0.017, LEN, 0.0, Color("5d3d24"), 0.0], [0.024, 0.024, 0.09, LEN * 0.5 - 0.02, Color("c79b4a"), 0.7], [0.034, 0.010, 0.11, LEN * 0.5 - 0.12, Color("8e1c12"), 0.0], [0.014, 0.010, 0.10, -LEN * 0.5, Color("9a9da3"), 0.7]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var c := CylinderMesh.new()
		c.top_radius = p[0]
		c.bottom_radius = p[1]
		c.height = p[2]
		c.radial_segments = 7
		c.rings = 1
		st.append_from(c, 0, Transform3D(turn, Vector3(0, 0, -p[3])))
		st.set_material(Projectile3D._mat(p[4], p[5], 0.6 if p[5] == 0.0 else 0.35))
		st.commit(_mesh)
	var head := SurfaceTool.new()                          # a flat leaf with a ridge
	head.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z0 := LEN * 0.5 + 0.02
	var edge := [[0.0, 0.012], [0.08, 0.043], [0.17, 0.036], [0.34, 0.0]]
	for i in edge.size() - 1:
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var a := Vector3(0, sy * 0.011 * (1.0 - edge[i][0] * 2.6), -z0 - edge[i][0])
				var b := Vector3(0, sy * 0.011 * (1.0 - edge[i + 1][0] * 2.6), -z0 - edge[i + 1][0])
				var c := Vector3(sx * edge[i + 1][1], 0, -z0 - edge[i + 1][0])
				var d := Vector3(sx * edge[i][1], 0, -z0 - edge[i][0])
				for v in ([a, b, c, a, c, d] if sx * sy < 0.0 else [a, c, b, a, d, c]):
					head.add_vertex(v)
	head.generate_normals()
	var steel := Projectile3D._mat(Color("c9ccd2"), 0.85, 0.28)
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	head.set_material(steel)
	head.commit(_mesh)
	return _mesh


func lift(at: Vector3) -> void:
	mark = at
	_want = 1.0


func lower() -> void:
	_want = 0.0


func _process(delta: float) -> void:
	if flying or not is_instance_valid(by) or by._ride == null:
		return
	aim = move_toward(aim, _want, delta * 5.0)
	by._ride.raised = aim
	var sk: Skeleton3D = by._ride.get_skeleton()
	var hand: Vector3 = sk.global_transform * by._ride.hand
	var f := by.forward()
	var up := (Vector3.UP + f * 0.32).normalized()
	var at := (mark - hand).normalized() if aim > 0.0 else f
	var d := up.slerp(at, smoothstep(0.0, 1.0, aim))
	global_position = hand + d * lerpf(0.25, 0.12, aim)
	_point(d)


func _point(d: Vector3) -> void:
	look_at(global_position + d, Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT)


## Out of his hand and to `at` in `secs`; `then` is called when it arrives.
func fling(at: Vector3, secs: float, then: Callable) -> void:
	flying = true
	by._ride.cast = 1.0
	Audio.sfx("swing_heavy", 0.05, -1.0, 0.85)
	var from := global_position
	var tw := create_tween()
	tw.tween_method(func(k: float):
		var was := global_position
		global_position = from.lerp(at, k) + Vector3(0, sin(k * PI) * 0.35, 0)
		if global_position.distance_to(was) > 0.01:
			_point((global_position - was).normalized()), 0.0, 1.0, secs)
	tw.tween_callback(then)


## His hand is empty again, and his sword comes back to it.
func put_away() -> void:
	if is_instance_valid(by):
		if by._ride:
			by._ride.spear = 0.0
			by._ride.raised = 0.0
			by._ride.cast = 0.0
		by.arm()
	queue_free()
