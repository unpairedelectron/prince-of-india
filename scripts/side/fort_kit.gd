class_name FortKit
extends Node3D
## The modelled fort (assets/env/fort, built by tools/environment_pipeline/
## build_fort.py). Each part becomes one mesh with one material; parts that
## repeat are drawn in batches like the scenery.

const DIR := "res://assets/env/fort/"
const KUMBHAL := "res://assets/env/kumbhal/" ## build_kumbhal.py: the great wall, gate, palace, lamp
const HILLS := "res://assets/env/hills/"     ## build_hills.py: platform, bridge, logs, sacks
const UDAI := "res://assets/env/udai/"       ## build_udai.py: boats, ghats, white houses, roofs, court
const CHAVAND := "res://assets/env/chavand/" ## build_chavand.py: palisade, mud houses, tents, a palace going up
const CHUNK := 40.0
const HEAVY := 1100                          ## triangles: from here on a part is drawn only near the screen
const HEAVY_CHUNK := 13.0
const FAR_Z := -13.0                         ## what stands behind this throws no shadow anyone could see
## colour, and what the shader should make of it (1 stone, 0.5 wood, 0.15 lime-wash, 0.04 cloth, 0 plain)
const PAVED := ["landing", "ghat", "stair", "down", "court", "pier"]
const LOOK := {
	"stone": [Color(0.51, 0.445, 0.415), 1.0],
	"trim": [Color(0.62, 0.50, 0.46), 0.9],
	"dark": [Color(0.016, 0.013, 0.014), 0.0],
	"wood": [Color(0.20, 0.115, 0.062), 0.5],
	"iron": [Color(0.13, 0.13, 0.145), 0.0],
	"gold": [Color(0.66, 0.45, 0.16), 0.0],
	"cloth": [Color(0.23, 0.155, 0.095), 0.5],
	"bamboo": [Color(0.36, 0.31, 0.15), 0.5],
	"bark": [Color(0.17, 0.125, 0.085), 0.5],
	"rope": [Color(0.38, 0.30, 0.19), 0.0],
	"thatch": [Color(0.33, 0.27, 0.15), 0.5],
	"jute": [Color(0.40, 0.31, 0.19), 0.5],
	"cut": [Color(0.50, 0.37, 0.21), 0.5],
	"lime": [Color(0.79, 0.75, 0.68), 0.15],
	"floor": [Color(0.60, 0.535, 0.45), 0.15],
	"door": [Color(0.055, 0.145, 0.155), 0.5],
	"madder": [Color(0.36, 0.050, 0.032), 0.04],
	"haldi": [Color(0.66, 0.39, 0.070), 0.04],
	"neel": [Color(0.075, 0.125, 0.33), 0.04],
	"clay": [Color(0.42, 0.195, 0.105), 0.0],
	"mud": [Color(0.50, 0.335, 0.205), 0.15],
	"canvas": [Color(0.62, 0.55, 0.43), 0.04],
}

static var _parts := {}
static var _mat: ShaderMaterial
static var photo := false:                   ## photographed stone, plaster (a later chapter, whose pictures are there)
	set(v):
		if v != photo:
			_mat = null
		photo = v
static var _noise: NoiseTexture2D

var _queue := {}


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = preload("res://shaders/fort.gdshader")
		_mat.set_shader_parameter("tex", preload("res://assets/env/wall.jpg"))
		_mat.set_shader_parameter("nrm", preload("res://assets/env/wall_n.jpg"))
		if photo:
			_mat.set_shader_parameter("tex", load("res://assets/env/photo2/wall.jpg"))
			_mat.set_shader_parameter("nrm", load("res://assets/env/photo2/wall_n.jpg"))
			_mat.set_shader_parameter("lime_tex", load("res://assets/env/photo2/plaster.jpg"))
			_mat.set_shader_parameter("cotton", preload("res://assets/3d/surface/men.png"))
			_mat.set_shader_parameter("photo", 1.0)
	return _mat


## A part of the kit as one mesh.
static func part(piece: String) -> ArrayMesh:
	if _parts.has(piece):
		return _parts[piece]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var from := DIR
	for d in [DIR, KUMBHAL, HILLS, UDAI, CHAVAND]:
		if ResourceLoader.exists(d + piece + ".glb"):
			from = d
			break
	var n: Node3D = (load(from + piece + ".glb") as PackedScene).instantiate()
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var dye := mi.mesh.surface_get_material(s).resource_name.get_slice(".", 0)
			if piece.begins_with("house_") and dye in ["neel", "haldi"]:
				continue                          # washing on the parapet, cut in two by the ledge below it
			var a := mi.mesh.surface_get_arrays(s)
			var look: Array = LOOK.get(dye, LOOK.stone)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i in ix:
				var shade := col[i].r if col.size() > i else 1.0
				var k: Color = look[0] * shade
				if dye == "dark" and nn[i].y > 0.9 and piece in PAVED:
					k = Color(0.20, 0.17, 0.145)      # dust and mortar between the slabs, not a black gap
				st.set_color(Color(k.r, k.g, k.b, look[1]))
				st.set_uv(uv[i] if uv.size() > i else Vector2.ZERO)
				st.set_normal(nn[i])
				st.add_vertex(v[i])
	n.free()
	st.index()
	st.generate_tangents()
	var m := st.commit()
	_parts[piece] = m
	return m


## One part on its own, for the things that move.
static func single(piece: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = part(piece)
	mi.material_override = material()
	return mi


func put(piece: String, p: Vector3, yaw := 0.0, s := Vector3.ONE) -> void:
	var heavy := part(piece).surface_get_array_index_len(0) > HEAVY * 3
	var key := [piece, int(floorf(p.x / (HEAVY_CHUNK if heavy else CHUNK))), p.z < FAR_Z]
	if not _queue.has(key):
		_queue[key] = []
	_queue[key].append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(s), p))


func flush() -> void:
	for key in _queue:
		var list: Array = _queue[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = part(key[0])
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = material()
		if key[2]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	_queue.clear()


static func noise() -> NoiseTexture2D:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.028
		n.fractal_octaves = 3
		_noise = NoiseTexture2D.new()
		_noise.width = 128
		_noise.height = 128
		_noise.seamless = true
		_noise.generate_mipmaps = true
		_noise.noise = n
	return _noise


static func flame(size: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.8, 1.0)
	q.center_offset = Vector3(0, 0.5, 0)
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flame.gdshader")
	m.set_shader_parameter("noise", noise())
	m.set_shader_parameter("phase", randf())
	mi.material_override = m
	mi.scale = Vector3.ONE * size
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func mist(size: Vector2) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	q.center_offset = Vector3(0, size.y * 0.5, 0)
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/mist.gdshader")
	m.set_shader_parameter("noise", noise())
	m.set_shader_parameter("phase", randf())
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
