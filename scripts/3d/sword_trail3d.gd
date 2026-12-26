class_name SwordTrail3D
extends MeshInstance3D
## Motion trail behind a blade: a ribbon between the hilt and tip positions of
## the last few physics frames, fading out towards the oldest. Drawn in world
## space (top_level) so it stays where the steel passed.

const MAX_SAMPLES := 9

var color := Color(1, 0.9, 0.6)
var inner := 0.55            ## how far down the blade the light reaches (1 = only the tip)
var strength := 0.6
var _samples: Array = []     ## [hilt, tip] pairs, newest last
var element := ""            ## "" = plain light; else one of Element.KINDS
var _im := ImmediateMesh.new()
var _plain: Material
var _made := {}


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
	_plain = m
	material_override = m


func take_up(id: String) -> void:
	if id == element:
		return
	element = id
	if id != "" and not _made.has(id):
		_made[id] = Element.material(id, true)
	material_override = _made[id] if id != "" else _plain


func push(hilt: Vector3, tip: Vector3) -> void:
	_samples.append([hilt, tip])
	if _samples.size() > (MAX_SAMPLES if element == "" else MAX_SAMPLES + 5):
		_samples.pop_front()
	_rebuild()


func fade() -> void:
	if _samples.is_empty():
		return
	_samples.pop_front()
	_rebuild()


## The path of the tip is curved: joining the samples with straight lines
## showed as large flat triangles, so points between them are interpolated.
func _rebuild() -> void:
	_im.clear_surfaces()
	var n := _samples.size()
	if n < 3:
		return
	const STEPS := 5
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in n - 1:
		var p: Array = _samples[maxi(i - 1, 0)]
		var a: Array = _samples[i]
		var b: Array = _samples[i + 1]
		var q: Array = _samples[mini(i + 2, n - 1)]
		for k in STEPS + (1 if i == n - 2 else 0):
			var u := float(k) / STEPS
			var hilt: Vector3 = (a[0] as Vector3).cubic_interpolate(b[0], p[0], q[0], u)
			var tip: Vector3 = (a[1] as Vector3).cubic_interpolate(b[1], p[1], q[1], u)
			var age := (i + u) / float(n - 1)
			if element != "":                 # a broad band that licks out past the point
				var out := (tip - hilt) * 0.30
				_im.surface_set_uv(Vector2(1.0 - age, 0.0))
				_im.surface_add_vertex(hilt.lerp(tip, 0.12))
				_im.surface_set_uv(Vector2(1.0 - age, 1.0))
				_im.surface_add_vertex(tip + out)
				continue
			_im.surface_set_color(Color(color.r, color.g, color.b, 0.0))
			_im.surface_add_vertex(hilt.lerp(tip, lerpf(0.97, inner, age)))   # tapers to a point behind
			_im.surface_set_color(Color(color.r, color.g, color.b, strength * age * age))
			_im.surface_add_vertex(tip)
	_im.surface_end()
