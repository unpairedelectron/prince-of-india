class_name Elephant
extends Node3D
## A war elephant of the Mughal army: a driver on its neck, a commander in the
## howdah, a banner behind him. It strikes with its trunk. The level moves it
## (`walk_to`, `act`, `leave`). It has no body: nobody can be stuck on it.
## Fighting elephants carried by both armies at Haldighati are record; how this
## one is dressed is an interpretation.

signal blow                      ## the trunk lashes out
signal settled                   ## the movement asked for by act() is over

const BLOW_AT := 1.10            ## seconds into "sweep"
const REACH := 4.7               ## from its middle to the tip of the trunk, at the blow
const STRENGTH := 200.0

var level: SideLevel
var x := 0.0
var z := 0.0
var yaw := 0.0
var speed := 0.0
var want := 0.0
var goal := NAN
## What the bar at the top shows, as for a commander on foot (see SideHud.show_boss).
var hp := STRENGTH
var max_hp := STRENGTH
var posture := 0.0
var broken := false
var display_name := "Man Singh's elephant"
var clip := ""                   ## the movement asked for, "" when it only stands or walks
var driver: Node3D
var lord: Node3D
var ducked := false
var leaving := false
var ours := false                ## Mewar has it: saffron on the pole, and Pratap himself on its neck
var instead_of_jump := Callable()
var _t := 0.0
var _struck := false
var _model: Node3D
var _anim: AnimationPlayer
var _neck: Node3D
var _howdah: Node3D
var _brow: Node3D
var _tip: Node3D
var _duck := 0.0
var _driver_ride: RidePose
var gait: ElephantGait
var down := false                  ## it has fallen
var _slope := NAN


static func bring(lv: SideLevel, at: float, facing := -1.0, mewar := false) -> Elephant:
	var e := Elephant.new()
	e.ours = mewar
	e.level = lv
	e.x = at
	e.yaw = PI * 0.5 * facing
	lv.add_child(e)
	return e


func _ready() -> void:
	_model = (load("res://assets/3d/elephant/elephant.glb") as PackedScene).instantiate()
	add_child(_model)
	PaintedLook.apply(_model)
	for mi in _model.find_children("*", "MeshInstance3D", true, false):      # his hide is not a man's skin, and his gear has no thread to show
		for i in (mi as MeshInstance3D).mesh.get_surface_count():
			var what := (mi as MeshInstance3D).mesh.surface_get_material(i).resource_name.get_slice(".", 0)
			(mi as MeshInstance3D).get_surface_override_material(i).set_shader_parameter("kind", 4 if what == "skin" else 0)
	_anim = _model.find_child("AnimationPlayer", true, false)
	for a in ["idle", "walk", "charge"]:
		_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_neck = _model.find_child("Neck", true, false)
	_howdah = _model.find_child("Howdah", true, false)
	_brow = _model.find_child("Brow", true, false)
	_tip = _model.find_child("Tip", true, false)
	if ours:
		lord = _man("bhama", 0.98)
	else:
		driver = _man("paidal", 0.96)
		for m in driver.find_children("*_weapon_*", "MeshInstance3D", true, false):
			(m as Node3D).visible = false
		_driver_ride = RidePose.onto(driver)
		_driver_ride.spread = 0.95
		lord = _man("salar", 1.0)
		_tint(lord, {"brocade": Color(1.35, 0.62, 0.42), "cloth": Color(1.25, 0.60, 0.40), "cloak": Color(1.5, 0.7, 0.4)})
	_standard()
	gait = ElephantGait.onto(self)
	gait.trod.connect(_tread)
	_anim.play("idle")
	_stand()


func _man(model: String, size: float) -> Node3D:
	var n: Node3D = (load("res://assets/3d/cast/%s.glb" % model) as PackedScene).instantiate()
	n.scale = Vector3.ONE * size
	add_child(n)
	PaintedLook.apply(n)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).lod_bias = 0.5
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false)
	ap.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
	ap.play("idle")
	return n


func _tint(n: Node3D, by: Dictionary) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		for i in (mi as MeshInstance3D).mesh.get_surface_count():
			var kind: String = (mi as MeshInstance3D).mesh.surface_get_material(i).resource_name.get_slice(".", 0)
			var m := (mi as MeshInstance3D).get_surface_override_material(i) as ShaderMaterial
			if m and by.has(kind):
				m = m.duplicate()
				m.set_shader_parameter("albedo", by[kind])
				(mi as MeshInstance3D).set_surface_override_material(i, m)


## The Mughal green at the back of the howdah.
func _standard() -> void:
	var at: Node3D = _model.find_child("Standard", true, false)
	var pole := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.025
	cm.bottom_radius = 0.035
	cm.height = 2.7
	cm.radial_segments = 6
	pole.mesh = cm
	pole.material_override = level.flat_mat(Color("4a3322"), 0.7)
	pole.position.y = 1.35
	at.add_child(pole)
	var cloth := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.3, 0.8)
	pm.subdivide_width = 10
	pm.subdivide_depth = 4
	pm.orientation = PlaneMesh.FACE_Z
	cloth.mesh = pm
	cloth.material_override = SideLevel.standard(SideLevel.MEWAR if ours else SideLevel.MUGHAL, pm.size)
	cloth.position = Vector3(0, 2.25, -0.68)       # streams back along the animal
	cloth.rotation.y = PI * 0.5
	at.add_child(cloth)


func heading() -> Vector3:
	return Vector3(sin(yaw), 0.0, cos(yaw))


func facing_yaw() -> float:          ## so that the camera knows which way is forward
	return yaw - PI


## For the man on its neck.
func seat_transform() -> Transform3D:
	return Transform3D(Basis(), _neck.global_position - Vector3(0, 0.94, 0) - heading() * 0.08)


func jump() -> void:
	if instead_of_jump.is_valid():
		instead_of_jump.call()


func brow() -> Vector3:
	return _brow.global_position


func tip() -> Vector3:                ## of its trunk
	return _tip.global_position


func alive() -> bool:                 ## it still stands in his way
	return hp > 0.0 and not leaving


## Where a spear meets the driver, and where it would meet the man behind him.
func driver_at() -> Vector3:
	return driver.global_position + Vector3(0, 1.25, 0)


func walk_to(at: float, pace := 2.3) -> void:
	goal = at
	want = pace


## One movement: "sweep", "trumpet" or "struck".
func act(a: String, blend := 0.2, brisk := 1.0) -> void:
	clip = a
	_t = 0.0
	_struck = false
	_anim.speed_scale = brisk
	_anim.play(a, blend)
	if a == "trumpet":
		Audio.sfx("trumpet", 0.05, 1.0)
	elif a == "sweep":
		Audio.sfx("rumble", 0.05, 1.0)


## Stops the movement where it is (its head held down), and lets it go on.
func hold(on: bool) -> void:
	_anim.speed_scale = 0.0 if on else 1.0


func duck(on: bool) -> void:
	ducked = on


## The driver has let go of the neck: he drops on the far side and lies there.
func driver_falls() -> void:
	if driver == null:
		return
	var man := driver
	driver = null
	var from := man.global_transform
	remove_child(man)
	level.add_child(man)
	man.global_transform = from
	_driver_ride.active = false
	var ap: AnimationPlayer = man.find_child("AnimationPlayer", true, false)
	if ap.has_animation("fall"):
		ap.play("fall", 0.1, 1.1)
	var down := Vector3(from.origin.x + 0.6, 0.0, -2.3)
	down.y = level.ground_at(down.x, down.z)
	var tw := man.create_tween()
	tw.tween_method(func(k: float):
		man.global_position = Vector3(lerpf(from.origin.x, down.x, k), lerpf(from.origin.y, down.y, k * k), lerpf(from.origin.z, down.z, k)), 0.0, 1.0, 0.75)
	tw.tween_callback(func():
		Audio.sfx("fall", 0.05, -2.0)
		Combat3D.dust(down + Vector3(0, 0.1, 0), 1.2))
	tw.tween_interval(9.0)
	tw.tween_callback(man.queue_free)


## Turns away from the lane and runs off beside it.
func leave() -> void:
	leaving = true
	goal = NAN
	clip = ""
	want = 7.6
	Audio.sfx("trumpet", 0.05, 0.0)


## It stands on the slope as the slope is, not level above it.
func _stand(delta := 0.0) -> void:
	var h := heading()
	var fore := _ground(x + h.x * 1.18, z + h.z * 1.18)
	var hind := _ground(x - h.x * 1.30, z - h.z * 1.30)
	var want_ := -atan2(fore - hind, 2.48)
	_slope = want_ if is_nan(_slope) or delta == 0.0 else lerpf(_slope, want_, minf(1.0, 6.0 * delta))
	position = Vector3(x, lerpf(hind, fore, 1.30 / 2.48), z)
	rotation = Vector3(_slope, yaw, 0)
	_seat_men()


func _ground(gx: float, gz: float) -> float:
	return level.ground_at(gx, 0.0 if absf(gz) < 2.0 else gz)


## The men on it give way to its movement, a little late.
func _seat_men() -> void:
	var rock := gait._roll.x * 1.4 if gait else 0.0
	var nod := gait._nod.x * 0.8 + _slope * 0.4 if gait else 0.0
	if driver:
		driver.global_position = _neck.global_position - Vector3(0, 0.90, 0) - heading() * 0.08
		driver.global_rotation = Vector3(nod, yaw, -rock)
	lord.global_position = _howdah.global_position + Vector3(0, -0.10 - _duck * 0.95, 0)
	lord.global_rotation = Vector3(_duck * 0.35 + nod, yaw, -rock)


## Its strength is gone: it goes down on its knees and does not get up.
func sink() -> void:
	down = true
	want = 0.0
	goal = NAN
	clip = ""
	_anim.speed_scale = 0.6
	_anim.play("idle", 0.25)
	Audio.sfx("trumpet", 0.03, 1.0, 0.78)
	gait.sink()


func rise() -> void:
	down = false
	hp = max_hp
	gait.rise()
	_stand()


## An arrow has found it.
func smart(k := 1.0) -> void:
	gait.jolt(k)
	if clip == "" and not down and randf() < 0.6:
		Audio.sfx("trumpet", 0.12, -8.0, 1.12)


func _physics_process(delta: float) -> void:
	_duck = move_toward(_duck, 1.0 if ducked else 0.0, delta * 4.5)
	if clip != "":
		_t += delta * _anim.speed_scale
		if clip == "sweep" and not _struck and _t >= BLOW_AT:
			_struck = true
			Audio.sfx("swing_heavy", 0.05, 1.0, 0.62)
			Combat3D.dust(Vector3(tip().x, level.ground_at(tip().x, 0.0) + 0.1, z + 0.2), 1.6)
			blow.emit()
		if _t >= _anim.get_animation(clip).length - 0.05:
			clip = ""
			settled.emit()
	if leaving:
		yaw = move_toward(yaw, -PI * 1.5, 1.45 * delta)       # round by the far side
		if x > level.cam.global_position.x + 23.0:     # out of the picture
			queue_free()
	if not is_nan(goal) and (goal - x) * signf(sin(yaw)) <= speed * 0.35:
		goal = NAN
		want = 0.0
	speed = move_toward(speed, want if clip == "" and not down else 0.0, (3.4 if want > speed else 5.0) * delta)
	x += heading().x * speed * delta
	z += heading().z * speed * delta
	if clip == "" and not down:
		var a := "charge" if speed > 3.6 else "idle"           # head, trunk and ears; the legs are ElephantGait's
		if _anim.current_animation != a:
			_anim.play(a, 0.35)
		_anim.speed_scale = clampf(speed / 5.6, 0.6, 1.5) if a != "idle" else 1.0 + 0.25 * speed
	_stand(delta)
	gait.tick(delta)


## A foot comes down: heard, felt, and seen in the dust.
func _tread(at: Vector3, front: bool) -> void:
	var far := absf(x - level.cam.global_position.x)
	if far > 40.0:
		return
	var hard := clampf(speed / 7.0, 0.0, 1.0)
	Audio.sfx("elephant_step", 0.08, (-3.0 if front else -5.0) + 3.0 * hard - far * 0.22)
	Combat3D.dust(at + Vector3(0, 0.05, 0.1), lerpf(0.9, 1.5, hard))
	if far < 18.0:
		Combat3D.rumble(lerpf(1.3 if front else 0.8, 2.6, hard))
