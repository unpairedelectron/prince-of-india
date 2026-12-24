class_name TrapUtil
extends RefCounted
## Shared hazard logic: traps hurt the player and soldiers alike, so luring
## enemies into them is a way to win (and a way to lose).


## Hits everyone (player on foot, every soldier) whose feet are within `r` of `pos`
## horizontally and `ry` vertically. `cool` is a dictionary instance_id -> time left,
## kept by the trap so one swing / burst hurts each body once.
static func hurt_area(trap: Node2D, pos: Vector2, r: float, ry: float, dmg: float, knock: float, cool: Dictionary, burn := 0.0, period := 0.8) -> void:
	var tree := trap.get_tree()
	for p in tree.get_nodes_in_group("player"):
		if p is Player and not p.is_mounted() and _inside(p.global_position, pos, r, ry) and cool.get(p.get_instance_id(), 0.0) <= 0.0:
			cool[p.get_instance_id()] = period
			var d := signf(p.global_position.x - pos.x)
			p.take_hit({"damage": dmg, "dir": d if d != 0.0 else 1.0, "knockback": knock, "unblockable": true, "source": trap})
	for s in tree.get_nodes_in_group("soldiers"):
		if s is Soldier and s.visible and s.state != Soldier.S.DEFEATED and _inside(s.global_position, pos, r, ry) and cool.get(s.get_instance_id(), 0.0) <= 0.0:
			cool[s.get_instance_id()] = period
			var d2 := signf(s.global_position.x - pos.x)
			s.take_hit({"damage": dmg * 2.0, "dir": d2 if d2 != 0.0 else 1.0, "knockback": knock, "heavy": true, "stagger": 0.6, "source": trap, "burn": burn})


static func _inside(feet: Vector2, pos: Vector2, r: float, ry: float) -> bool:
	# body spans feet .. feet - 90 px
	return absf(feet.x - pos.x) < r and pos.y > feet.y - 90.0 - ry and pos.y < feet.y + ry


static func tick(cool: Dictionary, delta: float) -> void:
	for k in cool.keys():
		cool[k] -= delta
