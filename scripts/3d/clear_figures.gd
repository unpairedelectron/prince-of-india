class_name ClearFigures
extends RefCounted
## For eyes that find the men hard to tell from the land, and for small or sunlit
## screens: a bright edge round Pratap (blue) and round everyone who fights him
## (orange; those two can be told apart by nearly everybody). His own men have none.
## Off unless it is chosen in the settings; then it costs one more drawing of each man.

const HERO := Color("43b6ff")
const FOE := Color("ff7a1c")

static var _mat := {}


static func on() -> bool:
	return Game.settings.get("clear_figures", false) == true


static func mark(model: Node3D, colour: Color) -> void:
	model.set_meta("clear", colour)
	model.add_to_group("clear_figures")
	if on():
		_draw(model, true)


## Something else had the outer layer of him for a moment: it is the edge's again.
static func redraw(model: Node3D) -> void:
	if on() and model.has_meta("clear"):
		_draw(model, true)


static func refresh(tree: SceneTree) -> void:
	for m in tree.get_nodes_in_group("clear_figures"):
		_draw(m, on())


static func _draw(model: Node, yes: bool) -> void:
	var c: Color = model.get_meta("clear")
	if yes and not _mat.has(c):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/clear_edge.gdshader")
		m.set_shader_parameter("colour", c)
		_mat[c] = m
	for n in model.find_children("*", "MeshInstance3D", true, false):
		# the cloak and hair move in a shader of their own: an edge would not go with them
		var low := String(n.name).to_lower()
		if low.contains("cloak") or low.contains("hair") or low.contains("brow") or low.contains("eye"):
			continue
		(n as MeshInstance3D).material_overlay = _mat[c] if yes else null
