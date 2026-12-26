class_name StakeWall
extends StaticBody3D
## Sharpened stakes across the pass. Chetak jumps them; a man on foot can cut
## them down in three blows.

signal broken

const BLOWS := 3
var blows := 0


static func across(lv: SideLevel, x: float) -> StakeWall:
	var root := StakeWall.new()
	root.collision_layer = 1
	root.position = Vector3(x, lv.ground_at(x, 0.0), 0)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.8, 1.1, 2.0)
	cs.shape = sh
	cs.position.y = 0.55
	root.add_child(cs)
	var wood := Scenery.material("bark")
	for k in 7:
		var st := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.07
		cm.height = 1.6
		cm.radial_segments = 5
		st.mesh = cm
		st.material_override = wood
		st.position = Vector3(0, 0.6, -1.5 + k * 0.5)
		st.rotation.z = 0.7 if k % 2 == 0 else -0.7
		root.add_child(st)
	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.15, 0.15, 3.6)
	beam.mesh = bm
	beam.material_override = wood
	beam.position.y = 0.6
	root.add_child(beam)
	lv.add_child(root)
	return root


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
