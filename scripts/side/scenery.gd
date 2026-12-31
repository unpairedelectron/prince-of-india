class_name Scenery
extends Node3D
## Draws rocks, trees and grass for the 2.5D levels in batches: every prop is
## queued with add() and flush() turns them into one MultiMesh per mesh per
## 48 m of level, so hundreds of plants cost a handful of draw calls and
## anything off-screen is culled.

const CHUNK := 48.0
const DIR := "res://assets/env/props/"
const CLEAR := 0.70              ## what is left of the painted distance once the air is before it (DepthLook)

static var _meshes := {}      ## prop name -> Array of [Mesh, Transform3D, kind]
static var _mats := {}
static var moss := Color("4f6a2c")
static var photo := false      ## stone from a photograph (set while a level is being built)

## Photographs that stand for a modelled plant: [picture, metres high, how often]; "w/" = the wet forest's own sheet.
const FOREST := {
	"teak": [["w/dhau0", 12.5, 5], ["w/mango0", 9.5, 2], ["w/creeper0", 8.0, 1]],
	"bamboo": [["w/bamboo0", 7.8, 1]],
	"dhok": [["w/palash0", 4.6, 3], ["w/mango0", 5.4, 2], ["w/bush1", 2.4, 2], ["w/creeper0", 4.6, 1]],
	"dhok3": [["w/bush1", 1.6, 4], ["w/bush0", 1.3, 1]],
	"shrub": [["w/bush1", 1.5, 5], ["w/bush0", 1.3, 1], ["w/reed0", 1.7, 1], ["w/fern0", 1.2, 2]],
	"thor": [["w/bush0", 1.5, 2], ["w/bush1", 1.5, 2]],
	"fern": [["w/fern0", 0.80, 5], ["w/weed0", 0.55, 2]],
	"grass": [["w/grass0", 0.95, 4], ["w/grass1", 0.50, 4], ["w/grass2", 0.90, 1], ["w/reed0", 1.25, 1]],
	"grasstall": [["w/grass0", 1.05, 6], ["w/grass2", 1.15, 1], ["w/reed0", 1.15, 2]],
	"crag": [["w/crag0", 5.6, 3], ["w/crag1", 6.4, 1]],
}
## After the rains, on the dry side of the hills: green and straw together.
const AUTUMN := {
	"teak": [["w/dhau0", 11.0, 3], ["w/mango0", 9.0, 3], ["dhok0", 7.0, 2]],
	"bamboo": [["w/bamboo0", 7.6, 1]],
	"dhok": [["dhok0", 4.8, 3], ["dhok1", 4.4, 3], ["w/palash0", 4.4, 2], ["bush0", 2.6, 2], ["w/bush1", 2.2, 1]],
	"dhok3": [["bush0", 1.7, 2], ["bush1", 1.6, 2], ["w/bush1", 1.6, 2], ["bush2", 1.3, 1]],
	"neem": [["w/mango0", 5.6, 3], ["w/palash0", 5.0, 1]],
	"shrub": [["w/bush1", 1.5, 2], ["bush1", 1.6, 2], ["w/bush0", 1.4, 1]],
	"thor": [["thor0", 2.0, 3], ["thor1", 1.5, 2]],
	"fern": [["w/weed0", 0.55, 2], ["w/fern0", 0.70, 1], ["w/grass0", 0.80, 1]],
	"grass": [["grass1", 0.62, 3], ["w/grass0", 0.80, 3], ["w/grass1", 0.45, 3], ["grass2", 0.55, 2], ["w/grass2", 0.85, 1], ["reed0", 1.10, 1]],
	"crag": [["crag0", 7.4, 3], ["w/crag0", 5.4, 1], ["crag1", 7.0, 1]],
}
static var grows := {}         ## FOREST or AUTUMN while such a level is played; else plants are models
## The wet forest's plants on the dry side of the hills: the green goes out of them.
const SERE := Color(1.10, 0.86, 0.62)
const SERE_TREE := Color(1.02, 0.92, 0.78)
const SERE_PALASH := Color(0.74, 0.52, 0.56)      ## its photograph is a far brighter green than its neighbours'
static var card_tint := Color.WHITE
static var _lit: Array[ShaderMaterial] = []

var shade := 0.0               ## above 0: the photographs stay this dark (shapes at the foot of the picture)
var _cards := {}               ## sheet -> PhotoCards
var _rng := RandomNumberGenerator.new()
var leaf_tint := Color.WHITE   ## seasons: greener after the rains
var grass_tint := Color.WHITE
var wood_tint := Color.WHITE   ## the wet forest: teak, bamboo, fern, creeper
var rock_tint := Color.WHITE
var culm_tint := Color.WHITE   ## bamboo: its stems,
var cane_tint := Color(0, 0, 0, 0)   ## and its leaves (as the rest of the forest, if left alone)
var thor_tint := Color.WHITE   ## the spurge of the dry hills
var _queue := {}              ## [name, part, chunk] -> Array[Transform3D]


static func material(kind: String, tint := Color.WHITE) -> ShaderMaterial:
	var key := kind + tint.to_html() + ("p" if photo else "")
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	match kind:
		"foliage", "grass":
			# grass is everywhere and thin: lit by the corner, no shadow falls on it (a third of the hills' frame)
			m.shader = preload("res://shaders/foliage_wet.gdshader")
			m.set_shader_parameter("tex", preload("res://assets/env/props/foliage.png"))
			m.set_shader_parameter("sway", 0.012 if kind == "foliage" else 0.09)
			m.set_shader_parameter("root", 1.2 if kind == "foliage" else 0.05)
		"leaf", "fern", "cane":
			m.shader = preload("res://shaders/foliage_wet.gdshader")
			m.set_shader_parameter("tex", preload("res://assets/env/props/leaves.png"))
			m.set_shader_parameter("sway", 0.045 if kind == "fern" else 0.010)
			m.set_shader_parameter("root", 2.0 if kind == "leaf" else 0.1)
		_:
			m.shader = preload("res://shaders/rock.gdshader")
			m.set_shader_parameter("tex", preload("res://assets/env/cliff.jpg"))
			m.set_shader_parameter("nrm", preload("res://assets/env/cliff_n.jpg"))
			if photo and kind in ["rock", "cliff"]:
				m.set_shader_parameter("tex", load("res://assets/env/photo/rock.jpg"))
				m.set_shader_parameter("nrm", load("res://assets/env/photo/rock_n.jpg"))
				m.set_shader_parameter("dust", Color("7d6038"))
				m.set_shader_parameter("tint", Color(tint.r * 0.62, tint.g * 0.60, tint.b * 0.58))      # the photograph is paler than the scan it stands in for
				_mats[key] = m
				return m
			if kind == "bark":
				tint *= Color(0.55, 0.47, 0.42)
				m.set_shader_parameter("dust", Color("4a3524"))
			elif kind == "mossy":              # a fallen trunk, green on top
				tint *= Color(0.42, 0.38, 0.31)
				m.set_shader_parameter("dust", Color("4d6428"))
			elif kind == "culm":               # bamboo stems
				tint *= Color(0.62, 0.74, 0.36)
				m.set_shader_parameter("dust", Color("6d7a35"))
			elif kind.begins_with("wreck_"):   # what a battle leaves lying: wood, iron, hide, cloth
				tint *= {"wreck_wood": Color(0.92, 0.75, 0.60), "wreck_iron": Color(0.72, 0.74, 0.80), "wreck_hide": Color(0.88, 0.50, 0.34), "wreck_cloth": Color(1.5, 0.30, 0.18),
					"wreck_field": Color(0.42, 0.80, 0.52), "wreck_trim": Color(1.75, 1.45, 0.86)}[kind]
				m.set_shader_parameter("dust", tint * Color(1.0, 0.86, 0.66))
			elif kind == "thor":               # candelabra spurge: grey-green flesh
				tint *= Color(1.05, 1.30, 0.72)
				m.set_shader_parameter("dust", Color("9ba05c"))
			elif kind == "cliff":              # wet grey rock, moss on the ledges
				m.set_shader_parameter("dust", moss)
	m.set_shader_parameter("tint", tint)
	if kind in ["foliage", "leaf", "fern", "cane"]:
		LeafEdge.give(m, preload("res://shaders/foliage_edge.gdshader"))
	_mats[key] = m
	return m


static func _load(prop: String) -> Array:
	if _meshes.has(prop):
		return _meshes[prop]
	var out := []
	var n: Node3D = (load(DIR + prop + ".glb") as PackedScene).instantiate()
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var kind := "rock"
		if prop.begins_with("grass"):
			kind = "grass"
		elif prop.begins_with("tree"):
			kind = "foliage" if String(mi.name).contains("leaves") else "bark"
		elif prop.begins_with("teak") or prop.begins_with("bamboo"):
			var teak := prop.begins_with("teak")
			kind = ("leaf" if teak else "cane") if String(mi.name).contains("leaves") else ("bark" if teak else "culm")
		elif prop.begins_with("dhok") or prop.begins_with("neem"):
			kind = "foliage" if String(mi.name).contains("leaves") else "bark"
		elif prop.begins_with("wreck") or prop.begins_with("drape") or prop.begins_with("mantlet") or prop.begins_with("ladder9") or prop.begins_with("chhatra"):
			kind = "wreck_" + String(mi.name).get_slice("_", 0)
		elif prop.begins_with("crag"):
			kind = "cliff"
		elif prop.begins_with("thor"):
			kind = "thor"
		elif prop.begins_with("fern") or prop.begins_with("shrub") or prop.begins_with("creeper"):
			kind = "fern"
		elif prop.begins_with("cliff") or prop.begins_with("falls"):
			kind = "cliff"
		elif prop.begins_with("deadwood"):
			kind = "mossy"
		out.append([_without_strays(mi.mesh) if kind == "foliage" and prop.begins_with("tree") else mi.mesh, mi.transform, kind])
	n.free()
	_meshes[prop] = out
	return out


const LINK := 0.78


## Some leaf cards hang in the air away from the crown. Leave those out.
static func _without_strays(mesh: Mesh) -> Mesh:
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var root := PackedInt32Array(range(v.size()))
	var find := func(i: int) -> int:
		while root[i] != i:
			i = root[i]
		return i
	for i in range(0, ix.size(), 3):
		for k in [1, 2]:
			var p: int = find.call(ix[i])
			root[find.call(ix[i + k])] = p
	var mid := {}
	for i in v.size():
		var r: int = find.call(i)
		var m: Array = mid.get(r, [Vector3.ZERO, 0])
		mid[r] = [m[0] + v[i], m[1] + 1]
	# cards within reach of one another form masses of leaves; tiny ones are strays
	var left := mid.keys()
	var crown := {}
	while not left.is_empty():
		var group := {left[0]: true}
		var open := [left.pop_back() if left.size() == 1 else left.pop_front()]
		while not open.is_empty():
			var r: int = open.pop_back()
			for o in left.duplicate():
				if (mid[r][0] / mid[r][1] as Vector3).distance_to(mid[o][0] / mid[o][1]) < LINK:
					group[o] = true
					left.erase(o)
					open.append(o)
		if group.size() >= 10:
			crown.merge(group)
	var keep := PackedInt32Array()
	for i in range(0, ix.size(), 3):
		if crown.has(find.call(ix[i])):
			keep.append_array([ix[i], ix[i + 1], ix[i + 2]])
	a[Mesh.ARRAY_INDEX] = keep
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


static func reset() -> void:
	photo = false
	grows = {}
	card_tint = Color.WHITE
	_lit.clear()


## The light on the photographs, from the hour of the day.
static func light(c: Color) -> void:
	card_tint = c
	for m in _lit:
		m.set_shader_parameter("tint", c)
		(m.get_meta("edge") as ShaderMaterial).set_shader_parameter("tint", c)


func _card(prop: String, p: Vector3, size: float) -> bool:
	var key := prop if grows.has(prop) else prop.trim_suffix(prop.right(1))
	if not grows.has(key):
		return false
	var n := _rng.randi() % int(grows[key].reduce(func(k, o): return k + o[2], 0))
	for o in grows[key]:
		n -= o[2]
		if n < 0:
			var wet := String(o[0]).begins_with("w/")
			if not _cards.has(wet):
				_cards[wet] = PhotoCards.new()
				_cards[wet].rng = _rng
				if wet:
					_cards[wet].atlas = "res://assets/env/photo2/forest"
				add_child(_cards[wet])
			var dry := Color.WHITE
			if wet and grows == AUTUMN:
				dry = SERE if String(o[0]).trim_prefix("w/") in PhotoCards.LOW else SERE_PALASH if o[0] == "w/palash0" else SERE_TREE
			_cards[wet].add(String(o[0]).trim_prefix("w/"), p, o[1] * size, dry * _rng.randf_range(0.84, 1.08) * (1.0 - 0.10 * smoothstep(-8.0, -30.0, p.z)))
			break
	return true


func add(prop: String, p: Vector3, s := Vector3.ONE, yaw := 0.0, tilt := 0.0) -> void:
	if not grows.is_empty() and _card(prop, p, s.y):
		return
	var t := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt) * Basis.from_scale(s), p)
	if prop.begins_with("rock") and p.z < 0.0 and p.y > -3.0:
		# nothing solid-looking may reach into the lane the fighters use
		for part in _load(prop):
			var front: float = ((t * (part[1] as Transform3D)) * (part[0] as Mesh).get_aabb()).end.z
			if front > -1.3 and p.z < -1.5:
				t.origin.z -= front + 1.3
	var key := [prop, int(floorf(p.x / CHUNK))]
	if not _queue.has(key):
		_queue[key] = []
	_queue[key].append(t)


func flush() -> void:
	for key in _queue:
		var list: Array = _queue[key]
		list.sort_custom(func(a, b): return a.origin.z > b.origin.z)     # nearest first: what it hides costs nothing
		for part in _load(key[0]):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = part[0]
			mm.instance_count = list.size()
			for i in list.size():
				mm.set_instance_transform(i, (list[i] as Transform3D) * (part[1] as Transform3D))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = material(part[2], {"foliage": leaf_tint, "grass": grass_tint, "leaf": wood_tint, "fern": wood_tint, "culm": culm_tint, "thor": thor_tint, "cane": cane_tint if cane_tint.a > 0.0 else wood_tint, "mossy": Color.WHITE}.get(part[2], rock_tint))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if part[2] in ["grass", "fern", "leaf", "cane"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			add_child(mi)
	_queue.clear()
	for c: PhotoCards in _cards.values():
		c.tint = Color(shade, shade, shade) if shade > 0.0 else card_tint
		c.flush()
		if shade <= 0.0:
			_lit.append(c.mat)


## A range of hills or a stand of trees: a strip whose ends run down into the ground.
func rise(tex: Texture2D, x: float, y: float, z: float, width: float, haze: float, mist: float, flip: bool, order: int, col: Color, mist_h := 0.35, slope := 0.30) -> MeshInstance3D:
	var s := strip(tex, x, y, z, width, haze, mist, flip, order, col, mist_h)
	(s.material_override as ShaderMaterial).set_shader_parameter("slope", slope)
	return s


## A row of strips from x to `to`, each turned round beside the last so that they
## join, with their feet on `foot(x)`.
func row(tex: Texture2D, x: float, to: float, z: float, width: float, foot: Callable, haze: float, mist: float, order: int, col: Color, mist_h := 0.35) -> Array:
	var out := []
	while x < to:
		var a: float = foot.call(x)
		var b: float = foot.call(x + width)
		var s := strip(tex, x + width * 0.5, a, z, width, haze, mist, out.size() % 2 == 1, order, col, mist_h)
		(s.material_override as ShaderMaterial).set_shader_parameter("tilt", Vector2(0.0, b - a))
		s.extra_cull_margin = absf(b - a) + 1.0
		out.append(s)
		x += width
	return out


## A backdrop strip: `width` metres across, centred on (x, z), its foot at y.
func strip(tex: Texture2D, x: float, y: float, z: float, width: float, haze: float, mist: float, flip := false, order := -10, haze_col := Color("e6b689"), mist_h := 0.35) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(width, width * tex.get_height() / tex.get_width())
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/backdrop.gdshader")
	m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("haze", haze_col)
	m.set_shader_parameter("haze_amount", 1.0 - (1.0 - haze) * CLEAR)
	m.set_shader_parameter("mist", mist)
	m.set_shader_parameter("mist_height", mist_h)
	m.set_shader_parameter("flip", flip)
	m.render_priority = order
	mi.material_override = m
	mi.position = Vector3(x, y + q.size.y * 0.5, z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi
