class_name Chetak
extends CharacterBody3D
## Chetak, Maharana Pratap's horse. A real animated horse (CC0 Quaternius
## base, re-dressed in a red-and-gold caparison) that gallops along the lane.
## The rider sits on the "Seat" marker; the player controls attack, block and
## jump, and the level controls the pace (charge, slow down, halt).

signal stumbled
signal landed

const GRAVITY := 22.0
const JUMP_V := 8.2
const SCALE := 0.48

var dir := 1.0                 ## +1 gallops right, -1 left
var target_speed := 0.0
var speed := 0.0
var rider: Hero3D
var trample := true
var wounded := false
var dead := false
var _model: Node3D
var _anim: AnimationPlayer
var _seat: Node3D
var _air := false
var _dust_t := 0.0
var _hoof_t := 0.0
var _stun := 0.0
var _bob := 0.0


func _ready() -> void:
	add_to_group("chetak")
	collision_layer = 0
	collision_mask = 1
	floor_snap_length = 0.6
	floor_max_angle = deg_to_rad(50)
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = 0.45
	sh.height = 1.4
	cs.shape = sh
	cs.position.y = 0.75
	add_child(cs)
	_model = (load("res://assets/3d/chetak/chetak.glb") as PackedScene).instantiate()
	_model.scale = Vector3.ONE * SCALE
	add_child(_model)
	PaintedLook.apply(_model, 0.018)
	_anim = _model.find_child("AnimationPlayer", true, false)
	for a in ["gallop", "walk", "idle", "idle2", "idle_headlow"]:
		if _anim.has_animation(a):
			_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_seat = _model.find_child("Seat", true, false)
	_face()
	_anim.play("idle")


func _face() -> void:
	rotation.y = PI * 0.5 * dir      # the model faces +Z; +90 degrees turns it to +X


func facing_yaw() -> float:
	return rotation.y - PI


func bob() -> float:
	return _bob


func seat_transform() -> Transform3D:
	var t := Transform3D(Basis(), global_position + Vector3(0, 1.62, 0))
	if _seat:
		t.origin = _seat.global_position - Vector3(0, 1.0, 0)
	return t


func mount(h: Hero3D) -> void:
	rider = h
	h.mount_on(self)


func dismount(at: Vector3) -> void:
	if rider:
		rider.dismount(at)
	rider = null


func set_dir(d: float) -> void:
	dir = signf(d)
	_face()


func jump() -> void:
	if is_on_floor() and _stun <= 0.0 and not _air:
		velocity.y = JUMP_V
		_air = true
		_anim.play("gallop_jump", 0.1, 1.25)
		_anim.seek(0.25, true)
		Audio.sfx("jump", 0.1, -4.0)


func hurt(amount: float) -> void:
	## Chetak is struck (barricade, spear). Stumbles and slows; the rider is jolted.
	_stun = 0.7
	speed *= 0.35
	_anim.play("hit_l" if randf() < 0.5 else "hit_r", 0.08)
	Audio.sfx("hurt", 0.1, -2.0)
	if rider:
		rider.take_hit({"damage": amount, "dir": Vector3(-dir, 0, 0), "unblockable": true})
	stumbled.emit()


func _physics_process(delta: float) -> void:
	_stun = maxf(0.0, _stun - delta)
	var want := target_speed if _stun <= 0.0 else target_speed * 0.3
	speed = move_toward(speed, want, (9.0 if want > speed else 14.0) * delta)
	velocity.x = speed * dir
	velocity.z = 0.0
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	move_and_slide()
	if not is_nan(Hero3D.lane):
		global_position.z = Hero3D.lane
	# blocked by something solid in front (barricade): stumble
	if is_on_wall() and speed > 4.0 and _stun <= 0.0:
		hurt(12.0)
	if _air and is_on_floor() and velocity.y <= 0.01:
		_air = false
		Combat3D.dust(global_position + Vector3(0.6 * dir, 0.05, 0), 1.4)
		Audio.sfx("land", 0.1, -2.0)
		landed.emit()
	_animate(delta)
	if trample and speed > 6.0:
		_trample()


func _animate(delta: float) -> void:
	if dead:
		_bob = 0.0
		return
	if _air or _stun > 0.0:
		_bob = lerpf(_bob, 0.0, 8.0 * delta)
		return
	var a := "idle"
	var sc := 1.0
	if speed > 5.5:
		a = "gallop"
		sc = clampf(speed / 10.0, 0.7, 1.4)
	elif speed > 0.4:
		a = "walk"
		sc = clampf(speed / 2.2, 0.6, 1.6)
	if _anim.current_animation != a:
		_anim.play(a, 0.25, sc)
	_anim.speed_scale = sc
	# saddle bounce for the rider, timed to the gait
	var ph := _anim.current_animation_position / maxf(0.01, _anim.current_animation_length)
	var amp := 0.07 if a == "gallop" else (0.03 if a == "walk" else 0.0)
	_bob = sin(ph * TAU * (1.0 if a == "gallop" else 2.0)) * amp
	if a == "gallop":
		_dust_t -= delta
		if _dust_t <= 0.0:
			_dust_t = 0.12
			Combat3D.dust(global_position + Vector3(-0.8 * dir, 0.05, 0), 0.5)
		_hoof_t -= delta
		if _hoof_t <= 0.0:
			_hoof_t = _anim.current_animation_length / maxf(0.1, sc) * 0.5
			Audio.sfx("land", 0.25, -14.0)


func _trample() -> void:
	for f in get_tree().get_nodes_in_group("foe3d"):
		if not f.alive() or f.has_meta("trampled"):
			continue
		var d: Vector3 = f.global_position - global_position
		if absf(d.y) > 1.2:
			continue
		if d.x * dir > -0.2 and d.x * dir < 1.5:
			f.set_meta("trampled", true)
			var heavy: bool = f.archetype in ["minion", "archer", "musket"]
			f.take_hit({"damage": 60.0 if heavy else 25.0, "heavy": true, "dir": Vector3(dir, 0.3, 0), "source": rider if rider else self})
			Combat3D.impact(f.global_position + Vector3(0, 1.1, 0), Vector3(-dir, 0, 0))
			Audio.sfx("heavy", 0.1, -2.0)
			if not heavy and f.alive():
				hurt(6.0)      # a soldier who stands his ground costs Chetak his stride
			get_tree().create_timer(1.0, false).timeout.connect(func():
				if is_instance_valid(f): f.remove_meta("trampled"))


func play_rear() -> void:
	_anim.play("rear", 0.1, 0.9)
	Audio.sfx("hurt", 0.1, -6.0)


func collapse() -> void:
	target_speed = 0.0
	speed = 0.0
	trample = false
	dead = true
	_anim.play("death", 0.3, 0.6)
