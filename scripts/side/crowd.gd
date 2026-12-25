class_name Crowd
extends Node3D
## The battle beyond the lane: men of both sides fighting in pairs, one drawing
## call for each stretch of the field. Each looks at the man he fights, and one
## guards while the other cuts. The pictures: tools/crowd/crowd_atlas.gd.

const SIZE := Vector2(3.0, 2.4)
const STRETCH := 48.0

static var _quad: QuadMesh

var level: SideLevel
var count := 0
var _men: Array = []             ## [position, row, phase, speed, turned, size]
var _mat: ShaderMaterial


static func over(l: SideLevel, light := Color.WHITE) -> Crowd:
	var c := Crowd.new()
	c.level = l
	l.add_child(c)
	c._mat = ShaderMaterial.new()
	c._mat.shader = preload("res://shaders/crowd.gdshader")
	c._mat.set_shader_parameter("men", preload("res://assets/env/crowd.webp"))
	c._mat.set_shader_parameter("light", light)
	return c


func _put(x: float, z: float, row: int, phase: float, speed: float, turned: bool, s: float) -> void:
	_men.append([Vector3(x, level.ground_at(x, z), z), row, phase, speed, turned, s])


## Two men at each other's throat, he of Mewar on either side.
func pair(x: float, z: float) -> void:
	var foe := 2 if randf() < 0.34 else 1
	var ours_left := randf() < 0.65
	var phase := randf()
	var speed := randf_range(0.46, 0.6)
	var apart := randf_range(0.72, 0.86)
	_put(x - apart, z, 0 if ours_left else foe, phase, speed, false, randf_range(0.96, 1.04))
	_put(x + apart, z + 0.02, foe if ours_left else 0, phase + 0.5, speed, true, randf_range(0.96, 1.04))


func fallen(x: float, z: float) -> void:
	_put(x, z, 3, randf(), 0.0, randf() < 0.5, 1.0)


## A knot of fighting around `x`: `n` pairs and those who fell there.
func melee(x: float, z: float, n: int, wide := 8.0, deep := 5.0) -> void:
	var taken: Array[Vector2] = []
	for i in n:
		for tries in 12:
			var p := Vector2(x + randf_range(-wide, wide), z + randf_range(-deep, deep) * 0.5)
			if taken.all(func(t: Vector2): return absf(t.x - p.x) > 3.0 or absf(t.y - p.y) > 1.2):
				taken.append(p)
				pair(p.x, p.y)
				break
	for i in n / 3:
		fallen(x + randf_range(-wide, wide), z + randf_range(-deep, deep) * 0.5 + 0.4)


## One mesh for each stretch, the farthest men first.
func flush() -> void:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = SIZE
		_quad.center_offset = Vector3(0, SIZE.y * 0.5 - 0.1, 0)
	var by := {}
	for m in _men:
		var k := floori(m[0].x / STRETCH)
		if not by.has(k):
			by[k] = []
		by[k].append(m)
	for k in by:
		var men: Array = by[k]
		men.sort_custom(func(a, b): return a[0].z < b[0].z)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _quad
		mm.instance_count = men.size()
		for i in men.size():
			var m: Array = men[i]
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * m[5]), m[0]))
			mm.set_instance_custom_data(i, Color(m[1], fposmod(m[2], 1.0), m[3], 1.0 if m[4] else 0.0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	count += _men.size()
	_men.clear()
