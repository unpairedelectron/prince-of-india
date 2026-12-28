class_name Chetak
extends CharacterBody3D
## Chetak, Maharana Pratap's horse. A real animated horse (CC0 Quaternius
## base, re-dressed in a red-and-gold caparison) that gallops along the lane.
## The rider sits on the "Seat" marker; the player controls attack, block and
## jump, and the level sets the full pace (charge, slow down, halt). While the
## player holds the reins the pace is his: "left" slows him from the gallop to a
## walk and to a stand, "right" sends him on, and he keeps the pace he was left in.
## He never dies at an obstacle: he refuses it, backs off for a run-up and charges
## again; at a walk he just stops in front of it.

signal stumbled
signal landed
signal refused(times: int)
signal reared(men: int)

## Another horse on the same bones: what its coat, its cloths, its mane and its brass are multiplied by.
## The bay is the horse Pratap rides after Chetak; the black belongs to the vanguard's commander.
const COATS := {
	"bay": {"coat": Color(0.42, 0.215, 0.125), "caparison": Color(0.50, 0.62, 0.95), "cloth": Color(0.55, 0.60, 0.80), "metal": Color(0.42, 0.34, 0.26), "hair_horse": Color(0.16, 0.12, 0.11)},
	"brown": {"coat": Color(0.27, 0.155, 0.10), "caparison": Color(0.55, 0.95, 0.60), "cloth": Color(0.72, 0.66, 0.42), "metal": Color(0.60, 0.50, 0.36), "hair_horse": Color(0.12, 0.09, 0.08)},
	"dun": {"coat": Color(0.66, 0.50, 0.31), "caparison": Color(0.95, 0.80, 0.55), "cloth": Color(0.95, 0.72, 0.42), "metal": Color(0.80, 0.66, 0.42), "hair_horse": Color(0.17, 0.13, 0.11)},
	"black": {"coat": Color(0.125, 0.115, 0.125), "caparison": Color(1.0, 1.35, 0.55), "cloth": Color(0.80, 0.62, 0.30), "metal": Color(1.0, 0.95, 0.80), "hair_horse": Color(0.13, 0.12, 0.13)},
}

const GRAVITY := 22.0
const JUMP_V := 8.2
const SCALE := 0.48
const BACK_SPEED := 4.5
const WALK := 2.1
const CANTER := 6.4
const SPUR := 1.15                 ## pushed on, he gives a little more than the level asks
const JUMPS_FROM := 7.2            ## the speed he needs to clear a thing
const REAR := 0.95                 ## seconds on his hind legs; the hooves come down at REAR_HIT
const REAR_HIT := 0.62
const REAR_UP := deg_to_rad(34.0)
## Seconds from take-off to the top of the jump.
const RISE := JUMP_V / GRAVITY

var coat := ""                 ## "" is Chetak himself; else one of COATS (set before he is added)
var dir := 1.0                 ## +1 gallops right, -1 left
var target_speed := 0.0
var speed := 0.0
var rider: Hero3D
var trample := true
var wounded := false
var dead := false
var _model: Node3D
var _aside := 0.0
var _anim: AnimationPlayer
var _seat: Node3D
var _air := false
var _stun := 0.0
var _bob := 0.0
var step: HorseGait
var _pitch := 0.0                  ## his nose up the slope, or off the ground
var obstacles: Array[float] = []   ## x of the stakes still standing
var can_rein := false              ## the player may hold him back (the level decides)
var halted := false                ## stands still until told otherwise (rider getting down)
var instead_of_jump := Callable()  ## set by the level: JUMP asks for this and not for a leap
var held := false                  ## the level moves him (on the elephant's brow)
var walk_to := 0.0                 ## riderless: +1 comes forward, -1 comes back
var _shy := 0.0                    ## rearing in front of an obstacle
var _back_to := NAN                ## backing up to this x
var _back_t := 0.0
var _refusals := 0
var _run_up := 11.0
var learns := true                 ## after two refusals he takes the thing by himself
var wise := false                  ## he has learnt that kind of thing: from now on he takes each one himself
var _shy_of := NAN                 ## what he last refused,
var _shy_times := 0                ## and how often: from the second time on he knows it, and jumps by himself
var pace := 1.0                    ## 0 stand .. 1 the full gallop: the rider's, and it stays where he leaves it
var _spur := false
var _pull_t := 0.0                 ## how long he has been pulled at while standing
var _sworn := NAN                  ## the thing he has been told to jump: he takes the run-up and the leap himself
var _rear := 0.0
var _hind_at := Vector3.ZERO       ## where his hind hooves stood when he went up
const SHANK := -0.0031                ## from the hock to the hoof, along the bone
var _rear_hit := false
var _jump_at := NAN                ## a jump asked for early: take off for this obstacle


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
	PaintedLook.apply(_model)
	recolour(_model, coat)
	_anim = _model.find_child("AnimationPlayer", true, false)
	for a in ["gallop", "walk", "idle", "idle2", "idle_headlow"]:
		if _anim.has_animation(a):
			_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_seat = _model.find_child("Seat", true, false)
	step = HorseGait.onto(_model)
	step.trod.connect(_tread)
	_face()
	_anim.play("idle")


## Gives a freshly dressed copy of the model another horse's colours.
static func recolour(model: Node3D, which: String) -> void:
	if which == "":                  # Chetak himself: the dappled blue-grey the ballads give him
		for n in model.find_children("*", "MeshInstance3D", true, false):
			var h := n as MeshInstance3D
			for i in h.mesh.get_surface_count():
				if h.mesh.surface_get_material(i).resource_name.get_slice(".", 0) == "coat":
					var c := (h.get_surface_override_material(i) as ShaderMaterial).duplicate()
					c.set_shader_parameter("albedo_tex", load("res://assets/env/photo/hide.jpg"))
					c.set_shader_parameter("albedo", Color(1.12, 1.12, 1.14))
					h.set_surface_override_material(i, c)
	if not COATS.has(which):
		return
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var kind := mi.mesh.surface_get_material(i).resource_name.get_slice(".", 0)
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m == null or not COATS[which].has(kind):
				continue
			m = m.duplicate()
			m.set_shader_parameter("albedo", COATS[which][kind])
			mi.set_surface_override_material(i, m)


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
	var from := h.global_position
	var yaw := h.rotation.y
	rider = h
	h.mount_on(self)
	var seat := seat_transform()
	h.global_position = seat.origin
	h.rotation.y = facing_yaw()
	Saddling.begin(h, from, yaw, true)


func dismount(at: Vector3) -> void:
	if rider:
		var from := rider.global_position
		var yaw := rider.rotation.y
		rider.dismount(at)
		Saddling.begin(rider, from, yaw, false)
	rider = null


func set_dir(d: float) -> void:
	dir = signf(d)
	_face()


## A tap a little early is kept, and he takes off where the jump will clear.
func jump() -> void:
	if instead_of_jump.is_valid():
		instead_of_jump.call()
		return
	if _rear > 0.0 or _shy > 0.0 and is_nan(_back_to):
		return
	var o := _next_obstacle()
	if can_rein and rider != null and not _air:
		var far := INF if is_nan(o) else (o - global_position.x) * dir
		if far < 9.0 and speed < JUMPS_FROM:
			# too slow to clear it from here: told once, he does the rest
			_sworn = o
			pace = 1.0
			if is_nan(_back_to) and far < (JUMPS_FROM * JUMPS_FROM - speed * absf(speed)) / 18.0 + JUMPS_FROM * RISE + 0.6:
				_back_to = o - 11.5 * dir
				_run_up = absf(_back_to - global_position.x)
				_back_t = _run_up / BACK_SPEED + 1.5
			return
		if absf(speed) < 1.2 and gait() == "STAND":
			rear_up()
			return
	if not is_nan(o) and speed > 4.0:
		var d := (o - global_position.x) * dir
		if d > speed * RISE + 0.4 and d < 9.0:
			_jump_at = o
			return
	_take_off()


func _next_obstacle() -> float:
	var best := NAN
	for o in obstacles:
		var d := (o - global_position.x) * dir
		if d > 0.0 and (is_nan(best) or d < (best - global_position.x) * dir):
			best = o
	return best


## He will not go on: rears, backs off `run_up` metres, then charges again.
func refuse(run_up := 11.0) -> void:
	if _shy > 0.0 or not is_nan(_back_to):
		return
	_refusals += 1
	var o := _next_obstacle()
	if not is_nan(o):
		_shy_times = _shy_times + 1 if o == _shy_of else 1
		_shy_of = o
	_jump_at = NAN
	speed = 0.0
	velocity.x = 0.0
	_shy = 0.75
	pace = maxf(pace, 0.8)             # he needs a gallop to try it again
	_back_to = global_position.x - run_up * dir
	_run_up = run_up
	_back_t = run_up / BACK_SPEED + 1.5
	_anim.play("rear", 0.08, 1.2)
	Audio.sfx("neigh", 0.08, -3.0)
	Combat3D.dust(global_position + Vector3(0.7 * dir, 0.05, 0), 1.2)
	refused.emit(_refusals)


## Has he refused the thing in front of him twice? Then he takes it himself.
func knows_it() -> bool:
	if wise:
		_shy_of = _next_obstacle()
		return not is_nan(_shy_of)
	return learns and _shy_times >= 2 and _next_obstacle() == _shy_of


## Forget any refusal or halt (after a respawn, or when mounted again).
func reset() -> void:
	halted = false
	held = false
	pace = 1.0
	_sworn = NAN
	_rear = 0.0
	walk_to = 0.0
	_shy = 0.0
	_stun = 0.0
	_back_to = NAN
	_jump_at = NAN


func _reined() -> float:
	if not can_rein or rider == null or not rider.input_enabled:
		return 0.0
	return Input.get_axis("move_left", "move_right") * dir


## In the air with his rider, and far enough up for another JUMP to mean the rider.
func aloft() -> bool:
	return _air and not is_on_floor()


## What the rider has asked for, in a word.
func gait() -> String:
	return "STAND" if pace < 0.12 else "WALK" if pace < 0.5 else "GALLOP" if pace > 0.8 else "CANTER"


## The rider's hand: it moves the pace, and the pace stays when the hand is gone.
func _hand(r: float, delta: float) -> void:
	_spur = r > 0.3 and pace >= 1.0
	if r < -0.3:
		_sworn = NAN
		_pull_t = _pull_t + delta if pace <= 0.0 and absf(speed) < 0.2 or _pull_t > 0.5 else 0.0
		pace = maxf(0.0, pace + r * 0.95 * delta)
	else:
		_pull_t = 0.0
		if r > 0.3:
			pace = minf(1.0, pace + r * 1.3 * delta)


## The level's pace, as much of it as the rider wants.
func _own_pace() -> float:
	if not can_rein or target_speed <= 0.0:
		return target_speed
	if pace < 0.12:
		return 0.0
	if pace < 0.5:
		var o := _next_obstacle()
		if not is_nan(o) and (o - global_position.x) * dir < 2.8:
			return 0.0                   # nothing to rear at: he only stops in front of it
		return minf(WALK, target_speed)
	return minf(target_speed, lerpf(CANTER, target_speed, clampf((pace - 0.5) / 0.4, 0.0, 1.0))) * (SPUR if _spur else 1.0)


## Up on his hind legs at his rider's word. The hooves put the men in front of him on
## their backs; killing them is left to the sword.
func rear_up() -> void:
	if _rear > 0.0 or not is_on_floor():
		return
	_rear = REAR
	_rear_hit = false
	_hind_at = _model.basis * _hind()
	_anim.play("rear", 0.08, 1.05)
	Audio.sfx("neigh", 0.06, -4.0)


## The middle between his hind hooves, in the model's own space.
func _hind() -> Vector3:
	var sk: Skeleton3D = _model.find_child("Skeleton3D", true, false)
	var at := Vector3.ZERO
	for n in ["BackLowerLeg.L", "BackLowerLeg.R"]:
		var i := sk.find_bone(n)
		at += sk.get_bone_global_pose(i) * Vector3(0, SHANK, 0) * 0.5
	return _model.global_transform.affine_inverse() * sk.global_transform * at


func _rearing(delta: float) -> void:
	_rear -= delta
	# he goes a little higher than the clip takes him, and his hind hooves keep their ground
	var u := clampf((REAR - _rear) / REAR_HIT, 0.0, 1.0)
	var up := smoothstep(0.0, 0.42, u) * (1.0 - smoothstep(0.72, 1.0, u))
	_model.basis = Basis(Vector3.RIGHT, -REAR_UP * up).scaled(Vector3.ONE * SCALE)
	var aside := _model.position.x
	_model.position = _hind_at - _model.basis * _hind() if _rear > 0.12 else _model.position.move_toward(Vector3.ZERO, 6.0 * delta)
	_model.position.x = aside
	if _rear_hit or REAR - _rear < REAR_HIT:
		return
	_rear_hit = true
	Combat3D.dust(global_position + Vector3(1.1 * dir, 0.05, 0), 1.8)
	Audio.sfx("hoof_land", 0.05, -1.0)
	Combat3D.rumble(4.0, 35)
	get_tree().call_group("shake_camera", "shake", 3.0)
	var men := 0
	for f in get_tree().get_nodes_in_group("foe3d"):
		if not f.alive() or f.archetype == "captain":
			continue
		var d: Vector3 = f.global_position - global_position
		if absf(d.y) < 1.4 and d.x * dir > -0.4 and d.x * dir < 3.0:
			f.bowl_over(Vector3(dir, 0, 0))
			men += 1
	reared.emit(men)


## Speed wanted this moment: the level's pace, unless he is refusing or reined.
func _want(delta: float) -> float:
	if _shy > 0.0:
		_shy -= delta
		return 0.0
	if halted:
		return 0.0
	if rider == null and walk_to != 0.0:
		return 5.0 * walk_to * dir
	if _rear > 0.0:
		_rearing(delta)
		return 0.0
	if not can_rein:                     # the chapter has him again
		pace = 1.0
		_sworn = NAN
	var r := _reined()
	_hand(r, delta)
	if _pull_t > 0.5:                    # he stands, and is still pulled at: a few steps back
		_back_to = NAN
		return -BACK_SPEED * 0.6
	if not is_nan(_back_to):
		_back_t -= delta
		var left := (global_position.x - _back_to) * dir
		# a stick held forward sends him on sooner, but never without room to run
		if left <= 0.0 or _back_t <= 0.0 or (r > 0.3 and is_nan(_sworn) and _run_up - left > 7.0):
			_back_to = NAN
		else:
			return -BACK_SPEED
	return _own_pace() * (1.0 if _stun <= 0.0 else 0.3)


func _take_off() -> void:
	_jump_at = NAN
	if is_on_floor() and _stun <= 0.0 and not _air and _shy <= 0.0:
		velocity.y = JUMP_V
		_air = true
		_anim.play("gallop_jump", 0.1, 1.25)
		_anim.seek(0.25, true)
		Audio.sfx("horse_jump", 0.05, -3.0)


func hurt(amount: float) -> void:
	## Chetak is struck (barricade, spear). Stumbles and slows; the rider is jolted.
	_stun = 0.7
	speed *= 0.35
	_anim.play("hit_l" if randf() < 0.5 else "hit_r", 0.08)
	Audio.sfx("horse_hurt", 0.05, -2.0)
	if rider:
		rider.take_hit({"damage": amount, "dir": Vector3(-dir, 0, 0), "unblockable": true})
	stumbled.emit()


func _physics_process(delta: float) -> void:
	if held:
		_bob = 0.0
		_air = false
		return
	_stun = maxf(0.0, _stun - delta)
	var want := _want(delta)
	speed = move_toward(speed, want, (9.0 if want > speed else 18.0) * delta)
	if not is_nan(_jump_at) and (_jump_at - global_position.x) * dir <= speed * RISE + 0.1:
		_take_off()
	velocity.x = speed * dir
	velocity.z = 0.0
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	move_and_slide()
	if not is_nan(Hero3D.lane):
		global_position.z = Hero3D.lane
		# without his rider he stands a little behind the lane, not inside the man
		_aside = move_toward(_aside, 0.0 if rider else 1.15, 3.5 * get_physics_process_delta_time())
		_model.global_position.z = Hero3D.lane - _aside
	if rider != null and speed > 4.0 and not _air and is_nan(_jump_at) and knows_it():
		if (_shy_of - global_position.x) * dir < speed * RISE + 0.6:
			_jump_at = _shy_of
	if not is_nan(_sworn) and rider != null and not _air and is_nan(_back_to):
		if _sworn not in obstacles or (_sworn - global_position.x) * dir < 0.0:
			_sworn = NAN
		elif speed > 4.0 and (_sworn - global_position.x) * dir < speed * RISE + 0.6:
			_jump_at = _sworn
			_sworn = NAN
	# stakes in front and no jump asked for: he refuses, and nobody is hurt
	if rider != null and speed > 2.0 and not _air and is_nan(_jump_at):
		var o := _next_obstacle()
		if not is_nan(o) and (o - global_position.x) * dir < 1.9:
			refuse()
	if is_on_wall() and not _air and speed > 1.0 and rider != null:
		refuse()
	if _air and is_on_floor() and velocity.y <= 0.01:
		_air = false
		Combat3D.dust(global_position + Vector3(0.6 * dir, 0.05, 0), 1.4)
		Audio.sfx("hoof_land", 0.05, -4.0)
		landed.emit()
	_animate(delta)
	if trample and rider != null and speed > 6.0:
		_trample()


func _animate(delta: float) -> void:
	if dead:
		_bob = 0.0
		return
	_lean(delta)
	if _air or _stun > 0.0 or _shy > 0.0 or _rear > 0.0:
		_bob = lerpf(_bob, 0.0, 8.0 * delta)
		step.rest(delta)
		return
	step.step(delta, speed)
	# saddle bounce for the rider, timed to the gait
	var fast := absf(speed)
	var amp := 0.055 if fast > HorseGait.GALLOP_FROM else 0.02 if fast > HorseGait.TROT_FROM else 0.0
	_bob = lerpf(_bob, sin(step.phase * TAU * (1.0 if fast > HorseGait.GALLOP_FROM else 2.0)) * amp, minf(1.0, 20.0 * delta))


## Along the slope with him, and with the arc of a jump.
func _lean(delta: float) -> void:
	var want := 0.0
	if _air:
		want = clampf(velocity.y * 0.030, -0.09, 0.22)
	elif is_on_floor():
		var n := get_floor_normal()
		want = clampf(-atan2(n.x * dir, maxf(0.1, n.y)), -0.42, 0.42)
	_pitch = lerpf(_pitch, want, 1.0 - exp(-(9.0 if _air else 11.0) * delta))
	if _rear <= 0.0:
		_model.basis = Basis(Vector3.RIGHT, -_pitch).scaled(Vector3.ONE * SCALE)


## A hoof comes down: heard and seen where it does.
func _tread(at: Vector3, front: bool) -> void:
	var fast := absf(speed)
	Audio.sfx("hoof", 0.08, (-9.0 if front else -11.0) + clampf(fast - 2.0, 0.0, 8.0) * 0.35)
	if fast > 4.5:
		Combat3D.dust(at + Vector3(0, 0.03, 0), 0.55 if front else 0.7)
	elif not front:
		Combat3D.dust(at + Vector3(0, 0.02, 0), 0.22)


## Chetak's chest knocks men aside. It does not kill them: that is the sword's work.
func _trample() -> void:
	for f in get_tree().get_nodes_in_group("foe3d"):
		if not f.alive() or f.has_meta("trampled"):
			continue
		var d: Vector3 = f.global_position - global_position
		if absf(d.y) > 1.2 or d.x * dir < -0.2 or d.x * dir > 1.2:
			continue
		if rider and rider.state in [Hero3D.S.ATTACK, Hero3D.S.HEAVY]:
			continue               # the sword has first call on him
		f.set_meta("trampled", true)
		get_tree().create_timer(1.5, false).timeout.connect(func():
			if is_instance_valid(f): f.remove_meta("trampled"))
		Combat3D.dust(f.global_position + Vector3(0, 0.3, 0), 1.0)
		Audio.sfx("hoof_land", 0.1, -3.0)
		Combat3D.rumble(3.0, 25)
		if f.archetype in ["minion", "archer", "musket"]:
			f.bowl_over(Vector3(dir, 0, 0))
			speed *= 0.85
		else:
			f.bowl_over(Vector3(dir, 0, 0))
			hurt(4.0)          # a soldier who stands his ground costs Chetak his stride


func play_rear() -> void:
	_anim.play("rear", 0.1, 0.9)


func collapse() -> void:
	target_speed = 0.0
	speed = 0.0
	trample = false
	dead = true
	_anim.play("death", 0.3, 0.6)
