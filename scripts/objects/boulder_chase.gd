class_name BoulderChase
extends Node2D
## A great boulder released behind the player when they cross `start_x`.
## It rolls right faster than a run, slower than a sprint, crushing soldiers in
## its path, and drops into the gorge at `end_x`. Touching it means defeat.

signal crushed_player

var start_x := 0.0
var end_x := 0.0
var floor_y := 0.0
var radius := 120.0
var speed := 300.0
var active := false
var done := false
var _x := 0.0
var _y_off := 0.0
var _vy := 0.0
var _angle := 0.0


func _ready() -> void:
	add_to_group("boulder")
	z_index = 4
	reset()


func reset() -> void:
	active = false
	done = false
	_x = start_x - 700.0
	_y_off = 0.0
	_vy = 0.0
	visible = false


func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if not active and not done and p and p.global_position.x > start_x and p.global_position.x < end_x:
		active = true
		visible = true
		_x = p.global_position.x - 640.0
		CameraRig.shake_global(8.0)
		Audio.sfx("gate", 0.0, 4.0)
	if not active:
		return
	_x += speed * delta
	_angle += speed * delta / radius
	CameraRig.shake_global(2.0)
	if _x > end_x:
		_vy += 2000.0 * delta
		_y_off += _vy * delta
		if _y_off > 900.0:
			active = false
			done = true
			visible = false
	else:
		if p and not p.is_mounted() and p.state != Player.State.DEAD and absf(p.global_position.x - _x) < radius * 0.8 and p.global_position.y > floor_y - radius * 2.0:
			p.fall_damage(9999.0)
			crushed_player.emit()
		for s in get_tree().get_nodes_in_group("soldiers"):
			if s is Soldier and s.visible and s.state != Soldier.S.DEFEATED and absf(s.global_position.x - _x) < radius * 0.8:
				s.take_hit({"damage": 9999.0, "dir": 1.0, "knockback": 600.0, "heavy": true, "source": self})
	global_position = Vector2(_x, floor_y + _y_off)
	queue_redraw()


func _draw() -> void:
	var c := Vector2(0, -radius)
	draw_circle(c + Vector2(0, radius * 0.95), radius * 0.9, Color(0, 0, 0, 0.0))
	draw_circle(c, radius, Color("8a7058"))
	for i in 6:
		var a := _angle + i * TAU / 6.0
		draw_line(c + Vector2(cos(a), sin(a)) * radius * 0.3, c + Vector2(cos(a + 0.4), sin(a + 0.4)) * radius * 0.85, Color("5e4a38"), 5.0)
	draw_arc(c, radius, 0, TAU, 40, Color("4a3a2a"), 4.0)
