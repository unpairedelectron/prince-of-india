class_name WarStandard
extends Node3D
## A tall standard on a man's back. While it flies, the men around it take
## heart and guard better. When he falls it goes down with him, they waver, and
## Pratap's own men take heart instead. Label: GAMEPLAY - FICTIONAL.

const HEARTENS := 9.0            ## how far along the lane his men feel it
const DISMAYS := 13.0            ## how far they feel its fall
const POLE := 2.25

static var _wood: StandardMaterial3D
static var _brass: StandardMaterial3D

var man: Foe3D
var down := false
var _sk: Skeleton3D
var _spine := -1
var _tick := 0.0
var _cloth: MeshInstance3D
var _lean := 0.0


static func give(f: Foe3D, level: Node3D, color := Color("22402c")) -> WarStandard:
	var s := WarStandard.new()
	s.name = "WarStandard"
	s.man = f
	level.add_child(s)
	s._make(color)
	f.defeated.connect(func(_f): s.fall())
	f.set_meta("standard", s)
	return s


func _make(color: Color) -> void:
	if _wood == null:
		_wood = StandardMaterial3D.new()
		_wood.albedo_color = Color("3d2a1c")
		_wood.roughness = 0.8
		_brass = StandardMaterial3D.new()
		_brass.albedo_color = Color("b98d3e")
		_brass.metallic = 0.6
		_brass.roughness = 0.4
	_sk = man._model.find_child("Skeleton3D", true, false) as Skeleton3D
	if _sk:
		_spine = _sk.find_bone("Spine1")
	var pole := CylinderMesh.new()
	pole.top_radius = 0.016
	pole.bottom_radius = 0.022
	pole.height = POLE
	pole.radial_segments = 6
	_part(pole, _wood, Vector3(0, POLE * 0.5, 0))
	var ball := SphereMesh.new()
	ball.radius = 0.055
	ball.height = 0.11
	ball.radial_segments = 8
	ball.rings = 4
	_part(ball, _brass, Vector3(0, POLE + 0.03, 0))
	var tip := CylinderMesh.new()
	tip.top_radius = 0.0
	tip.bottom_radius = 0.035
	tip.height = 0.26
	tip.radial_segments = 6
	_part(tip, _brass, Vector3(0, POLE + 0.2, 0))
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.12, 0.7)
	pm.subdivide_width = 10
	pm.subdivide_depth = 4
	pm.orientation = PlaneMesh.FACE_Z
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/flag.gdshader")
	sm.set_shader_parameter("color", color)
	sm.set_shader_parameter("emblem", Color(0.86, 0.78, 0.58))
	sm.set_shader_parameter("phase", randf() * 10.0)
	_cloth = _part(pm, sm, Vector3(0.57, POLE - 0.38, 0))
	_follow(1.0)


func _part(mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## The foot of the pole sits in a socket at his belt, behind the hip. The cloth
## streams with the wind, whichever way he turns.
func _follow(delta: float) -> void:
	var back := man.global_transform.basis.z
	var at := man.global_position + Vector3(0, 1.0, 0)
	var up := Vector3.UP
	if _sk and _spine >= 0:
		var t := _sk.global_transform * _sk.get_bone_global_pose(_spine)
		at = t.origin - Vector3(0, 0.28, 0)
		var own := t.origin - man.global_position          # how far the body leans
		up = Vector3(own.x * 0.55, maxf(own.y, 0.5), 0).normalized()
	_lean = lerpf(_lean, clampf(up.x, -0.5, 0.5), minf(1.0, delta * 9.0))
	global_position = at + Vector3(back.x * 0.2, 0, -0.14)
	rotation = Vector3(0, 0, -_lean - back.x * 0.07)


func _physics_process(delta: float) -> void:
	if down:
		return
	if not is_instance_valid(man) or not man.is_inside_tree():
		queue_free()
		return
	_follow(delta)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.4
		_hearten()


func _near(f: Foe3D, far: float) -> bool:
	return f != man and f.alive() and f.archetype != "captain" and absf(f.global_position.x - man.global_position.x) < far


func _hearten() -> void:
	for f: Foe3D in get_tree().get_nodes_in_group("foe3d"):
		if f.archetype in ["minion", "soldier", "spear"] and f != man:
			var in_reach := _near(f, HEARTENS)
			if in_reach and not f.has_meta("heart"):
				f.set_meta("heart", f.guards)
				f.guards = f._guards() + 1
			elif not in_reach and f.has_meta("heart"):
				_as_before(f)


func _as_before(f: Foe3D) -> void:
	f.guards = f.get_meta("heart")
	f.remove_meta("heart")


## Down it comes.
func fall() -> void:
	if down:
		return
	down = true
	var here := global_position
	for f: Foe3D in get_tree().get_nodes_in_group("foe3d"):
		if f.has_meta("heart"):
			_as_before(f)
		if _near(f, DISMAYS):
			var away := signf(f.global_position.x - here.x + 0.01)
			f.daunted(away, 0.35 + absf(f.global_position.x - here.x) * 0.03)
	var lv := get_parent() as SideLevel
	var floor_y := here.y - 1.0
	if lv:
		floor_y = lv.ground_at(here.x + 1.4, here.z - 0.5)
	var tw := create_tween()
	tw.tween_property(self, "rotation:z", -PI * 0.5 + 0.03, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(self, "position", Vector3(here.x + 0.2, floor_y + 0.1, here.z - 0.45), 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Audio.sfx("fall", 0.05, -4.0)
		Combat3D.dust(global_position + Vector3(1.4, 0, 0), 1.0))
	tw.tween_property(_cloth, "scale:y", 0.35, 0.5)          # the cloth sinks together
	tw.parallel().tween_property(_cloth, "position:x", 0.3, 0.5)
	if lv:
		lv.standard_down()
