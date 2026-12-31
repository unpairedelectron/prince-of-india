class_name PaintedLook
extends RefCounted
## Gives imported characters the game's shading. Materials are matched by the
## names tools/character_pipeline/tailor.py writes: skin, eye, hair, cloth,
## brocade, metal, mail, cuirass, cloak. Shader materials are shared between all copies of a
## model; only cloaks are unique (each streams at its own speed).

static var _painted: Shader = preload("res://shaders/painted.gdshader")
static var _hair: Shader = preload("res://shaders/painted_hair.gdshader")
static var _cloak: Shader = preload("res://shaders/cloak.gdshader")
static var _surf: Texture2D = preload("res://assets/3d/surface/men.png")
static var _cache := {}
static var live := false           ## rim light, reflections and relief: set by a level before it dresses anybody
static var wanted := false         ## the place is made for it (photographed land); whether it is on depends on the phone (Picture)


## Set by a level before it dresses anybody.
static func want(yes: bool) -> void:
	wanted = yes
	live = yes and Game.picture.rich()


## On or off for everybody who is dressed already: the phone cannot keep up, or it was chosen.
static func turn(on: bool, tree: SceneTree) -> void:
	live = on
	for m in _cache.values():
		m.set_shader_parameter("live", 1.0 if on else 0.0)
	for mi in tree.root.find_children("*_cloak", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).get_surface_override_material(0) as ShaderMaterial
		if m:
			m.set_shader_parameter("live", 1.0 if on else 0.0)


static func apply(root: Node, _outline_width := 0.0, _outline := false) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		_apply_mesh(mi as MeshInstance3D)


## The cloak material of a dressed model (set "stream" on it), or null.
static func cloak_of(root: Node) -> ShaderMaterial:
	for mi in root.find_children("*_cloak", "MeshInstance3D", true, false):
		return (mi as MeshInstance3D).get_surface_override_material(0)
	return null


static func _apply_mesh(mi: MeshInstance3D) -> void:
	if mi.mesh == null:
		return
	for i in mi.mesh.get_surface_count():
		var src: Material = mi.mesh.surface_get_material(i)
		if src == null:
			continue
		var kind := src.resource_name.get_slice(".", 0)
		var key := src.get_instance_id()
		var m: ShaderMaterial = _cache.get(key)
		if m == null or kind == "cloak":
			m = ShaderMaterial.new()
			var b := src as BaseMaterial3D
			m.shader = _cloak if kind == "cloak" else (_hair if kind.begins_with("hair") or (b and b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED) else _painted)
			if b:
				m.set_shader_parameter("albedo", b.albedo_color)
				if b.albedo_texture:
					m.set_shader_parameter("albedo_tex", b.albedo_texture)
			var fmt: int = mi.mesh.surface_get_format(i) if mi.mesh is ArrayMesh else 0
			m.set_shader_parameter("vertex_tint", (fmt & Mesh.ARRAY_FORMAT_COLOR) != 0)
			m.set_shader_parameter("metal", {"metal": 1.0, "cuirass": 0.5, "mail": 0.45}.get(kind, 0.0))
			m.set_shader_parameter("weave", {"cloth": 0.5, "brocade": 0.6, "mail": 1.6, "cuirass": 1.0}.get(kind, 0.0))
			m.set_shader_parameter("surf", _surf)
			m.set_shader_parameter("kind", {"cloth": 1, "brocade": 1, "metal": 2, "skin": 3}.get(kind, 0))
			if kind == "eye":
				m.set_shader_parameter("rim_strength", 0.0)
			if kind != "cloak":
				_cache[key] = m
		m.set_shader_parameter("live", 1.0 if live else 0.0)
		mi.set_surface_override_material(i, m)
		if kind.begins_with("hair") or kind == "eye":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
