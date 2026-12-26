class_name GroundCrack
extends MeshInstance3D
## Where a great blow has gone into the earth.

const LASTS := 3.2
var _t := 0.0
var _m: ShaderMaterial


static func at(level: Node, where: Vector3, wide := 3.6, hot := Color(1.0, 0.55, 0.2)) -> void:
	var c := GroundCrack.new()
	var p := PlaneMesh.new()
	p.size = Vector2(wide, wide * 0.62)
	c.mesh = p
	c._m = ShaderMaterial.new()
	c._m.shader = preload("res://shaders/crack.gdshader")
	c._m.set_shader_parameter("seed", randf())
	c._m.set_shader_parameter("hot", hot)
	c.material_override = c._m
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(c)
	c.global_position = where + Vector3(0, 0.10, 0)


func _process(delta: float) -> void:
	_t += delta
	_m.set_shader_parameter("age", _t / LASTS)
	if _t > LASTS:
		queue_free()
