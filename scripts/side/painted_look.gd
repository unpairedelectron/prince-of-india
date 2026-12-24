class_name PaintedLook
extends RefCounted
## Re-shades an imported model with the painted shader and an ink outline.

static var _painted: Shader = preload("res://shaders/painted.gdshader")
static var _outline: Shader = preload("res://shaders/ink_outline.gdshader")
static var _cache := {}


static func apply(root: Node, outline_width := 0.012, outline := true) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		_apply_mesh(mi as MeshInstance3D, outline_width, outline)


static func _apply_mesh(mi: MeshInstance3D, w: float, outline: bool) -> void:
	if mi.mesh == null:
		return
	var tiny := mi.get_aabb().size.length() < 0.06   # eyelashes, eyebrows: no outline
	for i in mi.mesh.get_surface_count():
		var src: Material = mi.get_active_material(i)
		var key := str(src.get_instance_id()) + ("o" if outline and not tiny else "") if src else "none"
		var m: ShaderMaterial = _cache.get(key)
		if m == null:
			m = ShaderMaterial.new()
			m.shader = _painted
			if src is BaseMaterial3D:
				var b := src as BaseMaterial3D
				m.set_shader_parameter("albedo", b.albedo_color)
				if b.albedo_texture:
					m.set_shader_parameter("albedo_tex", b.albedo_texture)
					m.set_shader_parameter("has_tex", true)
				m.set_shader_parameter("metal", b.metallic)
				if b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					m.render_priority = 1
			if outline and not tiny:
				var o := ShaderMaterial.new()
				o.shader = _outline
				o.set_shader_parameter("width", w)
				m.next_pass = o
			_cache[key] = m
		mi.set_surface_override_material(i, m)
