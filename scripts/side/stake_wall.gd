class_name StakeWall
extends StaticBody3D
## Sharpened stakes across the pass. Chetak jumps them; a man on foot can cut
## them down in three blows.

signal broken

const BLOWS := 3
var blows := 0


func _ready() -> void:
	add_to_group("choppable")


## Struck by the sword at `at`. Leans further with each blow, then falls.
func chop(at: Vector3, dir: Vector3, heavy: bool) -> void:
	if blows >= BLOWS:
		return
	blows += 2 if heavy else 1
	Combat3D.splinters(at, -dir)
	Audio.sfx("branch", 0.12, 0.0)
	var down := blows >= BLOWS
	var tw := create_tween()
	if not down:
		tw.tween_property(self, "rotation:z", -signf(dir.x) * 0.1 * blows, 0.08)
		return
	collision_layer = 0
	remove_from_group("choppable")
	Combat3D.splinters(global_position + Vector3(0, 0.8, 0), Vector3.UP)
	Audio.sfx("crumble", 0.1, -2.0)
	broken.emit()
	tw.tween_property(self, "rotation:z", -signf(dir.x) * 1.45, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func(): Combat3D.dust(global_position + Vector3(0, 0.1, 0), 1.5))
	tw.tween_interval(1.5)
	tw.tween_property(self, "position:y", position.y - 0.6, 0.8)
	tw.tween_callback(queue_free)
