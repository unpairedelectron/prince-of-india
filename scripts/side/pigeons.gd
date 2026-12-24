class_name Pigeons
extends MultiMeshInstance3D
## A few pigeons on a roof. They walk about a little; when he comes near they go
## up all at once, round, and away over the lake.

const N := 12
static var _bird: ArrayMesh
var _at: Array = []              ## [place, heading, start delay, climb]
var _t := -1.0
var _idle := 0.0


static func bird() -> ArrayMesh:
	if _bird:
		return _bird
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grey := Color(0.40, 0.42, 0.48)
	var pale := Color(0.72, 0.73, 0.76)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		for v in [a, b, c]:
			st.set_uv(Vector2(col.g, col.r - col.b))       # a grey and how warm it is: a multimesh has its own idea of vertex colour
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	# a body of eight faces, a tail, a head; then the wings
	var nose := Vector3(0, 0.09, -0.13)
	var rump := Vector3(0, 0.05, 0.13)
	var ring := [Vector3(0, 0.15, -0.02), Vector3(0.06, 0.08, -0.02), Vector3(0, 0.01, -0.01), Vector3(-0.06, 0.08, -0.02)]
	for i in 4:
		tri.call(nose, ring[i], ring[(i + 1) % 4], grey)
		tri.call(rump, ring[(i + 1) % 4], ring[i], grey)
	tri.call(rump, Vector3(0.045, 0.035, 0.22), Vector3(-0.045, 0.035, 0.22), grey.darkened(0.3))
	tri.call(Vector3(0, 0.21, -0.13), Vector3(0.03, 0.12, -0.07), Vector3(-0.03, 0.12, -0.07), grey.darkened(0.25))
	tri.call(Vector3(0, 0.215, -0.15), Vector3(0, 0.10, -0.13), Vector3(0, 0.12, -0.04), grey.darkened(0.25))
	tri.call(Vector3(0, 0.215, -0.15), Vector3(0, 0.12, -0.04), Vector3(0, 0.21, -0.08), grey.darkened(0.25))
	tri.call(Vector3(0, 0.20, -0.15), Vector3(0, 0.17, -0.145), Vector3(0, 0.18, -0.19), Color(0.62, 0.45, 0.30))
	for s in [-1.0, 1.0]:
		tri.call(Vector3(s * 0.03, 0.08, -0.08), Vector3(s * 0.19, 0.08, -0.05), Vector3(s * 0.03, 0.08, 0.07), pale)
		tri.call(Vector3(s * 0.19, 0.08, -0.05), Vector3(s * 0.33, 0.08, 0.05), Vector3(s * 0.03, 0.08, 0.07), grey)
	_bird = st.commit()
	return _bird


func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = bird()
	multimesh.instance_count = N
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/bird.gdshader")
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-30, -4, -60), Vector3(60, 40, 64))
	for i in N:
		_at.append([Vector3(randf_range(-1.9, 1.9), 0.0, randf_range(-1.7, 1.9)), randf() * TAU, randf() * 0.35, randf_range(0.8, 1.25)])
		multimesh.set_instance_custom_data(i, Color(0, randf(), 0, 0))
	_place(0.0)


func _place(delta: float) -> void:
	for i in N:
		var a: Array = _at[i]
		var p: Vector3 = a[0]
		var yaw: float = a[1]
		var t: float = _t - a[2]
		if _t < 0.0 or t <= 0.0:
			if sin(_idle * 0.9 + i * 2.1) > 0.55:          # a few steps
				a[0] += Vector3(-sin(yaw), 0, -cos(yaw)) * 0.28 * delta
				if absf(a[0].x) > 2.0 or absf(a[0].z) > 2.0:
					a[1] += PI * 0.7
			var peck := 0.5 * maxf(0.0, sin(_idle * 5.0 + i * 1.7)) * float(sin(_idle * 0.7 + i) > 0.2)
			multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -peck), p + Vector3(0, 0.02, 0)))
			continue
		var bend := 0.9 * t
		var go := Vector3(sin(1.3 - bend * 0.35 + i * 0.05), 0, -cos(1.3 - bend * 0.35 + i * 0.05))
		p += go * (3.4 * t + 1.1 * t * t) + Vector3(0, (3.2 * t - 0.16 * t * t) * a[3], 0)
		multimesh.set_instance_transform(i, Transform3D(Basis.looking_at(go + Vector3(0, 0.25, 0)), p))
		multimesh.set_instance_custom_data(i, Color(1, i / float(N), 0, 0))


func _process(delta: float) -> void:
	_idle += delta
	if _t < 0.0:
		var h := get_tree().get_first_node_in_group("hero3d") as Node3D
		if h == null or absf(h.global_position.x - global_position.x) > 26.0:
			return
		if absf(h.global_position.x - global_position.x) < 4.6 and absf(h.global_position.y - global_position.y) < 3.0:
			_t = 0.0
			Audio.sfx("dodge", 0.2, -6.0)
	else:
		_t += delta
		if _t > 6.0:
			queue_free()
			return
	_place(delta)
