class_name GroundTaken
extends Node3D
## Where the enemy has been driven off, one of Pratap's men runs forward and
## drives the red standard with the sun into the earth. From here they go on.
## Label: GAMEPLAY - FICTIONAL.

const HIGH := 3.7
var _cloth: MeshInstance3D
var _hoist: Node3D
var _mat: ShaderMaterial


## `w` carries it to `at`; without a man near it is planted by itself.
static func plant(level: SideLevel, at: Vector3, w: Warrior) -> GroundTaken:
	var g := GroundTaken.new()
	level.add_child(g)
	g.global_position = at
	g._make()
	g._bring(level, w)
	return g


func _make() -> void:
	var pole := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.03
	cm.bottom_radius = 0.042
	cm.height = HIGH
	cm.radial_segments = 7
	pole.mesh = cm
	pole.material_override = Projectile3D._mat(Color("4a3322"), 0.0, 0.75)
	pole.position.y = HIGH * 0.5
	add_child(pole)
	var tip := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.0
	tm.bottom_radius = 0.05
	tm.height = 0.3
	tm.radial_segments = 6
	tip.mesh = tm
	tip.material_override = Projectile3D._mat(Color("c79b4a"), 0.7, 0.35)
	tip.position.y = HIGH + 0.13
	add_child(tip)
	_cloth = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.7, 1.06)
	pm.subdivide_width = 14
	pm.subdivide_depth = 4
	pm.orientation = PlaneMesh.FACE_Z
	_cloth.mesh = pm
	_cloth.custom_aabb = AABB(Vector3(-1.0, -1.1, -0.5), Vector3(3.0, 1.9, 1.0))
	_mat = SideLevel.standard(SideLevel.MEWAR, pm.size)
	_cloth.material_override = _mat
	_hoist = Node3D.new()                 # it opens from the pole, not from its own middle
	_hoist.position = Vector3(0.01, HIGH - 0.07, 0)
	add_child(_hoist)
	_cloth.position = Vector3(0.85, -0.53, 0)
	_hoist.add_child(_cloth)
	visible = false


func _bring(level: SideLevel, w: Warrior) -> void:
	if w:
		for i in 44:
			if is_instance_valid(w) and w.free_to_fight():         # the band would call him back
				w.go(Vector2(global_position.x - 0.45, global_position.z), 6.4)
			await get_tree().create_timer(0.05, false).timeout
			if not is_instance_valid(w) or w.fallen or absf(w.foot.x - global_position.x) < 0.8:
				break
		if is_instance_valid(w) and not w.fallen:
			w.halt()
			w.face(1.0)
			w.hail(1.5)
	visible = true
	rotation.z = 1.15
	position.y += 0.25
	_hoist.scale = Vector3(0.15, 0.6, 1.0)
	var tw := create_tween()
	tw.tween_property(self, "rotation:z", 0.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "position:y", position.y - 0.25, 0.09)
	tw.tween_callback(func():
		Combat3D.dust(global_position + Vector3(0, 0.1, 0.1), 1.3)
		Combat3D.rumble(3.0, 40)
		Audio.sfx("heavy", 0.05, -5.0, 0.8)
		Audio.sfx("nagara", 0.0, -5.0)
		level.ground_ours(self))
	tw.tween_property(_hoist, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
