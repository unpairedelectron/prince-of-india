class_name PhotoCards
extends Node3D
## Trees, thorn bushes, grass and crags from photographs (Kling pictures, cut out
## by tools/environment_pipeline/make_photo.py). The camera only ever looks at
## the lane from the side, so an upright card is all it sees of them. Every kind
## shares one picture: a stretch of land is two draw calls, however much grows on it.

const CHUNK := 48.0
const LOW := ["grass0", "grass1", "grass2", "weed0", "fern0"]      ## too small to throw a shadow worth its cost

static var _at := {}              ## atlas -> what is where on it
static var _quad: ArrayMesh

var atlas := "res://assets/env/photo/cards"      ## its picture (.webp) and list (.json)
var tint := Color.WHITE
var mat: ShaderMaterial
var rng := RandomNumberGenerator.new()
var _queue := {}


func _read() -> Dictionary:
	if not _at.has(atlas):
		_at[atlas] = JSON.parse_string(FileAccess.get_file_as_string(atlas + ".json"))
	return _at[atlas]


## A card one metre wide and high standing on its foot, in three bands so that it can bend.
static func _card() -> ArrayMesh:
	if _quad:
		return _quad
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var a := i / 3.0
		var b := (i + 1) / 3.0
		for c in [[-0.5, a], [0.5, b], [0.5, a], [-0.5, a], [-0.5, b], [0.5, b]]:
			st.set_normal(Vector3(0, 0, 1))
			st.set_uv(Vector2(c[0] + 0.5, 1.0 - c[1]))
			st.add_vertex(Vector3(c[0], c[1], 0))
	_quad = st.commit()
	return _quad


## `h` metres high, its foot at p. `light` white is as photographed.
func add(kind: String, p: Vector3, h: float, light := Color.WHITE, flip := rng.randf() < 0.5) -> void:
	var _size: float = _read().size
	var r: Array = _read().at[kind]
	var key := [kind in LOW, int(floorf(p.x / CHUNK))]
	if not _queue.has(key):
		_queue[key] = []
	_queue[key].append([Transform3D(Basis.from_scale(Vector3(h * r[2] / r[3] * rng.randf_range(0.88, 1.18), h, 1.0)), p),
		Color((r[0] + (r[2] if flip else 0.0)) / _size, r[1] / _size, (-r[2] if flip else r[2]) / _size, r[3] / _size),
		Color(light, 0.0 if kind.begins_with("crag") or kind.begins_with("rock") or kind.begins_with("boulder") or kind.begins_with("thor") else 1.0)])


func flush() -> void:
	var m := ShaderMaterial.new()
	mat = m
	m.shader = preload("res://shaders/photo_card.gdshader")
	m.set_shader_parameter("tex", load(atlas + ".webp"))
	m.set_shader_parameter("tint", tint)
	LeafEdge.give(m, preload("res://shaders/photo_card_edge.gdshader"))
	for key in _queue:
		var list: Array = _queue[key]
		list.sort_custom(func(a, b): return a[0].origin.z > b[0].origin.z)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true
		mm.mesh = _card()
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i][0])
			mm.set_instance_custom_data(i, list[i][1])
			mm.set_instance_color(i, list[i][2])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if key[0] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)
	_queue.clear()
