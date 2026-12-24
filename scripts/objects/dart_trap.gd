class_name DartTrap
extends Node2D
## Pressure plate in the floor; stepping on it makes a wall launcher (placed
## ahead) click, then fire a fan of darts along the floor toward the plate.
## Position = plate centre on the floor. Soldiers can trigger it too.

var launcher_dx := 520.0     ## launcher offset (darts fly from there back over the plate)
var damage := 12.0
var _armed := true
var _click := -1.0
var _cool := 0.0
var _darts: Array = []       # [pos, vx]
var _hits := {}


func _ready() -> void:
	add_to_group("darttrap")
	z_index = 3


func _physics_process(delta: float) -> void:
	_cool = maxf(0.0, _cool - delta)
	if _armed and _cool <= 0.0 and _pressed():
		_armed = false
		_click = 0.45
		Audio.sfx("ui", 0.0, 0.0)
	if _click > 0.0:
		_click -= delta
		if _click <= 0.0:
			_hits.clear()
			for h in [-26.0, -58.0, -86.0]:
				_darts.append([Vector2(launcher_dx, h), -900.0 * signf(launcher_dx)])
			Audio.sfx("bow", 0.1, -2.0)
			_cool = 1.6
	var keep := []
	for d in _darts:
		d[0].x += d[1] * delta
		var world: Vector2 = global_position + d[0]
		for b in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("soldiers"):
			if not is_instance_valid(b) or _hits.has(b.get_instance_id()):
				continue
			if b is Player and b.is_mounted():
				continue
			if b is Soldier and (b.state == Soldier.S.DEFEATED or not b.visible):
				continue
			var bp: Vector2 = b.global_position
			if absf(bp.x - world.x) < 18.0 and world.y < bp.y and world.y > bp.y - 92.0:
				_hits[b.get_instance_id()] = true
				var info := {"damage": damage * (1.0 if b is Player else 2.0), "dir": signf(d[1]), "knockback": 120.0, "source": self, "stagger": 0.3}
				b.take_hit(info)
		if d[0].x > minf(launcher_dx, 0.0) - 500.0 and d[0].x < maxf(launcher_dx, 0.0) + 500.0:
			keep.append(d)
	_darts = keep
	if not _armed and _cool <= 0.0 and _click <= 0.0 and not _pressed():
		_armed = true
	queue_redraw()


func _pressed() -> bool:
	for b in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("soldiers"):
		if b is Node2D and is_instance_valid(b) and b.visible:
			if b is Player and b.is_mounted():
				continue
			var bp: Vector2 = (b as Node2D).global_position
			if absf(bp.x - global_position.x) < 34.0 and absf(bp.y - global_position.y) < 8.0:
				return true
	return false


func _draw() -> void:
	var down := not _armed
	draw_rect(Rect2(-30, -3 + (2 if down else 0), 60, 6), Color("8a7a60") if not down else Color("6a5a44"))
	draw_rect(Rect2(-30, -3, 60, 6), Color("3a2e22"), false, 1.0)
	# launcher: carved stone head with holes
	var L := Vector2(launcher_dx, 0)
	draw_rect(Rect2(L.x - 14, -110, 28, 110), Color("7a6a58"))
	for h in [-26.0, -58.0, -86.0]:
		draw_circle(L + Vector2(-10.0 * signf(launcher_dx), h), 4.0, Color("1a1412") if _click <= 0.0 else Color(1, 0.4, 0.2))
	for d in _darts:
		var p: Vector2 = d[0]
		draw_line(p, p + Vector2(18.0 * signf(launcher_dx), 0), Color("4a3a28"), 2.0)
		draw_line(p, p - Vector2(4.0 * signf(launcher_dx), 0), Color("c9ced4"), 3.0)
