class_name Kites
extends MultiMeshInstance3D
## Black kites wheeling high over the fighting. Silhouettes only: a few
## triangles each, moved on slow circles.

static var _bird: ArrayMesh
var _way: Array = []              ## [centre, radius, height, turn per second, phase]
var _t := 0.0


## `n` birds over a point; `size` 1 is a wingspan of a metre and a half.
static func over(parent: Node, at: Vector3, n := 4, size := 1.7, color := Color("6d4f3c")) -> Kites:
	var k := Kites.new()
	k.position = at
	k.multimesh = MultiMesh.new()
	k.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	k.multimesh.mesh = bird()
	k.multimesh.instance_count = n
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	k.material_override = m
	k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.custom_aabb = AABB(Vector3(-16, -4, -16), Vector3(32, 12, 32))
	for i in n:
		k._way.append([Vector3(randf_range(-5, 5), randf_range(-2, 4), randf_range(-3, 3)), randf_range(5.0, 9.5), size * randf_range(0.8, 1.15), randf_range(0.30, 0.44) * (1.0 if randf() < 0.7 else -1.0), randf() * TAU])
	parent.add_child(k)
	return k


static func bird() -> ArrayMesh:
	if _bird:
		return _bird
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# flies along -Z: a slim body, long wings bent at the wrist, a forked tail
	var half := [[Vector3(0, 0, -0.24), Vector3(0.045, 0.02, -0.06), Vector3(0, 0, 0.10)],
		[Vector3(0.03, 0.01, -0.13), Vector3(0.36, 0.07, -0.19), Vector3(0.03, 0.01, 0.06)],
		[Vector3(0.36, 0.07, -0.19), Vector3(0.32, 0.06, 0.03), Vector3(0.03, 0.01, 0.06)],
		[Vector3(0.36, 0.07, -0.19), Vector3(0.75, 0.12, 0.04), Vector3(0.32, 0.06, 0.03)],
		[Vector3(0.62, 0.10, -0.03), Vector3(0.70, 0.11, 0.12), Vector3(0.46, 0.08, 0.03)],
		[Vector3(0, 0, 0.08), Vector3(0.10, 0, 0.33), Vector3(0, 0, 0.27)]]
	for t in half:
		for s in [1.0, -1.0]:
			for v: Vector3 in t:
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(v.x * s, v.y, v.z))
	_bird = st.commit()
	return _bird


func _process(delta: float) -> void:
	_t += delta
	for i in _way.size():
		var w: Array = _way[i]
		var a: float = w[4] + _t * w[3]
		var p: Vector3 = w[0] + Vector3(cos(a), 0.10 * sin(a * 0.5 + i), sin(a) * 0.8) * w[1]
		var way := Vector3(-sin(a), 0, cos(a) * 0.8) * signf(w[3])
		var b := Basis.looking_at(way, Vector3.UP) * Basis(Vector3.BACK, 0.42 * signf(w[3]) + 0.06 * sin(_t * 1.3 + i))
		multimesh.set_instance_transform(i, Transform3D(b.scaled_local(Vector3.ONE * w[2]), p))
