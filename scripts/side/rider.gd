class_name Rider
extends Node3D
## A mounted man who rides at the hero along the lane: his horse, his lance-arm
## and nothing more. The level sends him (`charge`) and decides what a meeting
## of the two comes to. He has no body, so nobody can be stuck on him.

const SCALE := 0.48
const TOP := 10.5                ## m/s at full gallop

var level: SideLevel
var x := 0.0
var dir := -1.0
var speed := 0.0
var want := 0.0
var empty := false               ## the saddle is empty
var _horse: Node3D
var _hanim: AnimationPlayer
var _seat: Node3D
var _man: Node3D
var _manim: AnimationPlayer
var _pose: RidePose
var _hoof_t := 0.0
var _dust_t := 0.0
var _rear_t := 0.0


static func saddle(lv: SideLevel, model: String, at: float, facing := -1.0, coat := "black") -> Rider:
	var r := Rider.new()
	r.level = lv
	r.x = at
	r.dir = facing
	lv.add_child(r)
	r._horse = (load("res://assets/3d/chetak/chetak.glb") as PackedScene).instantiate()
	r._horse.scale = Vector3.ONE * SCALE
	r.add_child(r._horse)
	PaintedLook.apply(r._horse)
	Chetak.recolour(r._horse, coat)
	r._hanim = r._horse.find_child("AnimationPlayer", true, false)
	for a in ["gallop", "walk", "idle"]:
		r._hanim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	r._hanim.play("idle")
	r._seat = r._horse.find_child("Seat", true, false)
	r._man = (load("res://assets/3d/cast/%s.glb" % model) as PackedScene).instantiate()
	r._man.scale = Vector3.ONE * 1.02
	r.add_child(r._man)
	PaintedLook.apply(r._man)
	for mi in r._man.find_children("*skirt_*", "MeshInstance3D", true, false):
		(mi as Node3D).visible = "_rideskirt" in mi.name
	r._manim = r._man.find_child("AnimationPlayer", true, false)
	r._manim.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
	r._manim.play("idle")
	var sk: Skeleton3D = r._man.find_child("Skeleton3D", true, false)
	var blade := Combat3D.blade_of(r._man)
	r._pose = RidePose.new()
	r._pose.blade_bone = blade.get("bone", -1)
	if not blade.is_empty():
		r._pose.blade_dir = (blade.tip as Vector3).normalized()
	var hips := sk.find_bone("Hips")
	r._pose.seat = Transform3D(Basis(sk.get_bone_rest(hips).basis.get_rotation_quaternion()), sk.get_bone_rest(hips).origin)
	var a: Animation = r._manim.get_animation("idle")
	for i in a.get_track_count():
		if a.track_get_path(i).get_concatenated_subnames() == "Hips":
			if a.track_get_type(i) == Animation.TYPE_POSITION_3D:
				r._pose.seat.origin = a.position_track_interpolate(i, 0.0) * sk.motion_scale
			elif a.track_get_type(i) == Animation.TYPE_ROTATION_3D:
				r._pose.seat.basis = Basis(a.rotation_track_interpolate(i, 0.0))
	r._pose.seated = true
	sk.add_child(r._pose)
	r._stand()
	return r


## Off at a gallop, facing `d`.
func charge(d: float, pace := TOP) -> void:
	dir = d
	want = pace


func rein() -> void:
	want = 0.0


func rear() -> void:
	_hanim.play("rear", 0.1, 1.0)
	_rear_t = 1.1
	speed = 0.0
	Audio.sfx("neigh", 0.05, -2.0)


## His arm comes over as he passes.
func cut() -> void:
	_pose.cut_t = 0.0


## He is out of the saddle; the horse runs on without him.
func throw_off() -> Vector3:
	empty = true
	_man.visible = false
	return _man.global_position


func _stand() -> void:
	position = Vector3(x, level.ground_at(x, 0.0), -0.55 if not empty else -1.5)
	rotation.y = PI * 0.5 * dir
	if _seat and not empty:
		_man.global_position = _seat.global_position - Vector3(0, 1.0, 0)
		_man.global_rotation = Vector3(0, rotation.y, 0)


func _physics_process(delta: float) -> void:
	_rear_t -= delta
	if _pose.cut_t >= 0.0:
		_pose.cut_t += delta
		if _pose.cut_t > 0.8:
			_pose.cut_t = -1.0
	if _rear_t <= 0.0:
		speed = move_toward(speed, want, (14.0 if want > speed else 16.0) * delta)
		x += speed * dir * delta
		var a := "gallop" if speed > 5.0 else ("walk" if speed > 0.4 else "idle")
		if _hanim.current_animation != a:
			_hanim.play(a, 0.2)
		_hanim.speed_scale = clampf(speed / 10.0, 0.7, 1.4) if a == "gallop" else 1.0
		if a == "gallop":
			var ph := _hanim.current_animation_position / maxf(0.01, _hanim.current_animation_length)
			_pose.bob = sin(ph * TAU) * 0.07
			_hoof_t -= delta
			if _hoof_t <= 0.0:
				_hoof_t = _hanim.current_animation_length / maxf(0.1, _hanim.speed_scale) * 0.5
				Audio.sfx("hoof", 0.06, -4.0 - clampf(absf(x - level.hero.global_position.x) - 6.0, 0.0, 14.0) * 0.7)
			_dust_t -= delta
			if _dust_t <= 0.0:
				_dust_t = 0.12
				Combat3D.dust(global_position + Vector3(-0.8 * dir, 0.05, 0), 0.6)
	_stand()
