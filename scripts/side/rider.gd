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
var row := -0.55                 ## how far behind the lane he rides
var hurdles: Array[float] = []   ## what his horse must jump
var _hop := -1.0                 ## seconds into a jump; below 0 = on the ground
var _horse: Node3D
var _hanim: AnimationPlayer
var _seat: Node3D
var _man: Node3D
var _manim: AnimationPlayer
var _pose: RidePose
var _step: HorseGait
var _pitch := 0.0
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
	r._step = HorseGait.onto(r._horse)
	r._step.trod.connect(r._tread)
	r._seat = r._horse.find_child("Seat", true, false)
	r._man = (load("res://assets/3d/cast/%s.glb" % model) as PackedScene).instantiate()
	r._man.scale = Vector3.ONE * 1.02
	r.add_child(r._man)
	PaintedLook.apply(r._man)
	if model not in ["mewar", "amar"]:
		ClearFigures.mark(r._man, ClearFigures.FOE)
	r._manim = r._man.find_child("AnimationPlayer", true, false)
	r._manim.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
	r._manim.play("idle")
	r._pose = RidePose.onto(r._man)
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
	var lift := Chetak.JUMP_V * _hop - Chetak.GRAVITY * 0.5 * _hop * _hop if _hop >= 0.0 else 0.0
	position = Vector3(x, level.ground_at(x, 0.0) + maxf(0.0, lift), row if not empty else minf(row, -1.5))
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
		_over_hurdles(delta)
		if _hop >= 0.0:
			_step.rest(delta)
			_lean(clampf((Chetak.JUMP_V - Chetak.GRAVITY * _hop) * 0.030, -0.09, 0.22), 9.0, delta)
			_stand()
			return
		_step.step(delta, speed)
		_pose.bob = lerpf(_pose.bob, sin(_step.phase * TAU) * 0.07 if speed > HorseGait.GALLOP_FROM else 0.0, minf(1.0, 20.0 * delta))
		_lean(atan2(level.ground_at(x + 0.6 * dir, 0.0) - level.ground_at(x - 0.6 * dir, 0.0), 1.2), 11.0, delta)
	else:
		_step.rest(delta)
		_lean(0.0, 11.0, delta)
	_stand()


## His nose goes up the slope with him.
func _lean(want: float, quick: float, delta: float) -> void:
	_pitch = lerpf(_pitch, clampf(want, -0.42, 0.42), 1.0 - exp(-quick * delta))
	_horse.basis = Basis(Vector3.RIGHT, -_pitch).scaled(Vector3.ONE * SCALE)


func _tread(at: Vector3, front: bool) -> void:
	Audio.sfx("hoof", 0.06, (-7.0 if front else -9.0) - clampf(absf(x - level.hero.global_position.x) - 6.0, 0.0, 14.0) * 0.7)
	if speed > 4.5:
		Combat3D.dust(at + Vector3(0, 0.03, 0), 0.6)


func _over_hurdles(delta: float) -> void:
	if _hop >= 0.0:
		_hop += delta
		if _hop > 2.0 * Chetak.RISE:
			_hop = -1.0
			Combat3D.dust(global_position + Vector3(0.6 * dir, 0.05, 0), 1.2)
			Audio.sfx("hoof_land", 0.05, -10.0)
		return
	if speed < 4.0:
		return
	for h in hurdles:
		var d := (h - x) * dir
		if d > 0.0 and d < speed * Chetak.RISE + 0.2:
			_hop = 0.0
			_hanim.play("gallop_jump", 0.1, 1.25)
			_hanim.seek(0.25, true)
			return
