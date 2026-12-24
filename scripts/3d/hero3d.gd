class_name Hero3D
extends CharacterBody3D
## Third-person hero for the 3D mode. Realistic MakeHuman character (CC0)
## animated with CMU motion capture (see tools/character_pipeline/).
## Controls: move (WASD / left stick / touch joystick, camera-relative), run when
## pushed far, jump, dodge (i-frames), block (hold; a block just before a hit
## lands is a parry), light combo (attack1 > attack2 > attack3), heavy (hold
## attack), special (Veer meter: Tiger Dash), takedown on staggered foes.

signal health_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal veer_changed(current: float, maximum: float)
signal died

enum S { MOVE, ATTACK, HEAVY, BLOCK, DODGE, HURT, DEAD, SPECIAL }

const WALK := 2.2
const RUN := 5.6
const ACCEL := 22.0
const GRAVITY := 18.0
const JUMP := 6.2
const MAX_HP := 100.0
const MAX_ST := 100.0
const MAX_VEER := 100.0

var model_path := "res://assets/3d/characters/shivaji.glb"
var state := S.MOVE
var hp := MAX_HP
var stamina := MAX_ST
var veer := 0.0
var cam_yaw := 0.0              ## set by the camera rig every frame
var input_enabled := true
var touch_move := Vector2.ZERO  ## from the on-screen joystick
var _t := 0.0
var _combo := 0
var _queued := false
var _hit_done := false
var _iframes := 0.0
var _block_t := 0.0
var _regen := 0.0
var _model: Node3D
var _anim: AnimationPlayer
var _held_attack := 0.0


func _ready() -> void:
	add_to_group("hero3d")
	collision_layer = 2
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.875
	add_child(cs)
	var sc: PackedScene = load(model_path)
	_model = sc.instantiate()
	_model.rotation.y = PI    # MakeHuman faces +Z after glTF export; Godot forward is -Z
	add_child(_model)
	_anim = _model.find_child("AnimationPlayer", true, false)
	for a in ["idle", "walk", "run"]:
		if _anim.has_animation(a):
			_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_play("idle")


func _play(a: String, blend := 0.15, speed := 1.0) -> void:
	if _anim.current_animation != a or not _anim.is_playing():
		_anim.play(a, blend, speed)
	else:
		_anim.speed_scale = speed


func _pressed(a: String) -> bool:
	return input_enabled and Input.is_action_just_pressed(a)


func _held(a: String) -> bool:
	return input_enabled and Input.is_action_pressed(a)


func _move_input() -> Vector3:
	if not input_enabled:
		return Vector3.ZERO
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if touch_move.length() > 0.05:
		v = touch_move
	var dir := Vector3(v.x, 0, v.y).rotated(Vector3.UP, cam_yaw)
	return dir


func _physics_process(delta: float) -> void:
	_t += delta
	_iframes = maxf(0.0, _iframes - delta)
	_regen -= delta
	if _regen <= 0.0 and stamina < MAX_ST and state != S.BLOCK:
		stamina = minf(MAX_ST, stamina + 35.0 * delta)
		stamina_changed.emit(stamina, MAX_ST)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	match state:
		S.MOVE: _st_move(delta)
		S.ATTACK, S.HEAVY: _st_attack(delta)
		S.BLOCK: _st_block(delta)
		S.DODGE: _st_dodge(delta)
		S.HURT:
			_brake(delta, 12.0)
			if _t > 0.35:
				_go(S.MOVE)
		S.DEAD: _brake(delta, 12.0)
		S.SPECIAL: _st_special(delta)
	move_and_slide()


func _go(s: S) -> void:
	state = s
	_t = 0.0
	_hit_done = false


func _brake(delta: float, k: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, k * delta)
	velocity.z = move_toward(velocity.z, 0.0, k * delta)


func _face(dir: Vector3, delta: float, rate := 12.0) -> void:
	if dir.length() < 0.05:
		return
	var target := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target, minf(1.0, rate * delta))


func forward() -> Vector3:
	return -global_transform.basis.z


func _st_move(delta: float) -> void:
	var dir := _move_input()
	var mag := minf(1.0, dir.length())
	var speed := RUN if mag > 0.7 else WALK
	var want := dir.normalized() * speed * mag if mag > 0.05 else Vector3.ZERO
	velocity.x = move_toward(velocity.x, want.x, ACCEL * delta)
	velocity.z = move_toward(velocity.z, want.z, ACCEL * delta)
	_face(dir, delta)
	var hs := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor():
		_play("jump", 0.2)
	elif hs > 3.5:
		_play("run", 0.2, hs / RUN)
	elif hs > 0.3:
		_play("walk", 0.2, maxf(0.6, hs / WALK))
	else:
		_play("idle", 0.25)
	if _pressed("jump") and is_on_floor():
		velocity.y = JUMP
		_play("jump", 0.1)
	if _held("attack"):
		_held_attack += delta
	if _pressed("attack"):
		_held_attack = 0.0
		var f := _finish_target()
		if f:
			f.finish(self)
			veer = minf(MAX_VEER, veer + 15.0)
			veer_changed.emit(veer, MAX_VEER)
			_start_attack(2)
		else:
			_start_attack(0)
	elif _pressed("special") and veer >= MAX_VEER:
		_start_special()
	elif _held("block") and is_on_floor():
		_block_t = 0.0
		_go(S.BLOCK)
	elif _pressed("dodge") and stamina >= 20.0:
		_start_dodge(dir if dir.length() > 0.1 else forward())


func _use_stamina(v: float) -> void:
	stamina = maxf(0.0, stamina - v)
	_regen = 0.6
	stamina_changed.emit(stamina, MAX_ST)


# ------------------------------------------------------------------ combat

const ATTACKS := ["attack1", "attack2", "attack3"]


func _start_attack(i: int) -> void:
	_combo = i
	_queued = false
	_use_stamina(6.0)
	_go(S.ATTACK)
	_play(ATTACKS[i], 0.08, 1.35)
	_snap_to_nearest_foe()


func _snap_to_nearest_foe() -> void:
	var f := _nearest_foe(3.5)
	if f:
		var d := f.global_position - global_position
		rotation.y = atan2(-d.x, -d.z)


func _clip_len() -> float:
	return _anim.current_animation_length / maxf(0.01, _anim.speed_scale)


func _st_attack(delta: float) -> void:
	_brake(delta, 14.0)
	var u := _t / maxf(0.1, _clip_len())
	if not _hit_done and u > 0.42:
		_hit_done = true
		var heavy := state == S.HEAVY
		_strike(2.0 if not heavy else 2.4, 75.0, (30.0 if heavy else [12.0, 12.0, 18.0][_combo]), heavy)
	if _pressed("attack") and u > 0.3:
		_queued = true
	if u >= (0.72 if _queued else 1.0):
		if _queued and _combo < 2 and state == S.ATTACK:
			_start_attack(_combo + 1)
		elif _held("attack") and state == S.ATTACK and stamina > 20.0:
			_use_stamina(20.0)
			_go(S.HEAVY)
			_play("heavy", 0.1, 1.2)
		else:
			_go(S.MOVE)


## Hits every foe in a cone in front of us.
func _strike(reach: float, cone_deg: float, dmg: float, heavy: bool) -> void:
	var any := false
	for f in get_tree().get_nodes_in_group("foe3d"):
		if not f.alive():
			continue
		var d: Vector3 = f.global_position - global_position
		d.y = 0
		if d.length() > reach:
			continue
		if rad_to_deg(forward().angle_to(d.normalized())) > cone_deg:
			continue
		f.take_hit({"damage": dmg, "heavy": heavy, "dir": d.normalized(), "source": self})
		any = true
	if any:
		veer = minf(MAX_VEER, veer + 6.0)
		veer_changed.emit(veer, MAX_VEER)
		Engine.time_scale = 0.08
		get_tree().create_timer(0.05, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


func _nearest_foe(r: float) -> Foe3D:
	var best: Foe3D = null
	var bd := r
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f.alive():
			var d := global_position.distance_to(f.global_position)
			if d < bd:
				bd = d
				best = f
	return best


func _finish_target() -> Foe3D:
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f.alive() and f.can_be_finished() and global_position.distance_to(f.global_position) < 2.2:
			return f
	return null


func _st_block(delta: float) -> void:
	_block_t += delta
	_brake(delta, 14.0)
	if _anim.current_animation != "heavy":
		_anim.play("heavy", 0.1)
		_anim.seek(0.28, true)
	_anim.pause()
	var f := _nearest_foe(4.0)
	if f:
		_face(f.global_position - global_position, delta)
	if not _held("block"):
		_anim.play("idle", 0.15)
		_go(S.MOVE)


func _start_dodge(dir: Vector3) -> void:
	_use_stamina(20.0)
	_go(S.DODGE)
	_iframes = 0.4
	velocity.x = dir.normalized().x * 7.5
	velocity.z = dir.normalized().z * 7.5
	_face(dir, 1.0, 1.0)
	_play("dodge", 0.05, 1.6)


func _st_dodge(delta: float) -> void:
	_brake(delta, 9.0)
	if _t > 0.5:
		_go(S.MOVE)


func _start_special() -> void:
	veer = 0.0
	veer_changed.emit(veer, MAX_VEER)
	_go(S.SPECIAL)
	_iframes = 0.6
	_play("attack3", 0.05, 1.8)


func _st_special(delta: float) -> void:
	# Tiger Dash: vanish through the enemy line, striking everything passed
	if _t < 0.32:
		velocity.x = forward().x * 14.0
		velocity.z = forward().z * 14.0
		for f in get_tree().get_nodes_in_group("foe3d"):
			if f.alive() and global_position.distance_to(f.global_position) < 1.6 and not f.has_meta("dashed"):
				f.set_meta("dashed", true)
				f.take_hit({"damage": 45.0, "heavy": true, "dir": forward(), "source": self})
	else:
		_brake(delta, 30.0)
	if _t > 0.7:
		for f in get_tree().get_nodes_in_group("foe3d"):
			if f.has_meta("dashed"):
				f.remove_meta("dashed")
		_go(S.MOVE)


func take_hit(info: Dictionary) -> void:
	if state == S.DEAD or _iframes > 0.0 or state == S.SPECIAL or state == S.DODGE:
		return
	var src: Node3D = info.get("source")
	var blocked := false
	if state == S.BLOCK and src and not info.get("unblockable", false):
		var to_src := (src.global_position - global_position).normalized()
		if forward().dot(to_src) > 0.3:
			blocked = true
	if blocked:
		if _block_t < 0.2:
			if src.has_method("on_parried"):
				src.on_parried()
			veer = minf(MAX_VEER, veer + 20.0)
			veer_changed.emit(veer, MAX_VEER)
			return
		_use_stamina(14.0)
		if stamina > 0.0:
			return
	hp = maxf(0.0, hp - float(info.get("damage", 10.0)))
	health_changed.emit(hp, MAX_HP)
	_iframes = 0.6
	if hp <= 0.0:
		_go(S.DEAD)
		_play("death", 0.1)
		get_tree().create_timer(2.5).timeout.connect(func(): died.emit())
		return
	_go(S.HURT)
	var d: Vector3 = info.get("dir", -forward())
	velocity.x = d.x * 4.0
	velocity.z = d.z * 4.0
	_play("dodge", 0.05, 2.0)


func revive(at: Vector3) -> void:
	global_position = at
	velocity = Vector3.ZERO
	hp = MAX_HP
	stamina = MAX_ST
	health_changed.emit(hp, MAX_HP)
	stamina_changed.emit(stamina, MAX_ST)
	_iframes = 1.5
	_go(S.MOVE)
	_play("idle", 0.0)
