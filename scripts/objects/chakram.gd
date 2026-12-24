class_name Chakram
extends Area2D
## Thrown ring blade: flies out, then curves back to the thrower, striking each
## soldier at most once per pass. Cuts straight through minions.

var thrower: Node2D
var dir := 1
var damage := 22.0
var speed := 820.0
var out_time := 0.42
var _t := 0.0
var _returning := false
var _hit := {}


func _ready() -> void:
	collision_layer = 0
	collision_mask = 4
	monitoring = true
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 18.0
	cs.shape = sh
	add_child(cs)
	z_index = 5
	body_entered.connect(_on_body)


func _physics_process(delta: float) -> void:
	_t += delta
	if not _returning and _t >= out_time:
		_returning = true
		_hit.clear()
	if not is_instance_valid(thrower):
		queue_free()
		return
	if _returning:
		var to: Vector2 = (thrower.global_position + Vector2(0, -62)) - global_position
		if to.length() < 30.0:
			queue_free()
			return
		global_position += to.normalized() * speed * 1.1 * delta
	else:
		global_position.x += dir * speed * delta
	# overlapping bodies (in case one was already inside when we arrived)
	for b in get_overlapping_bodies():
		_on_body(b)
	if _t > 3.0:
		queue_free()
	queue_redraw()


func _on_body(b: Node) -> void:
	if b is Soldier and (b as Soldier).team == "imperial" and not _hit.has(b.get_instance_id()):
		_hit[b.get_instance_id()] = true
		var d := signf(b.global_position.x - global_position.x)
		Meta.add_stat("chakram_hit")
		b.take_hit({"damage": damage, "knockback": 140.0, "stagger": 0.35, "dir": d if d != 0.0 else float(dir), "source": self})
		Fx.spark(global_position, Color(1, 0.9, 0.6), 8)


func _draw() -> void:
	var a := _t * 30.0
	draw_arc(Vector2.ZERO, 14.0, 0, TAU, 24, Color("d9dde2"), 4.0)
	draw_arc(Vector2.ZERO, 9.0, 0, TAU, 20, Color("c9a14a"), 2.0)
	for i in 4:
		var v := Vector2(cos(a + i * PI * 0.5), sin(a + i * PI * 0.5))
		draw_line(v * 9.0, v * 18.0, Color("eef2f6"), 2.0)
