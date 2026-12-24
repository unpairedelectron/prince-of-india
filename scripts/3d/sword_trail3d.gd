class_name SwordTrail3D
extends MeshInstance3D
## Motion trail behind a blade: a ribbon between the hilt and tip positions of
## the last few physics frames, fading out towards the oldest. Drawn in world
## space (top_level) so it stays where the steel passed.

const MAX_SAMPLES := 14

var color := Color(1, 0.9, 0.6)
var _samples: Array = []     ## [hilt, tip] pairs, newest last
var _im := ImmediateMesh.new()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	material_override = m


func push(hilt: Vector3, tip: Vector3) -> void:
	_samples.append([hilt, tip])
	if _samples.size() > MAX_SAMPLES:
		_samples.pop_front()
	_rebuild()


func fade() -> void:
	if _samples.is_empty():
		return
	_samples.pop_front()
	_rebuild()


func _rebuild() -> void:
	_im.clear_surfaces()
	if _samples.size() < 2:
		return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := _samples.size()
	for i in n:
		var a := float(i) / float(n - 1)
		var c := Color(color.r, color.g, color.b, 0.85 * a)
		_im.surface_set_color(Color(c.r, c.g, c.b, 0.0))
		_im.surface_add_vertex(_samples[i][0].lerp(_samples[i][1], 0.1))
		_im.surface_set_color(c)
		_im.surface_add_vertex(_samples[i][1])
	_im.surface_end()
