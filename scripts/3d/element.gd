class_name Element
extends RefCounted
## What a blade turns to when its man is at his height: the sun for Pratap, who
## is of the sun's own house, and another for each commander. GAMEPLAY -
## FICTIONAL, all of it; the names and looks are the game's own.
##
## Everything here is drawn by two small shaders without textures, and pooled:
## a duel makes many arcs, and new nodes for each would stutter on a phone.

const KINDS := {
	"sun": {"name": "THE SUN", "kind": 0, "core": Color(1.0, 0.86, 0.36), "glow": Color(0.98, 0.42, 0.06), "tail": Color(0.74, 0.09, 0.03), "sound": 1.0},
	"sand": {"name": "THE SANDSTORM", "kind": 2, "core": Color(1.0, 0.84, 0.50), "glow": Color(0.84, 0.54, 0.20), "tail": Color(0.50, 0.25, 0.08), "sound": 0.9},
	"rain": {"name": "THE MONSOON", "kind": 1, "core": Color(0.90, 0.99, 1.0), "glow": Color(0.16, 0.55, 0.86), "tail": Color(0.03, 0.20, 0.52), "sound": 1.15},
	"ember": {"name": "THE EMBERS", "kind": 0, "core": Color(1.0, 0.52, 0.36), "glow": Color(0.90, 0.12, 0.05), "tail": Color(0.36, 0.02, 0.08), "sound": 0.85},
	"stone": {"name": "THE MOUNTAIN", "kind": 3, "core": Color(1.0, 0.74, 0.30), "glow": Color(0.52, 0.40, 0.26), "tail": Color(0.26, 0.15, 0.08), "sound": 0.7},
	"mist": {"name": "THE LAKE MIST", "kind": 4, "core": Color(0.94, 0.96, 1.0), "glow": Color(0.50, 0.62, 0.84), "tail": Color(0.26, 0.26, 0.56), "sound": 1.05},
	"storm": {"name": "THE LIGHTNING", "kind": 5, "core": Color(0.94, 0.97, 1.0), "glow": Color(0.38, 0.52, 1.0), "tail": Color(0.24, 0.12, 0.74), "sound": 1.25},
	"gale": {"name": "THE STORM", "kind": 1, "core": Color(0.92, 1.0, 0.97), "glow": Color(0.10, 0.74, 0.62), "tail": Color(0.02, 0.32, 0.34), "sound": 1.2},
	"star": {"name": "THE STARS", "kind": 6, "core": Color(1.0, 0.99, 0.90), "glow": Color(0.76, 0.83, 1.0), "tail": Color(0.34, 0.42, 0.72), "sound": 1.3},
	"night": {"name": "THE ECLIPSE", "kind": 4, "core": Color(0.60, 0.42, 1.0), "glow": Color(0.20, 0.05, 0.62), "tail": Color(0.07, 0.0, 0.30), "sound": 0.75},
}
## Steel with nothing in it; the second for a blow no shield stops.
const PLAIN := {
	"steel": {"kind": 6, "core": Color(1.0, 0.98, 0.93), "glow": Color(0.86, 0.88, 0.92), "tail": Color(0.56, 0.62, 0.72)},
	"red": {"kind": 6, "core": Color(1.0, 0.72, 0.58), "glow": Color(0.95, 0.20, 0.10), "tail": Color(0.50, 0.03, 0.03)},
}
## By the model of the man.
const OF := {"pratap": "sun", "amar": "sun", "bahlol": "sand", "salar": "rain", "kiladar": "ember", "abdulla": "stone", "faujdar": "mist", "harawal": "storm", "sultan": "night"}

## The Six Swords: how the soldiers count the emperor's six best blades. Each
## stands for one of the six commanders of the story, the last the hardest.
## GAMEPLAY - FICTIONAL: the count and the styles are invented for this game.
const SWORDS := {
	"bahlol": ["SIXTH SWORD", "the Sandstorm style", "wide slow cuts that raise the dust"],
	"kiladar": ["FIFTH SWORD", "the Ember style", "waits, and burns whoever comes"],
	"salar": ["FOURTH SWORD", "the Monsoon style", "many small quick cuts, like rain"],
	"abdulla": ["THIRD SWORD", "the Mountain style", "the blow goes into the ground"],
	"faujdar": ["SECOND SWORD", "the Lake Mist style", "the cut that is not seen"],
	"harawal": ["FIRST SWORD", "the Lightning style", "one cut, faster than the eye"],
	"sultan": ["THE NEW SWORD", "the Eclipse style", "goes dark, and comes from both sides"],
}

const POOL := 7
static var _arcs: Array = []             ## MeshInstance3D, oldest first
static var _meshes := {}
static var arcs_shown := 0               ## for the tests


static func material(id: String, trail := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/element_trail.gdshader") if trail else preload("res://shaders/element_arc.gdshader")
	paint(m, id)
	return m


static func paint(m: ShaderMaterial, id: String) -> void:
	var k: Dictionary = KINDS[id] if KINDS.has(id) else PLAIN[id]
	for p in ["kind", "core", "glow", "tail"]:
		m.set_shader_parameter(p, k[p])


## A band bent round the origin in the XY plane, `deg` of a circle, the middle of
## it looking along +X. One mesh for each measure.
static func band(deg: float, thick: float) -> ArrayMesh:
	var key := "%d_%d" % [int(deg), int(thick * 100.0)]
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := int(deg / 5.0) + 2
	for i in n + 1:
		var u := float(i) / n
		var a := deg_to_rad(deg) * (0.5 - u)
		var d := Vector3(cos(a), sin(a), 0)
		st.set_uv(Vector2(u, 0.0))
		st.add_vertex(d)
		st.set_uv(Vector2(u, 1.0))
		st.add_vertex(d * (1.0 - thick))
	_meshes[key] = st.commit()
	return _meshes[key]


## A crescent of `id` at `pos`. `turn`: how it lies (its middle looks along +X of it).
static func arc(id: String, pos: Vector3, turn: Basis, size := 1.6, deg := 200.0, secs := 0.32, power := 1.0) -> void:
	var w := Combat3D._world()
	if w == null:
		return
	arcs_shown += 1
	var mi: MeshInstance3D = null
	_arcs = _arcs.filter(func(a): return is_instance_valid(a))
	if _arcs.size() >= POOL:
		mi = _arcs.pop_front()
		if mi.has_meta("tw") and (mi.get_meta("tw") as Tween).is_valid():
			(mi.get_meta("tw") as Tween).kill()
		if mi.get_parent() != w:
			mi.reparent(w)
	else:
		mi = MeshInstance3D.new()
		mi.material_override = material(id)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(mi)
	_arcs.append(mi)
	mi.mesh = band(deg, 0.55)
	mi.visible = true
	mi.global_transform = Transform3D(turn.scaled(Vector3.ONE * size), pos)
	var m := mi.material_override as ShaderMaterial
	paint(m, id)
	m.set_shader_parameter("seed", randf() * 40.0)
	m.set_shader_parameter("power", power)
	m.set_shader_parameter("progress", 0.0)
	var tw := mi.create_tween()
	mi.set_meta("tw", tw)
	tw.tween_method(func(k: float): m.set_shader_parameter("progress", k), 0.0, 1.0, secs * 1.35)
	tw.tween_callback(func(): mi.visible = false)


## How a crescent lies for a man who looks along `dx` and cuts from above (`tilt` 0) or level (90).
static func lie(dx: float, tilt := 0.0) -> Basis:
	var b := Basis.IDENTITY if dx >= 0.0 else Basis(Vector3.UP, PI)
	return b * Basis(Vector3.RIGHT, deg_to_rad(tilt))


## Sparks, drops, sand or splinters of it.
static func spray(id: String, pos: Vector3, dir := Vector3.UP, amount := 14, hard := 1.0) -> void:
	var k: Dictionary = KINDS[id]
	var c: Color = k.core
	var e: Color = k.tail
	e.a = 0.0
	var falls := {"sun": 2.2, "ember": 1.6, "rain": -9.0, "sand": 0.6, "stone": -11.0, "mist": 0.5, "storm": 0.0, "night": 1.2}
	Combat3D._burst("el_" + id, pos, amount, 0.65, 0.075 if id != "storm" else 0.05, Combat3D._mat_spark(), Combat3D._ramp(c, e),
		Vector2(1.4, 5.0) * hard, dir, 65.0, Vector3(0, float(falls.get(id, 0.0)), 0), 2.0)
	if id == "mist" or id == "sand" or id == "night":
		Combat3D.dust(pos, 1.5 * hard)
