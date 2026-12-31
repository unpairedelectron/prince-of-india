class_name Robes
extends RefCounted
## What Pratap wears. The suns he earns open new robes: something to see, never
## something that makes him stronger. The colours are GAMEPLAY - FICTIONAL.
##
## The clothes of the model are coloured corner by corner (tailor.py), each part
## in its own hue. A robe dyes those parts once, when he is dressed; drawing him
## costs the same as before.

## suns: how many of the campaign's suns open it (days: how many duels of the day). The rest: linear colours for
## the coat, turban, sash and cloak, or none to leave a part as it is.
const ROBES := {
	"blue": {"name": "Haldighati blue", "line": "The coat he rode out in", "suns": 0},
	"kesariya": {"name": "Kesariya", "line": "Saffron, the colour of a last stand", "suns": 5,
		"coat": Color(0.62, 0.235, 0.030), "turban": Color(0.47, 0.045, 0.035), "sash": Color(0.035, 0.045, 0.16), "cloak": Color(0.32, 0.030, 0.030)},
	"peacock": {"name": "Peacock", "line": "Green and blue, as the bird of the hills", "suns": 9,
		"coat": Color(0.012, 0.155, 0.150), "turban": Color(0.80, 0.50, 0.10), "sash": Color(0.62, 0.20, 0.03), "cloak": Color(0.030, 0.050, 0.200)},
	"anar": {"name": "Pomegranate", "line": "Dark red, with an ivory turban", "suns": 13,
		"coat": Color(0.200, 0.014, 0.042), "turban": Color(0.80, 0.72, 0.56), "sash": Color(0.66, 0.42, 0.11), "cloak": Color(0.100, 0.020, 0.060)},
	"sun": {"name": "Night and sun", "line": "Black and gold, for eighteen suns", "suns": 18,
		"coat": Color(0.022, 0.017, 0.030), "turban": Color(0.78, 0.50, 0.10), "sash": Color(0.70, 0.44, 0.10), "cloak": Color(0.66, 0.285, 0.025)},
	"ivory": {"name": "Seven mornings", "line": "Ivory and vermilion, for seven days won", "suns": 0, "days": 7,
		"coat": Color(0.56, 0.485, 0.36), "turban": Color(0.66, 0.085, 0.020), "sash": Color(0.50, 0.050, 0.020), "cloak": Color(0.40, 0.028, 0.018)},
}
## The Regalia of the Sun (Gear): all in gold, worn in the ring only.
const REGALIA := {"coat": Color(0.62, 0.36, 0.050), "turban": Color(0.90, 0.62, 0.16), "sash": Color(0.42, 0.030, 0.030), "cloak": Color(0.80, 0.42, 0.045)}
## The model's own colours for these parts, as tailor.py painted them.
const OWN := {"coat": 0.1575, "turban": 0.908, "sash": 0.527, "cloak": 0.506}

static var _dyed := {}


static func open(id: String) -> bool:
	if ROBES.has(id) and ROBES[id].has("days"):
		return DayDuel.wins() >= int(ROBES[id].days)
	return ROBES.has(id) and MewarCampaign.suns_in_all() >= int(ROBES[id].suns)


static func worn() -> String:
	var id := String(Game.progress.get("robe", "blue"))
	return id if open(id) else "blue"


static func wear(id: String) -> void:
	if open(id):
		Game.progress["robe"] = id
		Game.save_game()


## Names of the robes that `now` suns open and `before` did not.
static func opened(before: int, now: int) -> Array:
	return ROBES.keys().filter(func(id): return int(ROBES[id].suns) > before and int(ROBES[id].suns) <= now)


static func picture(id: String) -> Texture2D:
	return load("res://assets/ui/robes/%s.webp" % id)


static func dress(model: Node, id := worn()) -> void:
	if not _palette(id).has("coat"):
		return
	for mi: MeshInstance3D in model.find_children("pratap_*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		if n.contains("brocade") or n.contains("cloth") or n.contains("cloak"):
			mi.mesh = _dye(mi.mesh as ArrayMesh, id, n.contains("cloak"))


static func _palette(id: String) -> Dictionary:
	return REGALIA if id == "regalia" else ROBES[id]


static func _dye(mesh: ArrayMesh, id: String, cloak: bool) -> ArrayMesh:
	var key := "%s %s" % [id, mesh.resource_path if mesh.resource_path != "" else str(mesh.get_instance_id())]
	if _dyed.has(key):
		return _dyed[key]
	var out := ArrayMesh.new()
	out.resource_name = mesh.resource_name
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		for k in c.size():
			c[k] = _new(c[k], _palette(id), cloak)
		a[Mesh.ARRAY_COLOR] = c
		var eight := (mesh.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) != 0
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if eight else 0)
		out.surface_set_material(i, mesh.surface_get_material(i))
	out.custom_aabb = mesh.custom_aabb
	_dyed[key] = out
	return out


## Which part a corner belongs to shows in its hue; how light it was painted
## there (folds, wear) is kept.
static func _new(c: Color, robe: Dictionary, cloak: bool) -> Color:
	var l := sqrt(c.r * c.r + c.g * c.g + c.b * c.b)
	if l < 0.004:
		return c
	var part := ""
	if c.b / l > 0.7:
		part = "coat"
	elif c.r / l > 0.95:
		part = "cloak" if cloak else "sash"
	elif c.r / l > 0.84 and c.b / l < 0.16:
		part = "turban"
	if part == "":
		return c
	var to: Color = robe[part]
	var k: float = l / OWN[part]
	return Color(minf(to.r * k, 1.0), minf(to.g * k, 1.0), minf(to.b * k, 1.0), c.a)
