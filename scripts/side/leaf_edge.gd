class_name LeafEdge
extends Object
## Leaves are cut out of their pictures with a hard edge, which on a phone's renderer no
## smoothing reaches: every bush ended in steps. A second, light pass lays the soft rim
## over the land. It goes on and off with everything else that is only for show.

static var _all: Array[WeakRef] = []


static func give(m: ShaderMaterial, shader: Shader) -> void:
	var e := ShaderMaterial.new()
	e.shader = shader
	for p in ["tex", "tint", "sway", "root"]:
		var v = m.get_shader_parameter(p)
		if v != null:
			e.set_shader_parameter(p, v)
	m.set_meta("edge", e)
	_all = _all.filter(func(w): return w.get_ref() != null)
	_all.append(weakref(m))
	m.next_pass = e if Game.picture.soft_leaves() else null


static func turn(on: bool) -> void:
	for w in _all:
		var m: ShaderMaterial = w.get_ref()
		if m:
			m.next_pass = m.get_meta("edge") if on else null
