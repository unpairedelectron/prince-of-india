class_name PendulumBlade
extends Node2D
## Great blade swinging from a beam. Position = floor point under the pivot.
## The blade sweeps the floor between -swing and +swing; time your run under it.

var length := 230.0
var swing := 1.05            ## max angle (radians)
var period := 2.2
var phase := 0.0
var damage := 22.0
var _t := 0.0
var _cool := {}


func _ready() -> void:
	add_to_group("pendulum")
	_t = phase * period
	z_index = 2


func angle() -> float:
	return swing * sin(TAU * _t / period)


func blade_pos() -> Vector2:
	var a := angle()
	return Vector2(0, -length - 40.0) + Vector2(sin(a), cos(a)) * length


func _physics_process(delta: float) -> void:
	var prev := angle()
	_t += delta
	TrapUtil.tick(_cool, delta)
	if signf(prev) != signf(angle()) and _near():
		Audio.sfx("swing", 0.1, -8.0)
	TrapUtil.hurt_area(self, global_position + blade_pos(), 38.0, 36.0, damage, 420.0, _cool)
	queue_redraw()


func _near() -> bool:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	return p != null and absf(p.global_position.x - global_position.x) < 700.0


func _draw() -> void:
	var pivot := Vector2(0, -length - 40.0)
	draw_rect(Rect2(pivot.x - 70, pivot.y - 14, 140, 14), Color("5a3820"))
	draw_circle(pivot, 6.0, Color("8a9099"))
	var b := blade_pos()
	draw_line(pivot, b, Color("6c737b"), 4.0)
	var a := angle()
	var n := Vector2(cos(a), -sin(a))
	var d := Vector2(sin(a), cos(a))
	draw_colored_polygon(PackedVector2Array([b - n * 46.0 - d * 6.0, b + n * 46.0 - d * 6.0, b + n * 30.0 + d * 26.0, b - n * 30.0 + d * 26.0]), Color("c9ced4"))
	draw_polyline(PackedVector2Array([b - n * 30.0 + d * 26.0, b + d * 30.0, b + n * 30.0 + d * 26.0]), Color("f0f4f8"), 2.0)
