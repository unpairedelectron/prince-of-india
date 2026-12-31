class_name Hero3D
extends CharacterBody3D
## Third-person hero for the 3D mode. Realistic MakeHuman character (CC0)
## animated with CMU motion capture (see tools/character_pipeline/).
## Controls: move (WASD / left stick / touch joystick, camera-relative), run when
## pushed far, jump, dodge (i-frames), block (hold; a block just before a hit
## lands is a parry), light combo (attack1 > attack2 > attack3), heavy (hold
## attack), takedown on staggered foes. On the lane a full heart is worth one of
## three powers, on the one button: the war cry; with the stick towards the
## enemy, the charge; with the stick away from him, the shield of the sun.

signal health_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal veer_changed(current: float, maximum: float)
signal died

enum S { MOVE, ATTACK, HEAVY, BLOCK, DODGE, HURT, DEAD, SPECIAL }

const WALK := 2.2
const RUN := 5.6
const WALK_CLIP := 1.27              ## so fast the feet of his recorded walk go back under him
const ACCEL := 22.0
const GRAVITY := 18.0
const JUMP := 6.2
const LATE := 0.1                ## so long after an edge he can still jump
const PARRY := 0.22               ## a block this fresh turns the blow aside
const STRENGTH := 100.0
const MAX_ST := 100.0
const MAX_VEER := 100.0

var model_path := "res://assets/3d/characters/shivaji.glb"
var state := S.MOVE
var robe := ""                  ## "" for the one chosen on the map
var MAX_HP := STRENGTH          ## with what he wears (Gear)
var hp := STRENGTH
var stamina := MAX_ST
var _arms_on: Array = []        ## the arms in his hands now (WarPrizes)
var _force_k := 1.0             ## and how hard they shake a commander's guard (Foe3D)
var _cut_k := 1.0               ## what he carries: his cuts, times this
var _block_k := 1.0             ## and what a caught blow costs him
var _tire_k := 1.0              ## and what a cut costs him
var _sun_k := 1.0               ## and how fast his courage grows
var _ring_k := 1.0              ## and what the chakram does
var _taken_k := 1.0             ## and what a blow does to him
var _parry_k := 1.0            ## a better shield: more time to turn a blow
var hidden := false             ## in tall grass: watchers see him only from close by
var _push_t := 0.0
var veer := 0.0
var parries := 0                 ## blows turned aside at the last moment
var guards_broken := 0           ## commanders whose guard gave way
var cam_yaw := 0.0              ## set by the camera rig every frame
var input_enabled := true
var touch_move := Vector2.ZERO  ## from the on-screen joystick
var _t := 0.0
var _combo := 0
var _queued := false
var _hit_done := false
var _iframes := 0.0
var _block_t := 0.0
var _help_t := 0.0             ## how long the dhal stays up by itself (Settings, "Guard help")
var _regen := 0.0
var _model: Node3D
var _anim: AnimationPlayer
var _held_attack := 0.0
var _blade := {}
var _trail: SwordTrail3D
var chakram_ready := true
var _was_air := false
var _left_t := 1.0               ## since his feet left the ground
## 2.5D: when set, the hero lives on the line z = lane (moves along X only,
## faces left or right). NAN = free 3D movement.
static var lane := NAN
## Riding: the horse we sit on (it moves us); null when on foot.
var mount: Node3D = null
var tricks: RideTricks           ## what he does on the horse's back; made with his first ride
var instead_of_cut := Callable()   ## in the saddle with a spear in his hand: ATTACK asks for this
var at_peace := false              ## he walks, and keeps his sword where it is
var _ride: RidePose
var _buf := ""                     ## last action pressed, kept briefly so early taps still count
var _buf_t := 0.0
var _cut := {}
var _hurt_len := 0.35
var _swordsman := false            ## the model has the sword clips (slash, block, roll, ...)
signal struck(power: float)
var _struck: Array = []            ## what this swing has already touched
var _helped := false               ## this cut has been offered to the men fighting beside him
var _last_blade: Array = []        ## where the blade was a moment ago
var _bite := 0.0
var contacts := 0                  ## swings the blade itself landed (for tests)
var contacts_steel := 0            ## ... that met a guard or a blade
var near_misses := 0               ## swings given to the player by reach alone
var cloak: ShaderMaterial          ## streams with speed (set by the 2.5D levels)
var _stream := 0.0
var _stride := 0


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
	if model_path.ends_with("cast/pratap.glb"):
		Robes.dress(_model, robe if robe != "" else Robes.worn())
	_dress(false)
	_anim = _model.find_child("AnimationPlayer", true, false)
	_swordsman = _anim.has_animation("cleave")
	living = LivingBody.give(_model, self)
	for a in ["idle", "walk", "run", "guard", "jog", "sprint", "air"]:
		if _anim.has_animation(a):
			_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	feet = Footwork.give(_model) if _swordsman else null
	if feet:
		feet.planted = func(dx: float):
			Combat3D.dust(global_position + Vector3(dx, 0.05, 0), 0.7)
			Audio.sfx("step", 0.05, -3.0, 0.8)
	dhal = ShieldHold.give(_model)
	_play("idle")
	arm()
	if not _blade.is_empty():
		_trail = SwordTrail3D.new()
		_trail.source = _blade_now
		add_child(_trail)


var living: LivingBody            ## breath, gaze, face
var feet: Footwork                ## leap, landing, stop


## The shield on his left arm does the shielding, the sword waits behind it.
var dhal: ShieldHold
const SHIELD_WALK := 1.75
var _above_t := 0.0               ## it is held over his head for so long


func _shielded() -> bool:
	return dhal != null and _swordsman and dhal.there()


## A blow has landed on it, or been thrown back by it.
func _blow_on_shield(turned: bool, from_above: bool) -> void:
	if not _shielded():
		_act("block", 0.02, 1.0, 0.05)
		return
	if from_above:
		_above_t = 0.5
	dhal.flash(0.35)
	if turned:
		dhal.shove()
	else:
		dhal.jolt(1.0)


func _hold_shield(delta: float) -> void:
	if dhal == null:
		return
	_above_t -= delta
	if state == S.BLOCK:
		for r in get_tree().get_nodes_in_group("arrow_rain"):
			if not r.ours and r.falling() and absf(r.global_position.x - global_position.x) < 2.6:
				_above_t = maxf(_above_t, 0.15)
	dhal.over = 1.0 if _above_t > 0.0 else 0.0
	var want := state == S.BLOCK and _shielded()
	if want != dhal.raised:
		dhal.raise(want)
		if not want:
			Projectile3D.shake_off()


## A walk in peace: his hands are empty.
func be_at_peace() -> void:
	at_peace = true
	empty_hands()
	for hand in ["*_RightHand", "*_LeftForeArm"]:
		for mi in _model.find_children(hand, "MeshInstance3D", true, false):
			(mi as Node3D).visible = false


## Puts what he carries into his hands (WarPrizes). A model without spare arms
## keeps its own, and gains nothing from them.
func arm() -> void:
	var tag := {"sword": "_weapon_", "shield": "_shield_"}
	_arms_on = []
	for slot in tag:
		var a: Dictionary = WarPrizes.ARMS[WarPrizes.carried(slot)]
		if _model.find_children("*" + a.mesh + "*", "MeshInstance3D", true, false).is_empty():
			continue
		tag[slot] = a.mesh
		if slot == "shield" or not (with_bhala() or with_bow()):      # a sword at his side does nothing
			_arms_on.append(WarPrizes.carried(slot))
	if with_bhala() or with_bow():
		_arms_on.append(held)
	for id in WarPrizes.ARMS:
		var a: Dictionary = WarPrizes.ARMS[id]
		for mi in _model.find_children("*" + a.mesh + "*", "MeshInstance3D", true, false):
			(mi as Node3D).visible = tag[a.slot] == a.mesh
			if a.slot == "shield":
				if tag.shield == a.mesh:
					mi.set_meta("his_shield", true)
				else:
					mi.remove_meta("his_shield")
	_blade = Combat3D.blade_of(_model, tag.sword)
	_last_blade = []
	if feet and not _blade.is_empty():
		feet.blade_bone = _blade.bone
		feet.blade = (_blade.tip as Vector3).normalized()
	_empty_handed = false
	if spear:
		spear.show_it(with_bhala())
		if with_bhala():
			_blade.mesh.visible = false
	if bow:
		bow.show_it(with_bow())
		if with_bow():
			_blade.mesh.visible = false
			bow.guard(state == S.BLOCK)
	outfit()


# ------------------------------------------------------------------ sword, spear or bow

signal took(what: String)           ## "talwar", "bhala" or "bow"
var held := "talwar"
var spear: BhalaHold                ## null: he has none with him
var storm: Array = []               ## which of StormForms.FORMS are open to him
var bow: HeroBow                    ## null: he has none with him
var _empty_handed := false          ## at the ladder, at the bow of the ford
var _swap_t := 0.0
var _swap_due := 0.0
var full_thrusts := 0
var _final_due := 0.0              ## the final blow is asked for


## From here on he has the bhala with him, and these forms.
func give_bhala(forms: Array) -> void:
	storm = forms
	if spear == null and _swordsman:
		spear = BhalaHold.give(self)
	if spear and Game.progress.get("hand", "") == "bhala":
		held = "bhala"
		arm()


## And the bow, from the third chapter on.
func give_bow(forms: Array) -> void:
	if bow == null and _swordsman and spear:
		bow = HeroBow.give(self)
	if bow == null:
		return
	bow.stars = forms
	if Game.progress.get("hand", "") == "bow":
		held = "bow"
		arm()


func with_bow() -> bool:
	return bow != null and held == "bow" and mount == null and not at_peace and not _empty_handed


## What the button would put into his hands.
func next_weapon() -> String:
	if held == "talwar" and spear:
		return "bhala"
	return "bow" if held == "bhala" and bow else "talwar"


func with_bhala() -> bool:
	return spear != null and held == "bhala" and mount == null and not at_peace and not _empty_handed


## This form is open, and it is the spear that he holds.
func _knows(form: String) -> bool:
	return form in storm and with_bhala()


func _light() -> String:
	return "star" if with_bow() else "gale" if with_bhala() else "sun"


func _glint() -> Color:
	return Color(0.72, 0.82, 1.0) if with_bow() else Color(0.55, 1.0, 0.88) if with_bhala() else Color(1.0, 0.82, 0.45)


## The other one into his hands; the choice is kept. Quick, and not in the
## middle of a blow.
func swap() -> void:
	if spear == null or mount != null or at_peace or _empty_handed or _swap_t > 0.0:
		return
	_swap_t = 0.35
	take(next_weapon())
	Game.progress["hand"] = held
	Game.save_game()
	Audio.sfx("parry", 0.05, -13.0, {"bhala": 0.8, "bow": 1.0}.get(held, 1.3))
	Combat3D.flash(global_position + Vector3(forward().x * 0.4, 1.3, 0.2), _glint(), 0.9, 0.0, 0.15)


func take(what: String) -> void:
	held = what if (what == "bhala" and spear) or (what == "bow" and bow) else "talwar"
	arm()
	took.emit(held)


## Both hands are needed for something else. arm() gives him back what he had.
func empty_hands() -> void:
	_empty_handed = true
	if spear:
		spear.show_it(false)
	if bow:
		bow.show_it(false)


## What he wears makes itself felt. Can be called again in the middle of a fight.
func outfit() -> void:
	_cut_k = Gear.sum("cut") * WarPrizes.factor("attack", _arms_on)
	_force_k = WarPrizes.factor("force", _arms_on)
	_block_k = Gear.sum("block") * WarPrizes.factor("guard", _arms_on)
	_parry_k = Gear.sum("timing")
	_taken_k = Gear.sum("taken") * WarPrizes.factor("defence", _arms_on)
	_tire_k = Gear.sum("tire") * WarPrizes.factor("stamina", _arms_on)
	_sun_k = Gear.sum("sun")
	_ring_k = Gear.sum("chakram")
	var most := STRENGTH * Gear.sum("health")
	if not is_equal_approx(most, MAX_HP):
		hp *= most / MAX_HP
		MAX_HP = most
		health_changed.emit(hp, MAX_HP)


func _play(a: String, blend := 0.15, speed := 1.0) -> void:
	_anim.speed_scale = speed
	if _anim.current_animation != a or not _anim.is_playing():
		_anim.play(a, blend)


## Play a one-off clip from the start (or `from`), whatever was playing.
func _act(a: String, blend := 0.05, speed := 1.0, from := 0.0) -> void:
	_anim.speed_scale = speed            # no stop() first: it would throw the blend away
	_anim.play(a, blend)
	_anim.seek(from)


func _pressed(a: String) -> bool:
	return input_enabled and Input.is_action_just_pressed(a)


func _held(a: String) -> bool:
	return input_enabled and Input.is_action_pressed(a)


## A tap up to 0.25 s early is remembered and used as soon as it can be.
func _buffered(a: String) -> bool:
	if _pressed(a):
		return true
	if _buf == a and _buf_t > 0.0:
		_buf = ""
		return true
	return false


func _read_buffer(delta: float) -> void:
	_buf_t -= delta
	for a in ["attack", "dodge", "jump"]:
		if _pressed(a):
			_buf = a
			_buf_t = 0.25


## The sword clip if this model has it, else the older mocap one.
func _clip(a: String, old: String) -> String:
	return a if _swordsman else old


func _move_input() -> Vector3:
	if not input_enabled:
		return Vector3.ZERO
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if touch_move.length() > 0.05:
		v = touch_move
	if not is_nan(lane):
		return Vector3(v.x if absf(v.x) > 0.2 else 0.0, 0, 0)
	var dir := Vector3(v.x, 0, v.y).rotated(Vector3.UP, cam_yaw)
	return dir


func _process(delta: float) -> void:
	if cloak == null:
		return
	var sp: float = absf(mount.velocity.x) / 11.0 if mount is CharacterBody3D else absf(velocity.x) / 9.0
	if mount:
		sp = maxf(sp, 0.45)              # lies back over the saddle even when standing
	_stream = lerpf(_stream, clampf(sp, 0.0, 1.0), minf(1.0, 4.0 * delta))
	cloak.set_shader_parameter("stream", _stream)
	cloak.set_shader_parameter("near_side", 1.0 if forward().x > 0.0 else -1.0)


func _physics_process(delta: float) -> void:
	_t += delta
	_iframes = maxf(0.0, _iframes - delta)
	_regen -= delta
	_read_buffer(delta)
	_tend_ward(delta)
	kindled = maxf(0.0, kindled - delta)
	_companion = maxf(0.0, _companion - delta)
	_wall = maxf(0.0, _wall - delta)
	answer_t = maxf(0.0, answer_t - delta)
	_over_t = maxf(0.0, _over_t - delta)
	_swap_t = maxf(0.0, _swap_t - delta)
	if _pressed("swap"):
		_swap_due = 0.9
	_swap_due -= delta
	if _pressed("final") and at_his_end():
		_final_due = 2.0
	_final_due -= delta
	if _final_due > 0.0 and state in [S.MOVE, S.BLOCK] and is_on_floor() and mount == null and input_enabled:      # pressed in the middle of a cut: as soon as it is over
		var last := ending()
		if last:
			_final_due = 0.0
			_sunset(last)
	if _swap_due > 0.0 and state in [S.MOVE, S.BLOCK] and spear:      # asked for in the middle of a cut: as soon as it is over
		_swap_due = 0.0
		swap()
	if is_on_floor():
		_air_dodge = false
		_left_t = 0.0
	else:
		_left_t += delta
	if _regen <= 0.0 and stamina < MAX_ST and state != S.BLOCK:
		stamina = minf(MAX_ST, stamina + 35.0 * delta)
		stamina_changed.emit(stamina, MAX_ST)
	if mount != null:
		_ride_step(delta)
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	if saddling:                          # one leg still over the horse
		velocity.x = 0.0
		_play("idle", 0.2)
		move_and_slide()
		return
	match state:
		S.MOVE: _st_move(delta)
		S.ATTACK, S.HEAVY: _st_attack(delta)
		S.BLOCK: _st_block(delta)
		S.DODGE: _st_dodge(delta)
		S.HURT:
			_brake(delta, 12.0)
			if _t > _hurt_len:
				_go(S.MOVE)
		S.DEAD: _brake(delta, 12.0)
		S.SPECIAL: _st_special(delta)
	if not is_nan(lane):
		velocity.z = 0.0
		if is_on_floor() and state != S.DODGE and state != S.SPECIAL and _man_in_way(signf(velocity.x)):
			velocity.x = 0.0             # fight him or roll past him
	move_and_slide()
	if not is_nan(lane):
		global_position.z = lane
	if _was_air and is_on_floor() and velocity.y <= 0.0:
		Combat3D.dust(global_position + Vector3(0, 0.05, 0), 0.8)
		Audio.sfx("land", 0.1, -8.0)
	_was_air = not is_on_floor()
	if feet:
		var stick := _move_input().x
		if _anim.current_animation != "walk":
			feet.stride = 1.0
		feet.tell(self, velocity, is_on_floor(), state == S.MOVE and not at_peace, _turning == "" and not with_bhala() and not with_bow() and not _empty_handed, stick)
	_hold_shield(delta)
	if _trail:
		var on := state in [S.ATTACK, S.HEAVY, S.SPECIAL]
		_trail.outer = 0.66 if with_bhala() else 0.0
		_trail.take_up(_light() if kindled > 0.0 else "")
		_trail.carried = false
		# only while the blade cuts: raising it paints nothing
		_trail.on = on and (_cut == SUNSET or _cut.is_empty() or (_t > _cut.hit - 0.10 and _t < maxf(_cut.cancel, _cut.hit + 0.28))) and not _cut.has("thrust") and (spear == null or is_nan(spear.drive)) and not with_bow()


# ------------------------------------------------------------------ riding

var saddling: Saddling              ## on his way into the saddle, or out of it

func mount_on(horse: Node3D) -> void:
	mount = horse
	if held != "talwar":                  # from the saddle it is the sword, unless the chapter gives him a spear
		arm()
	velocity = Vector3.ZERO
	if _ride == null:
		var sk: Skeleton3D = _model.find_child("Skeleton3D", true, false)
		_ride = RidePose.new()
		_ride.blade_bone = _blade.get("bone", -1)
		if not _blade.is_empty():
			_ride.blade_dir = (_blade.tip as Vector3).normalized()
		_seat_hips(sk)
		sk.add_child(_ride)
	if tricks == null:
		tricks = RideTricks.new(self)
	tricks.stop()
	_ride.active = true
	_dress(true)
	_go(S.MOVE)
	_play("idle", 0.2)


## Takes the hips of the standing idle as the seat for every clip.
func _seat_hips(sk: Skeleton3D) -> void:
	var a: Animation = _anim.get_animation("idle") if _anim and _anim.has_animation("idle") else null
	if a == null:
		return
	var hips := sk.find_bone("Hips")
	var pos := sk.get_bone_rest(hips).origin
	var rot := sk.get_bone_rest(hips).basis.get_rotation_quaternion()
	for i in a.get_track_count():
		if a.track_get_path(i).get_concatenated_subnames() != "Hips":
			continue
		match a.track_get_type(i):
			Animation.TYPE_POSITION_3D: pos = a.position_track_interpolate(i, 0.0) * sk.motion_scale
			Animation.TYPE_ROTATION_3D: rot = a.rotation_track_interpolate(i, 0.0)
	_ride.seat = Transform3D(Basis(rot), pos)
	_ride.seated = true


## The skirt of the coat is cut twice: whole for a man on his feet, parted over
## the thighs for the saddle.
func _dress(riding: bool) -> void:
	for mi in _model.find_children("*skirt_*", "MeshInstance3D", true, false):
		(mi as Node3D).visible = ("_rideskirt" in mi.name) == riding
	for mi in _model.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).get_surface_override_material_count() == 0:
			continue                                     # the string of a bow that is not drawn
		var m := (mi as MeshInstance3D).get_surface_override_material(0) as ShaderMaterial
		if m and m.shader == preload("res://shaders/painted.gdshader"):
			m.set_shader_parameter("tuck", 0.0 if riding else 0.14)


func dismount(at: Vector3) -> void:
	mount = null
	if held != "talwar":
		arm()
	if _ride:
		_ride.active = false
	_dress(false)
	global_position = at
	rotation = Vector3(0, rotation.y, 0)
	velocity = Vector3.ZERO
	_go(S.MOVE)


func _ride_step(delta: float) -> void:
	var stunt := tricks.what
	tricks.step(delta)
	match state:
		S.MOVE:
			_play("idle", 0.25, 1.4)
			if _buffered("attack"):
				if instead_of_cut.is_valid():
					instead_of_cut.call()
				else:
					_start_attack(0)
			elif _pressed("special") and not instead_of_cut.is_valid() and veer >= MAX_VEER:
				_start_attack(2)
				_call_out()
				veer = 0.0
				veer_changed.emit(veer, MAX_VEER)
			elif _held("block"):
				_block_t = 0.0
				_go(S.BLOCK)
			elif _pressed("jump") and mount.has_method("jump") and stunt == "" and tricks.what == "":
				mount.jump()
		S.ATTACK, S.HEAVY: _st_attack(delta)
		S.BLOCK: _st_block(delta)
		S.HURT:
			if _t > 0.3:
				_go(S.MOVE)
		_:
			pass
	if _pressed("jump") and state != S.MOVE and mount.has_method("jump") and stunt == "" and tricks.what == "":
		mount.jump()
	if is_instance_valid(mount):
		var seat: Transform3D = mount.seat_transform()
		global_position = seat.origin
		rotation.y = mount.facing_yaw()
		if _ride:
			_ride.bob = mount.bob() if mount.has_method("bob") else 0.0
			_ride.cut_t = _t if state in [S.ATTACK, S.HEAVY] else -1.0
			# he leans out of the saddle behind the cut
			_ride.lean = move_toward(_ride.lean, 1.0 if state in [S.ATTACK, S.HEAVY] and _t < _cut.cancel else 0.0, 7.0 * delta)
	if _trail:
		_trail.carried = true
		_trail.on = state in [S.ATTACK, S.HEAVY] and _t > 0.12 and _t < 0.40      # RidePose.CUT_KEYS: from the top to the end of the cut


func _go(s: S) -> void:
	state = s
	_stand_up()
	remove_meta("sent")
	remove_meta("shown")
	_t = 0.0
	_hit_done = false
	_struck.clear()
	_helped = false
	_last_blade = []
	_bite = 0.0
	if spear:
		spear.whirl = false
		spear.level = false
		spear.plunge = false
		spear.drive = NAN
	if with_bow():
		bow.went(s)


func _brake(delta: float, k: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, k * delta)
	velocity.z = move_toward(velocity.z, 0.0, k * delta)


func _face(dir: Vector3, delta: float, rate := 12.0) -> void:
	if not is_nan(lane):
		if absf(dir.x) < 0.05:
			return
		dir = Vector3(signf(dir.x), 0, 0)
		rate = maxf(rate, 18.0)
	if dir.length() < 0.05:
		return
	var target := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target, minf(1.0, rate * delta))


func forward() -> Vector3:
	return -global_transform.basis.z


func _st_move(delta: float) -> void:
	var dir := _move_input()
	var mag := minf(1.0, dir.length())
	# the further the thumb, the faster, without a step between walking and running
	var speed := lerpf(WALK * 0.6, WALK, clampf((mag - 0.2) / 0.3, 0.0, 1.0))
	if not at_peace:
		speed = lerpf(speed, RUN, smoothstep(0.5, 0.88, mag))
	var want := dir.normalized() * speed if mag > 0.05 else Vector3.ZERO
	velocity.x = move_toward(velocity.x, want.x, ACCEL * delta)
	velocity.z = move_toward(velocity.z, want.z, ACCEL * delta)
	_face(dir, delta)
	var hs := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor():
		_play(_clip("air", "jump"), 0.2)
	elif hs > 3.5:
		_play(_clip("sprint", "run"), 0.2, hs / RUN)
	elif hs > 0.3:
		_play("walk", 0.2, feet.walk(hs, WALK_CLIP) if feet else maxf(0.6, hs / WALK))
	else:
		_play(_clip("guard", "idle") if _nearest_foe(8.0) else "idle", 0.25)
	if is_on_floor() and hs > 0.8:          # a footfall each half of the stride
		var half := int(_anim.current_animation_position / maxf(0.01, _anim.current_animation_length) * 2.0)
		if half != _stride:
			_stride = half
			Audio.sfx("step", 0.06, -4.0 if hs > 3.5 else -9.0)
	if at_peace:                                # nobody to fight, and nothing to run from
		return
	# asked for a moment before he lands, or a moment after the edge has gone from under him
	if (is_on_floor() or (_left_t < LATE and velocity.y <= 0.0)) and _buffered("jump"):
		_left_t = LATE
		velocity.y = JUMP
		_play(_clip("air", "jump"), 0.12)
		Audio.sfx("jump", 0.1, -8.0)
	elif not is_nan(lane) and mag > 0.3 and is_on_floor() and is_on_wall():
		_push_t += delta                   # a log or a low step: he goes over it by himself
		if _push_t > 0.05 and _can_step(signf(dir.x)):
			_push_t = 0.0
			velocity.y = 5.4
			_play(_clip("air", "jump"), 0.12)
			Audio.sfx("jump", 0.1, -12.0)
	else:
		_push_t = 0.0
	if _pressed("throw") and chakram_ready and stamina >= 15.0:
		throw_chakram()
	if _held("attack"):
		_held_attack += delta
	if not is_on_floor() and _swordsman and not is_nan(lane) and _t > 0.1 and _buffered("attack"):
		_wheel()
		return
	if _pressed("special") and is_on_floor():
		var last := ending()
		if last:
			_sunset(last)
			return
	if _buffered("attack"):
		_held_attack = 0.0
		var f := _finish_target()
		if f:
			f.finish(self)
			veer = minf(MAX_VEER, veer + 15.0 * _sun_k)
			veer_changed.emit(veer, MAX_VEER)
			if with_bow():
				butt()
			else:
				_start_attack(2)
		elif with_bow():
			if is_on_floor():
				_start_attack(0)
		else:
			_start_attack(0)
	elif _pressed("special") and veer >= MAX_VEER:
		if is_on_floor() or is_nan(lane):
			_start_special(dir.x)
		elif _swordsman:
			_spend("stoop")
			_stoop()
	elif _held("block") and is_on_floor():
		_block_t = 0.0
		_go(S.BLOCK)
	elif stamina >= 20.0 and (is_on_floor() or not _air_dodge) and _buffered("dodge"):
		_start_dodge(dir if dir.length() > 0.1 else _through())


## Without a word from the stick he rolls ahead, but under a charge he rolls
## through it, not along with it.
func _through() -> Vector3:
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f.alive() and f.tricks and f.tricks.now in ["charge", "storm"] and f.tricks._step == 1 and absf(f.global_position.y - global_position.y) < 1.0:
			var gap: float = f.global_position.x - global_position.x
			if absf(gap) < 4.5 and gap * f.velocity.x < 0.0:
				return Vector3(signf(gap), 0, 0)
	return forward()


## What stands in his way is knee-high, with room for him on top.
func _can_step(dx: float) -> bool:
	var up := Vector3(0, 0.95, 0)
	return not test_move(global_transform, up) and not test_move(global_transform.translated(up), Vector3(dx * 0.6, 0, 0))


func _use_stamina(v: float) -> void:
	stamina = maxf(0.0, stamina - v)
	_regen = 0.6
	stamina_changed.emit(stamina, MAX_ST)


# ------------------------------------------------------------------ combat

const ATTACKS := ["attack1", "attack2", "attack3"]  # older models only
## Each cut: length, the moment the blade is at full speed (hit), the earliest
## moment the next move may follow (cancel), damage, reach and the step in.
## Nothing cancels the wind-up: a swing is a commitment.
const CUTS := [
	{"clip": "slash", "from": 0.07, "len": 0.71, "hit": 0.16, "cancel": 0.31, "dmg": 13.0, "reach": 2.2, "heavy": false, "step": 3.4},
	{"clip": "backcut", "from": 0.06, "len": 0.72, "hit": 0.16, "cancel": 0.32, "dmg": 13.0, "reach": 2.2, "heavy": false, "step": 2.6},
	{"clip": "cleave", "from": 0.08, "len": 1.02, "hit": 0.34, "cancel": 0.62, "dmg": 27.0, "reach": 2.4, "heavy": true, "step": 4.2},
	{"clip": "backcut", "from": 0.0, "len": 0.92, "hit": 0.24, "cancel": 0.70, "dmg": 20.0, "reach": 2.5, "heavy": true, "step": 2.2, "round": true, "wide": 0.22},
]
## Out of a jump: he turns over in the air behind his blade. It goes over a
## raised shield, but not twice running.
const WHEEL := {"clip": "slash", "from": 0.10, "len": 0.66, "hit": 0.20, "cancel": 0.46, "dmg": 17.0, "reach": 2.3, "heavy": false, "step": 0.0, "round": true, "wide": 0.30}
## Out of a roll: up on his feet with a long cut across.
const PASS := {"clip": "backcut", "from": 0.06, "len": 0.62, "hit": 0.16, "cancel": 0.32, "dmg": 15.0, "reach": 2.5, "heavy": false, "step": 7.5}
## The same after a blow that found only air: nothing stops it.
const DAWN := {"clip": "backcut", "from": 0.06, "len": 0.66, "hit": 0.16, "cancel": 0.36, "dmg": 26.0, "reach": 2.7, "heavy": true, "step": 9.0, "over": true}

signal slipped                      ## a blow went through where he had just been
signal formed(which: String)       ## one of SunForms.FORMS
signal skilled(id: String)         ## the skill of one of his arms has just told (ArmSkills)
signal kindled_now                  ## the sun is in his blade
var kindled := 0.0                  ## for this long
var answer_t := 0.0                 ## and for this long his next cut is DAWN
var wheels := 0
var slips := 0
var _over_t := 0.0                  ## until the wheel goes over a guard again
var _turning := ""                  ## how his body turns with the cut: "over", "round"
var _air_dodge := false


## A parry, a blow slipped, one of his great powers: his blade takes fire. It
## cuts a fifth deeper, and the fourth cut sends the sun out before it.
func kindle(seconds: float, quiet := false) -> void:
	if not _swordsman or is_nan(lane):
		return
	if kindled <= 0.0 and state != S.DEAD and not quiet:
		var on := global_position + Vector3(forward().x * 0.4, 1.2, 0.2)       # on the steel, never in his face
		if held == "talwar" and not _blade.is_empty():
			var b := Combat3D.blade_world(_blade)
			on = (b[0] as Vector3).lerp(b[1], 0.6) + Vector3(0, 0, 0.1)
		Combat3D.flash(on, Color(1.0, 0.72, 0.3), 0.8, 0.0, 0.22)
		Element.spray(_light(), on, Vector3.UP, 14)
		kindled_now.emit()
	kindled = maxf(kindled, seconds)


## His body goes round with the blade, about his middle.
func _spin(k: float) -> void:
	k = smoothstep(0.0, 1.0, clampf(k, 0.0, 1.0))
	var b := Basis(Vector3.RIGHT, -TAU * k) if _turning == "over" else Basis(Vector3.UP, TAU * k)
	var mid := Vector3(0, 0.95, 0) if _turning == "over" else Vector3.ZERO
	_model.position = mid - b * mid
	_model.basis = b * _stands


var _stands := Basis.IDENTITY


func _stand_up() -> void:
	if _turning != "":
		_turning = ""
		_model.position = Vector3.ZERO
		_model.basis = _stands


func _begin_turn(how: String) -> void:
	_stand_up()
	_stands = _model.basis
	_turning = how


## No arrow left, or no time for one: with the bow itself.
func butt() -> void:
	_buf = ""
	_combo = 3                            # nothing follows from it
	_go(S.ATTACK)
	bow.hold.aside = true
	_cut = HeroBow.BUTT
	_snap_to_nearest_foe()
	_act(_cut.clip, 0.07, 1.0, _cut.from)
	Audio.sfx("swing", 0.1, -5.0, 0.8)


func _wheel() -> void:
	if with_bow():
		if bow.left <= 0:
			butt()
			return
		if "b_fall" in bow.stars:
			formed.emit("b_fall")
		_use_stamina(10.0 * _tire_k)
		bow.start("fall")
		return
	_buf = ""
	_combo = 1
	wheels += 1
	var hail := _knows("s_hail")
	formed.emit("s_hail" if hail else "wheel")
	_use_stamina(10.0 * _tire_k)
	_go(S.ATTACK)
	_cut = HAIL if hail else WHEEL
	velocity.y = maxf(velocity.y, 2.4)
	_snap_to_nearest_foe()
	velocity.x = forward().x * maxf(absf(velocity.x), 2.6)
	if hail:
		_act("cleave", 0.05, 1.0, 0.10)
	else:
		_act("slash", 0.04, 0.8, 0.10)
		_begin_turn("over")
	Audio.sfx("swing_heavy", 0.1, -3.0, 1.2)


func _passing_cut() -> void:
	if with_bow():
		if bow.left > 0:
			formed.emit("b_step")
			_use_stamina(8.0 * _tire_k)
		bow.start("over" if answer_t > 0.0 else "step")
		answer_t = 0.0
		return
	_buf = ""
	_combo = 1
	var dawn := answer_t > 0.0
	answer_t = 0.0
	_use_stamina(8.0 * _tire_k)
	_go(S.ATTACK)
	var gust := _knows("s_step")
	_cut = (GUST_ANSWER if gust else DAWN) if dawn else (GUST if gust else PASS)
	formed.emit("s_step" if gust else "sunrise")
	_snap_to_nearest_foe()
	_act(_cut.clip, 0.05, 1.0, _cut.from)
	Audio.sfx("swing_heavy" if dawn else "swing", 0.1, -2.0, 1.1)
	if dawn:
		_iframes = maxf(_iframes, 0.25)
		Combat3D.flash(global_position + Vector3(forward().x, 1.3, 0.2), Color(1.0, 0.8, 0.42), 2.0, 0.0, 0.2)


## A blow has gone through where he was a moment ago.
func _slip_by() -> void:
	if has_meta("slipped_by") or not _swordsman or is_nan(lane) or mount != null:
		return
	set_meta("slipped_by", true)
	slips += 1
	answer_t = 1.6
	veer = minf(MAX_VEER, veer + 12.0 * _sun_k)
	veer_changed.emit(veer, MAX_VEER)
	kindle(5.0)
	Audio.sfx("parry", 0.0, -9.0, 1.5)
	slipped.emit()


func _start_attack(i: int) -> void:
	if with_bow():
		bow.start("over" if answer_t > 0.0 else "")
		answer_t = 0.0
		return
	if answer_t > 0.0 and i < 2 and mount == null and is_on_floor():
		_passing_cut()
		return
	_combo = i
	_buf = ""
	_use_stamina((14.0 if i >= 2 else 8.0) * _tire_k)
	_go(S.HEAVY if i >= 2 and _swordsman else S.ATTACK)
	if _swordsman:
		_from_up = tricks.cut_from() if mount != null else 1.0
		_cut = _moves(i) if mount == null else RIDE_CUT     # one cut from the saddle: down along the flank
		_act(_cut.clip, 0.09 if i < 2 else 0.12, 1.0, _cut.from)
	else:
		_play(ATTACKS[i], 0.08, 1.35)
		var l := _clip_len()
		_cut = {"len": l, "hit": l * 0.42, "cancel": l * 0.72, "dmg": [12.0, 12.0, 18.0][i], "reach": 2.0, "heavy": false, "step": 0.0}
	_snap_to_nearest_foe()
	_poise = 0.0
	if mount:
		# tapped late: less wind-up, so the blade still meets him
		var m := _time_to_meet()
		if m < CUT_MEETS:
			_t = CUT_MEETS - maxf(m, 0.1)
	if with_bhala() and _cut.has("thrust"):        # a point goes through the air with less noise than an edge, and sharper
		Audio.sfx("swing_heavy" if i >= 2 else "swing", 0.08, -7.0 if i < 2 else -4.0, 1.45 if i < 2 else 1.25)
	else:
		Audio.sfx("swing_heavy" if i >= 2 and _swordsman else "swing", 0.12, -5.0)
	if i == 3 and _cut.has("round"):
		_begin_turn("round")
		formed.emit("s_ring" if with_bhala() else "noon")


## The bhala: two thrusts, the shaft brought down from above, and a long lunge
## or, once it is his, the whirlwind. It reaches a step further than the sword
## and needs that step: on a man who stands right before him it does less.
## thrust: how much the point rises.
const THRUSTS := [
	{"clip": "slash", "from": 0.07, "len": 0.70, "hit": 0.18, "cancel": 0.35, "dmg": 12.0, "reach": 3.0, "heavy": false, "step": 1.6, "thrust": 0.0},
	{"clip": "backcut", "from": 0.06, "len": 0.72, "hit": 0.18, "cancel": 0.36, "dmg": 12.0, "reach": 3.0, "heavy": false, "step": 1.6, "thrust": 0.12},
	{"clip": "cleave", "from": 0.08, "len": 1.02, "hit": 0.34, "cancel": 0.64, "dmg": 25.0, "reach": 3.0, "heavy": true, "step": 2.4},
	{"clip": "slash", "from": 0.02, "len": 0.98, "hit": 0.28, "cancel": 0.72, "dmg": 20.0, "reach": 3.3, "heavy": true, "step": 4.0, "thrust": 0.04},
]
const WHIRL := {"clip": "backcut", "from": 0.0, "len": 0.94, "hit": 0.24, "cancel": 0.72, "dmg": 20.0, "reach": 3.0, "heavy": true, "step": 1.4, "round": true, "wide": 0.22}
const HAIL := {"clip": "cleave", "from": 0.10, "len": 0.66, "hit": 0.22, "cancel": 0.46, "dmg": 17.0, "reach": 2.8, "heavy": false, "step": 0.0, "thrust": -0.75, "wide": 0.30}
const GUST := {"clip": "backcut", "from": 0.06, "len": 0.62, "hit": 0.16, "cancel": 0.34, "dmg": 15.0, "reach": 3.2, "heavy": false, "step": 7.5, "thrust": 0.0}
const GUST_ANSWER := {"clip": "backcut", "from": 0.06, "len": 0.66, "hit": 0.16, "cancel": 0.38, "dmg": 26.0, "reach": 3.4, "heavy": true, "step": 9.0, "over": true, "thrust": 0.04}
const NEAR := 1.75                 ## closer than this the point is past him
const NEAR_K := 0.85
const FAR_K := 1.1


func _moves(i: int) -> Dictionary:
	if not with_bhala():
		return CUTS[i]
	return WHIRL if i == 3 and _knows("s_ring") else THRUSTS[i]


## A thrust of his goes home: the line of light, once for each.
func _show_thrust() -> void:
	set_meta("shown", true)
	var dx := signf(forward().x)
	var up: float = 0.04 + float(_cut.thrust)
	var lit := kindled > 0.0
	var big: bool = _cut.heavy
	spear.paint(3.3 if lit else 0.0, (0.40 if big else 0.26) if lit else 0.24 if big else 0.16, lit)
	if big and is_on_floor():                       # the rear foot drives him
		Combat3D.dust(global_position + Vector3(-dx * 0.5, 0.05, 0), 0.9)
	if lit:
		Element.spray("gale", global_position + Vector3(dx, 1.1 + up, 0.1) + Vector3(dx, up, 0) * 1.2, Vector3(forward().x, 0.2, 0), 7)


## From the saddle: when in the cut the blade reaches a man beside the horse,
## and when the raised sword may wait for him.
const RIDE_CUT := {"clip": "slash", "from": 0.0, "len": 0.78, "hit": 0.23, "cancel": 0.38, "dmg": 13.0, "reach": 2.2, "heavy": false, "step": 0.0}
const CUT_MEETS := 0.29
const POISE_AT := 0.13
var _poise := 0.0
var _from_up := 1.0              ## the mounted cut is worth more out of the stand on the saddle


## Seconds until the next man ahead is where the mounted cut lands.
func _time_to_meet() -> float:
	var best := INF
	for f in get_tree().get_nodes_in_group("foe3d"):
		if not f.alive() or f in _struck or absf(f.global_position.y - mount.global_position.y) > 1.5:
			continue
		var dx: float = (f.global_position.x - global_position.x) * signf(forward().x)
		if dx < -0.2 or dx > 9.0:
			continue
		var closing: float = maxf(2.0, (mount.velocity.x - f.velocity.x) * signf(forward().x))
		best = minf(best, maxf(0.0, dx - 0.8) / closing)
	return best


func _start_heavy() -> void:
	if _swordsman:
		_use_stamina(8.0 * _tire_k)
		_start_attack(2)
		return
	_use_stamina(20.0)
	_go(S.HEAVY)
	_play("heavy", 0.1, 1.2)
	var l := _clip_len()
	_cut = {"len": l, "hit": l * 0.42, "cancel": l, "dmg": 30.0, "reach": 2.4, "heavy": true, "step": 0.0}
	Audio.sfx("swing", 0.05, -3.0)


func _snap_to_nearest_foe() -> void:
	var f := _nearest_foe(3.5)
	if f:
		var d := f.global_position - global_position
		rotation.y = atan2(-d.x, -d.z)


func _clip_len() -> float:
	return _anim.current_animation_length / maxf(0.01, _anim.speed_scale)


func _st_attack(delta: float) -> void:
	if _cut.has("bow"):
		bow.step(delta)
		return
	# a short step in behind the blade, never through the man in front
	var f := _nearest_foe(3.5)
	var room := f == null or absf(f.global_position.x - global_position.x) > (2.05 if _cut.has("thrust") else Foe3D.SPACE + 0.05) or is_nan(lane)
	if mount == null and not is_on_floor():
		pass                                 # a cut in the air does not shorten the jump
	elif mount == null and f == null and not is_nan(lane) and _move_input().x * forward().x > 0.3:
		# nobody near and the stick held: he cuts as he goes, and is not rooted to the spot
		velocity.x = move_toward(velocity.x, signf(forward().x) * RUN * 0.62, 30.0 * delta)
		velocity.z = 0.0
		if is_on_wall() and _can_step(signf(forward().x)):
			velocity.y = 5.4
	elif mount == null and _cut.step > 0.0 and room and _t > _cut.hit - 0.14 and _t < _cut.hit + 0.04:
		var push: float = _cut.step * 1.57 * sin(PI * clampf((_t - _cut.hit + 0.14) / 0.18, 0.0, 1.0))   # swells and dies away
		velocity.x = forward().x * push
		velocity.z = forward().z * push
	else:
		_brake(delta, 24.0)
	if mount and _t >= POISE_AT and _t < POISE_AT + 0.05:
		# sword raised, waiting for the man to come within reach
		var m := _time_to_meet()
		if _poise < 0.8 and m < 0.9 and m > CUT_MEETS - POISE_AT:
			_t -= delta
			_poise += delta
			_anim.speed_scale = 0.0          # the whole body holds, not only the arm
		elif _poise > 0.0:
			_anim.speed_scale = 1.0
	if _bite > 0.0:                      # the blade drags through what it hit
		_bite -= delta
		_t -= delta * 0.65
		if _bite <= 0.0:
			_anim.speed_scale = 1.0
	if _turning != "":
		_spin((_t - 0.03) / (_cut.hit + 0.24))
		if _cut == WHEEL and is_on_floor() and _t > 0.3 and _t < _cut.len - 0.14:
			_t = _cut.len - 0.14               # he lands on his feet and is ready
			_stand_up()
	if mount == null and _swordsman and _bite <= 0.0 and _cut != CRY and _cut != STOOP:
		_anim.speed_scale = _flow()
	if _cut.has("thrust") and spear and not has_meta("shown") and _t >= _cut.hit:
		_show_thrust()
	elif _cut == WHIRL and not has_meta("shown") and _t >= _cut.hit - 0.08:
		set_meta("shown", true)
		Element.arc("gale" if kindled > 0.0 else "steel", global_position + Vector3(0, 1.15, 0.05), Element.lie(forward().x, 78.0), 2.3, 350.0, 0.34, 1.1)
	_sweep()
	if _combo == 3 and kindled > 0.0 and not has_meta("sent") and _t >= _cut.hit and mount == null and state == S.HEAVY:
		set_meta("sent", true)
		ElementWave.throw_it(self, _light(), forward().x, 14.0 * _cut_k, 7.0, 12.0)
	if _hit_done and mount == null and stamina >= 20.0 and _t > _cut.hit + 0.08 and _buffered("dodge"):
		var d := _move_input()
		_start_dodge(d if d.length() > 0.1 else forward())
		return
	if mount == null and _t > _cut.hit + 0.1 and _held("block") and is_on_floor():
		_block_t = 0.0                       # the blow is struck: the shield may come up
		_go(S.BLOCK)
		return
	if _t >= _cut.cancel:
		if _buffered("attack") and (_combo < (3 if _swordsman and not is_nan(lane) else 2) or mount) and stamina > 0.0 and (is_on_floor() or mount):
			_start_attack(_combo + 1 if mount == null else 0)
			return
		if mount == null and _held("attack") and state == S.ATTACK and _combo < 2 and stamina > 20.0 and not Input.is_action_just_pressed("attack"):
			_start_heavy()
			return
		if mount == null and _held("block") and is_on_floor():
			_block_t = 0.0
			_go(S.BLOCK)
			return
	if _t >= _cut.len:
		_go(S.MOVE)


## A cut is not walked through at one speed. He gathers himself, the blade goes
## through in a flash, and the end of it stands a moment. The blade is where it
## always was at `hit`, so nothing about the fight changes.
const FLASH := 1.9

func _flow() -> float:
	var hit: float = _cut.hit
	if _t < hit - 0.05:
		return maxf(0.3, (hit - 0.05 * FLASH) / (hit - 0.05))
	if _t < hit + 0.07:
		return FLASH
	if _t < _cut.cancel:
		return lerpf(FLASH, 0.42, smoothstep(0.0, 0.09, _t - hit - 0.07))
	return 0.95


func _blade_now() -> Array:
	if with_bhala():
		return spear.line()
	if mount and _ride and _ride.blade_pose != Transform3D.IDENTITY:
		var t: Transform3D = (_blade.skeleton as Skeleton3D).global_transform * _ride.blade_pose
		return [t * _blade.hilt, t * _blade.tip]
	return Combat3D.blade_world(_blade)


## The blade itself decides: while it is moving fast, whatever it passes
## through is struck, at the place and the moment it touches. A foe well within
## reach whom the blade slips past is still struck as it ends, so a fair swing
## never fails for a few centimetres.
func _sweep() -> void:
	if _blade.is_empty():
		if not _hit_done and _t >= _cut.hit:
			_hit_done = true
			_strike(_cut.reach, 75.0, _cut.dmg, _cut.heavy)
		return
	var now: Array = _blade_now()
	var early := 0.12 if mount else 0.0 if _cut.has("thrust") else 0.07       # a thrust strikes when it is out, not when it is drawn back
	var late: float = 0.2 if mount else float(_cut.get("wide", 0.1))
	if _t >= _cut.hit - early and _t <= _cut.hit + late:
		var was: Array = _last_blade if not _last_blade.is_empty() else now
		for f in get_tree().get_nodes_in_group("foe3d"):
			if not f.alive() or f in _struck or not _in_reach(f, _cut.reach + (0.5 if not _cut.has("round") else 0.0), 180.0 if _cut.has("round") else 100.0):
				continue
			var top: Vector3 = f.global_position + Vector3(0, 1.75, 0)
			var foot: Vector3 = f.global_position + Vector3(0, 0.3, 0)
			for k in 5:
				var w := k / 4.0
				var c := Geometry3D.get_closest_points_between_segments(was[0].lerp(now[0], w), was[1].lerp(now[1], w), foot, top)
				if c[0].distance_to(c[1]) < (0.42 if mount else 0.45):
					_struck.append(f)
					contacts += 1
					_land(f, c[0].lerp(c[1], 0.4), _cut.dmg, _cut.heavy, now[1] - was[1])
					break
			if state not in [S.ATTACK, S.HEAVY]:
				return                        # thrown back by a clash
		if not mount and _t >= _cut.hit and not _helped:
			_helped = true                    # and into the fight beside him
			for b in get_tree().get_nodes_in_group("war_band"):
				if b.cut_by(self, _cut.reach, _cut.dmg * _cut_k, _cut.heavy):
					_feel(0.05, 2.0, 20)
		for o in get_tree().get_nodes_in_group("choppable"):
			var d: Vector3 = o.global_position - global_position
			if o in _struck or mount or absf(d.x) > _cut.reach or d.x * forward().x < 0.0:
				continue
			_struck.append(o)
			o.chop(o.global_position + Vector3(-signf(d.x) * 0.4, 0.9, 0), forward(), _cut.heavy)
			_feel(0.07, 3.0, 25)
	elif _t > _cut.hit + late and not _hit_done:
		_hit_done = true
		_strike(_cut.reach - 0.2, 180.0 if _cut.has("round") else 60.0, _cut.dmg, _cut.heavy)
	_last_blade = now


func _in_reach(f: Foe3D, reach: float, cone_deg: float) -> bool:
	var d: Vector3 = f.global_position - global_position
	if absf(d.y) > 2.2:
		return false
	d.y = 0
	if d.length() > reach + (1.0 if mount != null else 0.0):   # from the saddle the talwar reaches further
		return false
	return d.length() < 0.2 or rad_to_deg(forward().angle_to(d.normalized())) <= cone_deg


## Contact: time holds, the blade drags, the camera and the phone feel it.
func _feel(hold: float, shake: float, ms: int) -> void:
	_bite = maxf(_bite, 0.07)
	_anim.speed_scale = 0.35
	Combat3D.hitstop(hold)
	Combat3D.rumble(shake, ms)


## The blade meets foe `f` at `at`, moving along `sweep`.
func _land(f: Foe3D, at: Vector3, dmg: float, heavy: bool, sweep: Vector3) -> void:
	var d: Vector3 = f.global_position - global_position
	d.y = 0
	d = d.normalized() if d.length() > 0.05 else forward()
	if mount == null and f.is_cutting():
		# both blades are on their way: they meet
		f.clash(d)
		contacts_steel += 1
		_use_stamina(8.0)
		var mid := global_position.lerp(f.global_position, 0.5)
		Combat3D.sparks(Vector3(mid.x, at.y, at.z + 0.2), Vector3.UP, 30, true)
		Audio.sfx("parry", 0.1, 0.0)
		_feel(0.1, 5.0, 45)
		velocity.x = -d.x * 4.5
		velocity.z = -d.z * 4.5
		if stamina <= 0.0:                    # too tired to hold: thrown open
			_go(S.HURT)
			_hurt_len = 0.55
			if _swordsman:
				_act("hit", 0.04, 0.7)
		return
	var blow := {"damage": dmg * _cut_k * (3.0 * _from_up if mount != null else 1.0) * (1.2 if kindled > 0.0 else 1.0), "heavy": heavy, "dir": d, "source": self}
	blow.damage *= _skill_in(f, heavy)
	if with_bhala():
		blow.damage *= NEAR_K if absf(f.global_position.x - global_position.x) < NEAR else FAR_K
		blow["push"] = 1.35
	if _cut.has("over") or (_cut in [WHEEL, HAIL] and _over_t <= 0.0):
		blow["over"] = true                   # not to be caught on a shield
		if _cut in [WHEEL, HAIL]:
			_over_t = 5.0
	var knew: int = f._seen                    # how well he has read these cuts already
	var res: String = f.take_hit(blow)
	if with_bhala():
		var end: Vector3 = spear.line()[1]
		if _cut.has("thrust"):                 # what is struck is struck at the point
			at = Vector3(clampf(end.x, minf(global_position.x, f.global_position.x - d.x * 0.18), maxf(global_position.x, f.global_position.x - d.x * 0.18)), clampf(end.y, f.global_position.y + 0.8, f.global_position.y + 1.6), end.z + 0.1)
			spear.met(res == "guarded", heavy)
			if res != "guarded" and res != "ignored" and absf(f.global_position.x - global_position.x) >= NEAR and _cut.has("thrust"):
				# at the full length of the spear: that is where it is strongest, and it shows
				full_thrusts += 1
				Element.arc("gale", at + Vector3(d.x * 0.25, 0, 0), Element.lie(d.x, 90.0), 0.55 if heavy else 0.38, 350.0, 0.20, 0.8)
	if res == "guarded" and heavy and has_skill("khan_gurz") and f.archetype == "captain" and knew < 2:
		f.add_posture(ArmSkills.THUNDER * _force_k)
		skilled.emit("khan_gurz")
	if _cut in [PASS, DAWN] and res != "guarded" and has_skill("salar_shamshir"):
		_second_fang(f, float(blow.damage), d)
	if res == "guarded":
		# steel meets steel: sparks, a clang, and our blade is thrown back
		contacts_steel += 1
		Combat3D.sparks(at, -d, 20, true)
		Audio.sfx("block", 0.08, 1.0)
		velocity.x = -d.x * 2.5
		velocity.z = -d.z * 2.5
		_feel(0.06, 3.0, 22)
		return
	if res == "ignored":
		return
	f.flash_hit()
	if _cut == WHIRL and f.alive() and f.archetype in ["minion", "soldier", "spear", "archer", "musket"]:
		f.bowl_over(d)
	if kindled > 0.0:
		Element.spray(_light(), at, sweep.normalized() if sweep.length() > 0.01 else d, 9)
	Combat3D.cut_mark(at, sweep, 1.5 if heavy else 1.0)
	Combat3D.impact(at, sweep.normalized() if sweep.length() > 0.01 else -d)
	Audio.sfx("hit", 0.12, 1.0)
	Audio.sfx("heavy", 0.06, 0.0 if heavy or res == "killed" else -5.0, 0.72)      # weight under the cut
	_feel(0.16 if res == "killed" else (0.13 if heavy else 0.09), 8.0 if heavy else 4.0, 55 if heavy else 28)
	veer = minf(MAX_VEER, veer + 6.0 * _sun_k)
	veer_changed.emit(veer, MAX_VEER)
	struck.emit(1.0 if heavy else 0.5)


# ------------------------------------------------------------------ the skills of his arms

var _companion := 0.0            ## Old Companion: so long the next cut is worth more
var _wall := 0.0                 ## Unbroken Wall: until it stands again

## Learnt, and that very piece in his hand.
func has_skill(id: String) -> bool:
	return id in _arms_on and ArmSkills.learnt(id)


## What the blade he holds adds to this blow.
func _skill_in(f: Foe3D, _heavy: bool) -> float:
	var k := 1.0
	if _companion > 0.0 and has_skill("talwar"):
		_companion = 0.0
		k *= ArmSkills.COMPANION
		skilled.emit("talwar")
	if has_skill("khan_tegha") and mount == null and _combo > 0 and _combo < 4 and _cut == CUTS[_combo]:
		k *= 1.0 + ArmSkills.STORM * _combo
		if _combo == 3:
			skilled.emit("khan_tegha")
	if has_skill("sardar_tabar") and f.hp < f.max_hp * ArmSkills.HARVEST_FROM:
		k *= ArmSkills.HARVEST
		skilled.emit("sardar_tabar")
	return k


## The shamshir is drawn back through the same wound.
func _second_fang(f: Foe3D, harm: float, d: Vector3) -> void:
	await get_tree().create_timer(ArmSkills.FANG_AFTER, false).timeout
	if not is_instance_valid(f) or not f.is_inside_tree() or not is_inside_tree() or not f.alive() or state == S.DEAD:
		return
	var at := f.global_position + Vector3(-d.x * 0.2, 1.15, 0.1)
	if f.take_hit({"damage": harm * ArmSkills.FANG, "heavy": false, "dir": d, "source": self, "over": true}) in ["guarded", "ignored"]:
		return
	Combat3D.cut_mark(at, Vector3(-d.x, 0.5, 0), 1.0)
	Combat3D.impact(at, -d)
	Audio.sfx("hit", 0.1, -2.0, 1.25)
	skilled.emit("salar_shamshir")


## A blow has been turned aside: what the arms in his hands make of it.
func _turned() -> void:
	if has_skill("talwar"):
		_companion = ArmSkills.COMPANION_FOR
	if has_skill("dhal"):
		stamina = minf(MAX_ST, stamina + ArmSkills.BREATH)
		stamina_changed.emit(stamina, MAX_ST)
		skilled.emit("dhal")
	if has_skill("kiladar_dhal"):
		Combat3D.flash(global_position + Vector3(forward().x * 0.5, 1.4, 0.2), Color(1.0, 0.9, 0.6), 2.6, 0.0, 0.22)
		for f in get_tree().get_nodes_in_group("foe3d"):
			var off: Vector3 = f.global_position - global_position
			if not f.alive() or absf(off.y) > 1.6 or absf(off.x) > ArmSkills.DAZZLE_FAR or off.x * forward().x < 0.0:
				continue
			if f.archetype == "captain":
				f.add_posture(ArmSkills.DAZZLE)
			else:
				f.daunted(signf(off.x))
		skilled.emit("kiladar_dhal")


## Strikes every foe in a cone in front of us that the blade has not touched yet.
func _strike(reach: float, cone_deg: float, dmg: float, heavy: bool) -> void:
	for f in get_tree().get_nodes_in_group("foe3d"):
		if not f.alive() or f in _struck or not _in_reach(f, reach, cone_deg):
			continue
		_struck.append(f)
		near_misses += 1
		var d: Vector3 = f.global_position - global_position
		d.y = 0
		_land(f, f.global_position + Vector3(0, 1.25, 0) - d.normalized() * 0.25, dmg, heavy, d)
		if state not in [S.ATTACK, S.HEAVY]:
			return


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
	_help_t -= delta
	var dir := _move_input()
	if _shielded() and mount == null:
		# behind the shield he can still go forward, or give ground, step by step
		var way := 0.0 if absf(dir.x) < 0.3 or is_nan(lane) or _block_t < 0.12 else signf(dir.x)
		if way != 0.0 and not _man_in_way(way):
			velocity.x = move_toward(velocity.x, way * SHIELD_WALK, 12.0 * delta)
			velocity.z = 0.0
			_play("walk", 0.16)
			_anim.speed_scale = (feet.walk(SHIELD_WALK, WALK_CLIP) if feet else 1.15) * signf(way * forward().x)
		else:
			_brake(delta, 14.0)
			if _anim.current_animation != "guard" or _anim.current_animation_position > 0.3:
				_act("guard", 0.10, 0.0, 0.05)
			_anim.speed_scale = 0.14 * sin(_block_t * 2.6)      # he breathes
	elif _swordsman:
		_brake(delta, 14.0)
		if _anim.current_animation != "block":
			_act("block", 0.06)
		elif _anim.current_animation_position > 0.55:
			_anim.pause()
	else:
		_brake(delta, 14.0)
		if _anim.current_animation != "heavy":
			_anim.play("heavy", 0.1)
			_anim.seek(0.28, true)
		_anim.pause()
	var f := _nearest_foe(4.0)
	if f:
		_face(f.global_position - global_position, delta)
	if _pressed("special") and mount == null and ending():
		_sunset(ending())
		return
	if _pressed("special") and veer >= MAX_VEER and mount == null and _swordsman and not is_nan(lane):
		_spend("ward")
		_raise_ward()
		return
	if _block_t > 0.12 and _buffered("attack"):
		_start_attack(0)                       # the riposte
	elif mount == null and stamina >= 20.0 and _buffered("dodge"):
		var d := _move_input()
		_start_dodge(d if d.length() > 0.1 else -forward())
	elif not _held("block") and _help_t <= 0.0:
		_anim.play("idle", 0.15)
		_go(S.MOVE)


## A living foe stands at sword's length in direction `dx`.
func _man_in_way(dx: float) -> bool:
	for f in get_tree().get_nodes_in_group("foe3d"):
		var d: float = (f.global_position.x - global_position.x) * dx
		if f.alive() and d > 0.0 and d < Foe3D.SPACE and absf(f.global_position.y - global_position.y) < 1.2:
			return true
	return false


func _start_dodge(dir: Vector3) -> void:
	_use_stamina(20.0)
	Audio.sfx("dodge", 0.1, -6.0)
	Combat3D.dust(global_position + Vector3(0, 0.05, 0), 0.6)
	_go(S.DODGE)
	remove_meta("slipped_by")
	_iframes = 0.4
	if not is_on_floor():                    # out of a jump: once, and it carries him on
		_air_dodge = true
		velocity.y = maxf(velocity.y, 2.2)
	velocity.x = dir.normalized().x * 7.5
	velocity.z = dir.normalized().z * 7.5
	_face(dir, 1.0, 1.0)
	if _swordsman:
		_act("roll", 0.05, 2.1, 0.12)
	else:
		_play("dodge", 0.05, 1.6)


func _st_dodge(delta: float) -> void:
	_brake(delta, 9.0)
	if _t > 0.24 and _swordsman and not is_nan(lane) and mount == null and _buffered("attack"):
		if is_on_floor():
			_passing_cut()
		else:
			_wheel()
		return
	if _t > (0.6 if _swordsman else 0.5):
		_go(S.MOVE)


signal power_used(which: String)     ## cry | rush | ward | stoop


func _spend(which: String) -> void:
	kindle(6.0)
	veer = 0.0
	veer_changed.emit(veer, MAX_VEER)
	power_used.emit(which)


## Which of the three it is, the stick says; without an enemy near, the cry.
func _choose_power(stick: float) -> String:
	var f := _nearest_foe(8.0)
	if f == null or absf(stick) < 0.3:
		return "cry"
	return "rush" if stick * (f.global_position.x - global_position.x) > 0.0 else "ward"


func _start_special(stick := 0.0) -> void:
	if _swordsman and not is_nan(lane):
		var which := _choose_power(stick)
		_spend(which)
		if with_bow() and which != "ward":
			bow.power("comet" if which == "rush" and "b_comet" in bow.stars else "rain")
			return
		if which == "rush":
			formed.emit("s_gale" if _knows("s_gale") else "ray")
		elif which == "cry" and _knows("s_eye"):
			formed.emit("s_eye")
		match which:
			"rush": _rush()
			"ward": _raise_ward()
			_: _war_cry()
		return
	veer = 0.0
	veer_changed.emit(veer, MAX_VEER)
	_go(S.SPECIAL)
	_iframes = 0.6
	_play(_clip("cleave", "attack3"), 0.05, 1.4 if _swordsman else 1.8)


## On the lane his courage is a war cry: the sword goes up, the men in front of
## him waver, his own come running, and then the blade falls.
const CRY := {"clip": "cleave", "from": 0.0, "len": 1.5, "hit": 0.90, "cancel": 1.16, "dmg": 34.0, "reach": 2.6, "heavy": true, "step": 4.6}
const CRY_UP := 0.24             ## the clip rests here, sword raised,
const CRY_FALL := 0.72           ## until now
const CRY_FAR := 7.5
signal cried


func _war_cry() -> void:
	_go(S.SPECIAL)
	_combo = 2
	_cut = CRY
	_iframes = 1.0
	velocity.x = 0.0
	_snap_to_nearest_foe()
	_act("cleave", 0.12, 1.0)
	_call_out()
	if _knows("s_eye"):
		spear.whirl = true
		Element.arc("gale", global_position + Vector3(0, 2.0, 0.0), Element.lie(forward().x, 80.0), 2.4, 350.0, 0.5, 1.1)
	else:
		Element.arc(_light(), global_position + Vector3(0, 1.95, -0.5), Element.lie(forward().x), 1.7, 350.0, 0.9, 0.9)


## The spear goes round over his head: whoever stands within its length is
## struck once and thrown.
const EYE := 13.0
const EYE_FAR := 2.6

func _eye(delta: float) -> void:
	if fmod(_t, 0.16) < delta:
		Element.arc("gale", global_position + Vector3(0, 2.0 - _t * 0.8, 0.05), Element.lie(forward().x, 80.0), 2.5, 350.0, 0.26, 1.0)
		Audio.sfx("swing_heavy", 0.05, -4.0, 1.1)
	for f in get_tree().get_nodes_in_group("foe3d"):
		var d: Vector3 = f.global_position - global_position
		if not f.alive() or f.has_meta("eyed") or absf(d.x) > EYE_FAR or absf(d.y) > 1.2:
			continue
		f.set_meta("eyed", true)
		f.get_tree().create_timer(1.0, false).timeout.connect(f.remove_meta.bind("eyed"))
		var out := Vector3(signf(d.x + 0.01), 0, 0)
		f.take_hit({"damage": EYE * _cut_k, "heavy": true, "dir": out, "source": self, "power": true})
		f.flash_hit()
		Combat3D.impact(f.global_position + Vector3(0, 1.4, 0.15), out)
		if f.alive() and f.archetype != "captain":
			f.bowl_over(out)


func _call_out() -> void:
	stamina = MAX_ST
	stamina_changed.emit(stamina, MAX_ST)
	Audio.sfx("war_cry", 0.03, -1.0)
	Combat3D.dust(global_position + Vector3(0, 0.05, 0), 1.3)
	Combat3D.flash(global_position + Vector3(0, 2.3, 0.1), Color(1.0, 0.82, 0.45), 1.5, 0.0, 0.5)
	Combat3D.rumble(3.0, 60)
	for f in get_tree().get_nodes_in_group("foe3d"):
		var d: Vector3 = f.global_position - global_position
		if f.alive() and absf(d.x) < CRY_FAR and absf(d.y) < 1.5:
			f.daunted(signf(d.x), absf(d.x) * 0.035)
	cried.emit()


## The charge: through everybody in his way, one cut for each, and he stands
## behind them. It ends at a wall, at an edge, or after RUSH_FAR metres.
const RUSH := {"clip": "slash", "from": 0.07, "len": 0.75, "hit": 0.16, "cancel": 0.5, "dmg": 30.0, "reach": 2.2, "heavy": true, "step": 0.0}
const RUSH_FAR := 5.4
const RUSH_V := 17.0
var _rush_left := 0.0


func _rush() -> void:
	var f := _nearest_foe(8.0)
	var dx := signf(f.global_position.x - global_position.x) if f else signf(forward().x)
	var want := maxf(RUSH_FAR, absf(f.global_position.x - global_position.x) + 1.9 if f else 0.0)
	_go(S.SPECIAL)
	_cut = RUSH
	_iframes = 0.8
	_rush_left = Combat3D.clear_run(self, dx, minf(want, 8.5))
	rotation.y = atan2(-dx, 0.0)
	stamina = MAX_ST
	stamina_changed.emit(stamina, MAX_ST)
	if _knows("s_gale"):
		spear.level = true
		_act("slash", 0.04, 0.16 / 0.34)
		spear.paint(_rush_left + 3.0, 0.55, true, 0.42)
	else:
		_act("slash", 0.04, 0.16 / 0.34)
	Audio.sfx("swing_heavy", 0.05, 1.0, 1.15)
	Audio.sfx("nagara", 0.05, -8.0, 1.2)
	Combat3D.dust(global_position + Vector3(0, 0.05, 0), 1.4)
	Combat3D.flash(_blade_now()[1], _glint(), 1.6, 0.0, 0.25)


func _st_rush(delta: float) -> void:
	if _rush_left > 0.0:
		var dx := signf(forward().x)
		var on := minf(RUSH_V * delta, _rush_left)
		_rush_left -= on
		velocity.x = dx * on / delta
		if is_on_wall():
			_rush_left = 0.0
		if fmod(_t, 0.06) < delta:
			Combat3D.dust(global_position + Vector3(0, 0.05, 0), 0.7)
		for f in get_tree().get_nodes_in_group("foe3d"):
			if f.alive() and f not in _struck and absf(f.global_position.x - global_position.x) < 1.3 and absf(f.global_position.y - global_position.y) < 1.4:
				_struck.append(f)
				_cut_in_passing(f, dx)
		if _rush_left <= 0.0:
			_t = 0.0
			if spear:
				spear.level = false
			_act("cleave", 0.06, 1.0, 0.36)            # the blade follows through as he stops
		return
	_brake(delta, 60.0)
	if _t > 0.36:
		_struck.clear()
		_go(S.MOVE)


func _cut_in_passing(f: Foe3D, dx: float) -> void:
	var at: Vector3 = f.global_position + Vector3(-dx * 0.2, 1.2, 0.15)
	f.take_hit({"damage": RUSH.dmg * _cut_k, "heavy": true, "dir": Vector3(dx, 0, 0), "source": self, "shake": 1.5, "power": true})
	f.flash_hit()
	Combat3D.cut_mark(at, Vector3(dx, 0.25, 0), 1.7)
	if _knows("s_gale"):
		Element.spray("gale", at, Vector3(dx, 0.3, 0), 14, 1.4)
	else:
		Element.arc(_light(), at + Vector3(0, 0, 0.1), Element.lie(dx, 55.0 if _struck.size() % 2 else -55.0), 1.7, 200.0, 0.3)
	Combat3D.impact(at, Vector3(dx, 0, 0))
	Audio.sfx("hit", 0.12, 1.0)
	Combat3D.hitstop(0.05)
	Combat3D.rumble(6.0, 40)
	struck.emit(1.0)


## The falcon's stoop: from a jump straight down on them, sword first. The
## ground shakes, and whoever stands round it is thrown.
const STOOP := {"clip": "cleave", "from": 0.0, "len": 1.2, "hit": 0.4, "cancel": 0.9, "dmg": 32.0, "reach": 3.3, "heavy": true, "step": 0.0}
const STOOP_HANG := 0.2
var _down := false


func _stoop() -> void:
	if with_bow():
		bow.power("crown" if "b_crown" in bow.stars else "rain")
		return
	formed.emit("s_sky" if _knows("s_sky") else "falcon")
	_go(S.SPECIAL)
	_cut = STOOP
	if spear:
		spear.plunge = _knows("s_sky")
	_down = false
	_iframes = 1.4
	stamina = MAX_ST
	stamina_changed.emit(stamina, MAX_ST)
	velocity = Vector3(0.0, 4.6, 0.0)
	var f := _nearest_foe(5.5)
	if f:                                    # he comes down in front of him
		var gap := f.global_position.x - global_position.x
		if absf(gap) > 0.1:
			rotation.y = atan2(-signf(gap), 0.0)
		var go := signf(gap) * maxf(0.0, absf(gap) - 1.0)
		velocity.x = signf(go) * minf(absf(go), Combat3D.clear_run(self, signf(gap), absf(go))) / 0.42 if absf(go) > 0.05 else 0.0
	_act("cleave", 0.08, 1.7)
	Audio.sfx("war_cry", 0.03, -5.0, 1.15)
	Combat3D.flash(global_position + Vector3(0, 1.9, 0.1), _glint(), 1.8, 0.0, 0.3)


func _st_stoop(delta: float) -> void:
	if not _down:
		if _anim.current_animation_position > 0.3:
			_anim.pause()
		if _t > STOOP_HANG:
			velocity.y = minf(velocity.y, -19.0)
		if (is_on_floor() and _t > 0.08) or _t > 1.6:
			_down = true
			_t = 0.0
			velocity.x = 0.0
			_act("cleave", 0.0, 1.0, 0.36)
			_shock()
		return
	_brake(delta, 40.0)
	if _t > 0.42:
		_go(S.MOVE)


func _shock() -> void:
	if _knows("s_sky"):                      # it comes down out of the sky with him
		spear.streak(global_position + Vector3(0, 4.6, 0.1), 1.0, -PI * 0.5, 4.6, 1.1, true, 0.4)
	Audio.sfx("heavy", 0.05, 3.0, 0.75)
	Audio.sfx("nagara", 0.05, -4.0)
	Combat3D.rumble(11.0, 110)
	Combat3D.hitstop(0.09)
	Combat3D.flash(global_position + Vector3(0, 0.5, 0.2), Color(1.0, 0.8, 0.45), 3.2, 0.0, 0.25)
	GroundCrack.at(get_parent(), global_position, 4.4)
	Element.arc(_light(), global_position + Vector3(0, 0.25, 0.1), Element.lie(forward().x, 84.0), 3.4, 350.0, 0.5, 1.2)
	Element.spray(_light(), global_position + Vector3(0, 0.2, 0.2), Vector3.UP, 14, 1.4)
	for k in 7:
		Combat3D.dust(global_position + Vector3((k - 3) * 0.75, 0.08, 0.1), 1.6 - absf(k - 3) * 0.2)
	for f in get_tree().get_nodes_in_group("foe3d"):
		var d: Vector3 = f.global_position - global_position
		if not f.alive() or absf(d.x) > STOOP.reach or absf(d.y) > 1.2:
			continue
		var out := Vector3(signf(d.x + 0.01), 0, 0)
		var dmg: float = STOOP.dmg * _cut_k * (1.0 if absf(d.x) < 2.0 else 0.6)
		f.take_hit({"damage": dmg, "heavy": true, "dir": out, "source": self, "shake": 1.6, "power": true})
		f.flash_hit()
		Combat3D.impact(f.global_position + Vector3(0, 1.1, 0.15), out)
		if f.alive() and f.archetype != "captain":
			f.bowl_over(out)
	struck.emit(1.5)


## The last form. A commander with less than a tenth of his strength left cannot
## keep his guard any more: five cuts, one for each form, from both sides of him,
## and Pratap stands behind him with his blade lowered before he falls.
const SUNSET := {"clip": "slash", "from": 0.0, "len": 9.0, "hit": 8.0, "cancel": 9.0, "dmg": 0.0, "reach": 0.0, "heavy": true, "step": 0.0}
const SUNSET_FAR := 6.0
## clip, where in it he starts, how the light lies, how large, how long it stands
const SUN_CUTS := [
	["slash", 0.20, 34.0, 1.5, 0.20],
	["backcut", 0.18, -46.0, 1.55, 0.15],
	["slash", 0.20, 12.0, 1.6, 0.11],
	["backcut", 0.18, 58.0, 1.65, 0.10],
	["cleave", 0.36, 10.0, 2.1, 0.24],
]
signal sunset_began(f: Foe3D)
signal sunset_over
signal drawn(at: Vector3, secs: float, whole: bool)     ## lines of speed; `whole`: the frame in ink
var sunsets := 0


## The commander he could end now, or null.
func ending() -> Foe3D:
	if not _swordsman or is_nan(lane) or mount != null or state == S.DEAD:
		return null
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f.at_end() and f.is_physics_processing() and absf(f.global_position.x - global_position.x) < SUNSET_FAR and absf(f.global_position.y - global_position.y) < 0.8:
			return f
	return null


## A commander is that far gone, near enough or not: the button of the final blow shows.
func at_his_end() -> bool:
	if not _swordsman or is_nan(lane) or mount != null or state == S.DEAD:
		return false
	return get_tree().get_nodes_in_group("foe3d").any(func(f): return f.at_end() and f.is_physics_processing())


func _sunset(f: Foe3D) -> void:
	if with_bow():
		bow.pole(f)
		return
	if with_bhala():
		_ruin(f)
		return
	sunsets += 1
	_go(S.SPECIAL)
	_cut = SUNSET
	_iframes = 8.0
	velocity = Vector3.ZERO
	kindle(8.0)
	f.hold_for_the_end(self)
	formed.emit("sunset")
	sunset_began.emit(f)
	var dx := signf(f.global_position.x - global_position.x)
	if dx == 0.0:
		dx = 1.0
	rotation.y = atan2(-dx, 0.0)
	# he gathers himself: the sword goes back and stays there
	_act("cleave", 0.22, 1.0, 0.0)
	Audio.sfx("nagara", 0.0, -1.0, 0.7)
	Combat3D.flash(_blade_now()[1], Color(1.0, 0.6, 0.25), 1.6, 0.0, 0.5)
	drawn.emit(global_position + Vector3(0, 1.2, 0), 0.5, false)
	await _beat(0.22)
	_anim.speed_scale = 0.08
	await _beat(0.40)
	# five cuts, each sooner than the one before, but for the last
	for i in SUN_CUTS.size():
		if not is_instance_valid(f) or state != S.SPECIAL:
			return
		var c: Array = SUN_CUTS[i]
		var last := i == SUN_CUTS.size() - 1
		if last:                              # a breath, with the blade up behind him
			rotation.y = atan2(-signf(f.global_position.x - global_position.x), 0.0)
			_act("cleave", 0.14, 0.9, 0.10)
			await _beat(0.16)
			_anim.speed_scale = 0.05
			await _beat(0.22)
			if not is_instance_valid(f) or state != S.SPECIAL:
				return
		# past him to the other side; if there is no ground there, back where he came from
		var side := dx if i % 2 == 0 else -dx
		var room := Combat3D.clear_run(self, side, 3.0) if signf(f.global_position.x - global_position.x) == side else 3.0
		var to := f.global_position.x + side * (1.35 if room > 2.6 and f.global_position.x + side * 1.6 > f.ground.x and f.global_position.x + side * 1.6 < f.ground.y else -1.35)
		_act(c[0], 0.05, 2.1, c[1])
		rotation.y = atan2(-side, 0.0)
		create_tween().tween_property(self, "global_position:x", to, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		Audio.sfx("swing_heavy", 0.08, 0.0, 1.0 + 0.08 * i)
		Combat3D.dust(global_position + Vector3(0, 0.05, 0), 0.9)
		# the light stands behind the two of them, clear of the ground
		Element.arc("sun", f.global_position + Vector3(0, float(c[3]) * 0.92, -0.55), Element.lie(side, c[2]), c[3], 235.0, 0.34 if not last else 0.62)
		await _beat(0.09)
		if not is_instance_valid(f):
			return
		_anim.speed_scale = 0.30              # the end of the cut stands
		Combat3D.cut_mark(f.global_position + Vector3(0, 1.2, 0.2), Vector3(side, 0.8 - 0.4 * i, 0), 1.6)
		Element.spray("sun", f.global_position + Vector3(0, 1.2, 0.2), Vector3(side, 0.5, 0), 9)
		f.flash_hit()
		if last and f._anim.has_animation("kneel"):
			f._act("kneel", 0.22, 1.5)        # his knees give
		else:
			f._act("knock" if f._anim.has_animation("knock") else "hithead", 0.07, 0.8, 0.0)
			get_tree().create_timer(0.08, false, false, true).timeout.connect(func():
				if is_instance_valid(f) and f._ending:
					f._anim.speed_scale = 0.03)     # bent back, his feet still on the ground, and held there by the next cut
		var reel := f.create_tween()          # each cut throws him the way the blade went
		var fwd := -f.global_transform.basis.z.x * side
		reel.tween_property(f._model, "rotation:x", -0.26 * signf(fwd), 0.06).set_ease(Tween.EASE_OUT)
		reel.tween_property(f._model, "rotation:x", 0.0, 0.30).set_trans(Tween.TRANS_SINE)
		Audio.sfx("hit", 0.1, 0.0)
		Combat3D.rumble(4.0 if not last else 8.0, 30)
		if last:
			drawn.emit(f.global_position + Vector3(0, 1.2, 0), 0.35, true)
		await _beat(c[4])
	# he stands with his back to him; for a breath nothing happens
	_anim.speed_scale = 0.12
	Engine.time_scale = 0.3
	await _beat(0.62)
	Engine.time_scale = 1.0
	if is_instance_valid(f) and f.alive():
		var away := signf(f.global_position.x - global_position.x)
		Combat3D.flash(f.global_position + Vector3(0, 1.2, 0.2), Color(1.0, 0.55, 0.2), 3.2, 0.0, 0.3)
		Combat3D.cut_mark(f.global_position + Vector3(0, 1.2, 0.2), Vector3(1.0, 0.1, 0), 2.6)
		Audio.sfx("heavy", 0.0, 2.0, 0.8)
		Combat3D.rumble(10.0, 120)
		f._ending = false
		f.take_hit({"damage": 9999.0, "heavy": false, "dir": Vector3(away, 0, 0), "source": self, "power": true})
		struck.emit(1.5)
		_play("guard", 0.5)
		await _beat(0.3)
	sunset_over.emit()
	_iframes = 1.0
	_go(S.MOVE)


## The last form of the bhala. Three thrusts too quick for any shield; a long
## step back, and the wind gathers about the point; then he goes through the
## man's guard from one side to the other, and stands with his back to him.
func _ruin(f: Foe3D) -> void:
	sunsets += 1
	_go(S.SPECIAL)
	_cut = SUNSET
	_iframes = 8.0
	velocity = Vector3.ZERO
	kindle(8.0)
	f.hold_for_the_end(self)
	formed.emit("ruin")
	sunset_began.emit(f)
	var dx := signf(f.global_position.x - global_position.x)
	if dx == 0.0:
		dx = 1.0
	rotation.y = atan2(-dx, 0.0)
	var chest := Vector3(0, 1.25, 0.15)
	_act("guard", 0.12)
	spear.drive = -1.0
	Audio.sfx("nagara", 0.0, -1.0, 0.75)
	# to the length of the spear, on ground that is there
	var gap := absf(f.global_position.x - global_position.x)
	var to := global_position.x
	if gap < 2.1:
		to -= dx * minf(2.1 - gap, Combat3D.clear_run(self, -dx, 2.1 - gap))
	elif gap > 2.4:
		to += dx * minf(gap - 2.2, Combat3D.clear_run(self, dx, gap - 2.2))
	create_tween().tween_property(self, "global_position:x", to, 0.16)
	await _beat(0.34)
	for i in 3:
		if not is_instance_valid(f) or state != S.SPECIAL:
			return
		spear.rise = 0.24 - 0.20 * i
		spear.drive = 1.0
		Audio.sfx("swing", 0.05, 0.0, 1.0 + 0.12 * i)
		await _beat(0.05)
		if not is_instance_valid(f):
			return
		var up := 0.18 - 0.16 * i
		spear.paint(3.3, 0.50, true, 0.22)
		_ruin_hit(f, dx, up)
		await _beat(0.08)
		spear.drive = -1.0
		await _beat(0.10 if i < 2 else 0.04)
	# back, and the wind comes to the point
	if not is_instance_valid(f) or state != S.SPECIAL:
		return
	var off := minf(1.3, Combat3D.clear_run(self, -dx, 1.3))
	create_tween().tween_property(self, "global_position:x", global_position.x - dx * off, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Combat3D.dust(global_position + Vector3(0, 0.05, 0), 1.0)
	drawn.emit(global_position + Vector3(0, 1.3, 0), 0.6, false)
	for i in 3:
		var tip: Vector3 = spear.line()[1]
		Element.arc("gale", tip, Element.lie(dx, 70.0 - 60.0 * i), 0.7 + 0.35 * i, 320.0, 0.30, 1.1)
		Combat3D.flash(tip, Color(0.55, 1.0, 0.88), 0.9 + 0.5 * i, 0.0, 0.2)
		Audio.sfx("swing_heavy", 0.0, -5.0 + i * 2.0, 1.4 - 0.15 * i)
		await _beat(0.17)
		if not is_instance_valid(f) or state != S.SPECIAL:
			return
	# through him
	var from := global_position.x
	var beyond := f.global_position.x + dx * 1.9
	if beyond < f.ground.x + 0.4 or beyond > f.ground.y - 0.4:      # no ground there: he stops before him
		beyond = f.global_position.x - dx * 1.35
	spear.rise = 0.0
	spear.drive = 1.0
	Audio.sfx("war_cry", 0.0, -3.0, 1.1)
	Audio.sfx("swing_heavy", 0.0, 2.0, 0.8)
	spear.paint(absf(beyond - from) + 5.0, 0.9, true, 0.55)
	create_tween().tween_property(self, "global_position:x", beyond, 0.10)
	await _beat(0.07)
	if not is_instance_valid(f):
		return
	_ruin_hit(f, dx, 0.0)
	for k in 3:
		Element.arc("gale", f.global_position + chest + Vector3(dx * (k - 1) * 0.7, 0, -0.5), Element.lie(dx, 90.0), 0.9 + 0.35 * k, 350.0, 0.5, 1.2)
	drawn.emit(f.global_position + chest, 0.35, true)
	Combat3D.rumble(9.0, 80)
	if f._anim.has_animation("kneel"):
		f._act("kneel", 0.22, 1.5)
	await _beat(0.22)
	spear.drive = 0.0
	fell_at_last(f, dx, "gale")


## Nothing happens for a breath; then the man falls, and the duel is over.
func fell_at_last(f: Foe3D, dx: float, what: String) -> void:
	var chest := Vector3(0, 1.25, 0.15)
	Engine.time_scale = 0.3
	await _beat(0.62)
	Engine.time_scale = 1.0
	if is_instance_valid(f) and f.alive():
		var away := signf(f.global_position.x - global_position.x)
		if what == "gale":
			GroundCrack.at(get_parent(), f.global_position, 4.0)
		Combat3D.flash(f.global_position + chest, _glint(), 3.4, 0.0, 0.3)
		Element.arc(what, f.global_position + Vector3(0, 0.3, 0.1), Element.lie(dx, 84.0), 3.0, 350.0, 0.5, 1.2)
		Audio.sfx("heavy", 0.0, 2.0, 0.7)
		Combat3D.rumble(11.0, 130)
		f._ending = false
		f.take_hit({"damage": 9999.0, "heavy": false, "dir": Vector3(away, 0, 0), "source": self, "power": true})
		struck.emit(1.5)
		_play("guard", 0.4)
		await _beat(0.3)
	sunset_over.emit()
	_iframes = 1.0
	_go(S.MOVE)


func _ruin_hit(f: Foe3D, dx: float, up: float, what := "gale") -> void:
	var at := f.global_position + Vector3(-dx * 0.2, 1.25 + up, 0.2)
	f.flash_hit()
	Combat3D.impact(at, Vector3(dx, 0, 0))
	Element.spray(what, at, Vector3(dx, 0.3, 0), 10, 1.2)
	Audio.sfx("hit", 0.1, 0.0)
	Combat3D.rumble(5.0, 30)
	f._act("knock" if f._anim.has_animation("knock") else "hithead", 0.07, 0.8, 0.0)
	get_tree().create_timer(0.08, false, false, true).timeout.connect(func():
		if is_instance_valid(f) and f._ending:
			f._anim.speed_scale = 0.03)


## Seconds of the player's own time, however slowly the fight runs.
func _beat(seconds: float) -> void:
	await get_tree().create_timer(seconds, false, false, true).timeout


## The shield of the sun: for a while the next blows are thrown back at the man
## who struck them, the great ones too, from whichever side they come.
const WARD_BLOWS := 2
const WARD_TIME := 7.0
var ward := 0                    ## blows it will still turn
var _ward_t := 0.0
var _halo: Sprite3D


func _raise_ward() -> void:
	ward = WARD_BLOWS
	_ward_t = WARD_TIME
	stamina = MAX_ST
	stamina_changed.emit(stamina, MAX_ST)
	_snap_to_nearest_foe()
	_block_t = 1.0
	_go(S.BLOCK)
	if _shielded():
		dhal.raise()
		dhal.shove()
	else:
		_act("block", 0.05)
	Audio.sfx("parry", 0.0, 0.0, 0.7)
	Audio.sfx("nagara", 0.05, -9.0)
	Combat3D.flash(global_position + Vector3(0, 1.3, 0.2), Color(1.0, 0.8, 0.4), 2.4, 0.0, 0.45)
	Combat3D.rumble(3.0, 40)
	if _halo == null:
		_halo = Sprite3D.new()
		_halo.texture = halo_picture()
		_halo.pixel_size = 2.3 / 128.0
		_halo.shaded = false
		_halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_halo.position = Vector3(0, 1.0, 0)
		add_child(_halo)


func _tend_ward(delta: float) -> void:
	if _halo == null:
		return
	_ward_t -= delta
	if _ward_t <= 0.0 or state == S.DEAD or mount:
		ward = 0
	var want := (0.32 + 0.26 * ward + 0.08 * sin(_ward_t * 7.0)) * (1.0 if _ward_t > 1.5 else 0.5 + 0.5 * absf(sin(_ward_t * 9.0))) if ward > 0 else 0.0
	_halo.modulate.a = move_toward(_halo.modulate.a, want, 5.0 * delta)
	_halo.visible = _halo.modulate.a > 0.01


## A thin ring of light with the sun's rays, drawn once.
static var _ring: ImageTexture

static func halo_picture() -> ImageTexture:
	if _ring == null:
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var p := Vector2(x - 63.5, y - 63.5)
				var r := p.length() / 63.5
				var ray := 0.5 + 0.5 * cos(p.angle() * 24.0)
				var a := exp(-pow((r - 0.8) / 0.035, 2.0)) * 0.95
				a += clampf(1.0 - absf(r - 0.89) / 0.09, 0.0, 1.0) * pow(ray, 3.0) * 0.7
				a += clampf(r, 0.0, 0.8) * 0.13 * (1.0 if r < 0.8 else 0.0)
				img.set_pixel(x, y, Color(1.0, 0.80 + 0.1 * ray, 0.42, clampf(a, 0.0, 1.0)))
		_ring = ImageTexture.create_from_image(img)
	return _ring


## Dust in his eyes: the HUD draws a veil for this long.
signal blinded(seconds: float)

func blind(seconds: float) -> void:
	blinded.emit(seconds)
	Audio.sfx("hurt", 0.1, -8.0)


func _st_cry(delta: float) -> void:
	if _t >= CRY_UP and _t < CRY_FALL:
		if spear and spear.whirl:
			_eye(delta)
		_anim.speed_scale = 0.0
		_brake(delta, 30.0)
		return
	if _t - delta < CRY_FALL and _t >= CRY_FALL:
		_anim.speed_scale = 1.0
		if spear:
			spear.whirl = false
		state = S.HEAVY                      # from here on it is a great cut like any other
		Audio.sfx("swing_heavy", 0.1, -4.0)


func _st_special(delta: float) -> void:
	if _cut == SUNSET:
		_brake(delta, 60.0)
		return
	if _cut.has("bow"):
		bow.power_step(delta)
		return
	if _cut == CRY:
		_st_cry(delta)
		return
	if _cut == RUSH:
		_st_rush(delta)
		return
	if _cut == STOOP:
		_st_stoop(delta)
		return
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


## Returns what happened: "ignored", "parried", "blocked" or "hit".
func take_hit(info: Dictionary) -> String:
	if state == S.DODGE and _t < 0.42 and is_instance_valid(info.get("source")) and info.get("source") is Foe3D:
		_slip_by()
	if state == S.DEAD or _iframes > 0.0 or state == S.SPECIAL or state == S.DODGE:
		return "ignored"
	if mount != null and tricks.clear():          # it goes over the saddle, and he is not in it
		tricks.slipped()
		return "ignored"
	var src: Node3D = info.get("source")
	var blocked := false
	var from_dir: Vector3 = -info.get("dir", -forward())
	if src and is_instance_valid(src) and not info.has("projectile"):
		from_dir = src.global_position - global_position
	from_dir.y = 0
	if Game.settings.get("guard_help", false) and state == S.MOVE and mount == null and stamina > 0.0 and not info.get("unblockable", false):
		if absf(from_dir.x) > 0.05 and not is_nan(lane):
			rotation.y = -signf(from_dir.x) * PI * 0.5
		_block_t = 1.0                           # helped: the dhal is up, but it never turns the blow by itself
		_help_t = 0.35
		_go(S.BLOCK)
	if state == S.BLOCK and not info.get("unblockable", false):
		if info.get("overhead", false) or forward().dot(from_dir.normalized()) > 0.3:
			blocked = true
	var at := global_position + Vector3(0, 1.3, 0) + from_dir.normalized() * 0.45
	var warded := ward > 0 and mount == null
	if warded:                               # the shield of the sun turns it, whatever it is
		ward -= 1
		blocked = true
		Combat3D.flash(at, Color(1.0, 0.8, 0.4), 2.0, 0.0, 0.3)
	if blocked:
		if _shielded() and mount == null:           # on the shield, not in his face
			at += from_dir.normalized() * 0.22 + (Vector3(0, 0.85, 0) if info.get("overhead", false) else Vector3(0, 0.05, 0))
		if warded or (state == S.BLOCK and _block_t < PARRY * _parry_k):
			# parry: the blades meet, sparks fly, both fighters are thrown apart
			if src and is_instance_valid(src) and src.has_method("on_parried") and not info.has("projectile"):
				src.on_parried()
			var lord: bool = src is Foe3D and (src as Foe3D).archetype == "captain" and not info.has("projectile")
			Combat3D.sparks(at, from_dir.normalized(), 28, true)
			Audio.sfx("parry", 0.06, 1.0)
			if mount == null:                    # the moment of the fight that is all his
				Combat3D.clash(at + from_dir.normalized() * 0.15, 1.35 if lord else 1.0, (0.55 + randf() * 0.5) * signf(from_dir.x))
				Combat3D.dust(global_position + Vector3(-signf(from_dir.x) * 0.3, 0.05, 0), 0.8)      # his feet slide in the dust
				Combat3D.turned_blow(0.26 if lord else 0.0)
				if lord:
					Audio.sfx("nagara", 0.0, -9.0, 1.1)
					drawn.emit(at, 0.30, false)
					get_tree().call_group("shake_camera", "close_in", (global_position.x + src.global_position.x) * 0.5, 0.34, 5.4)
			else:
				Combat3D.hitstop(0.12)
			Combat3D.rumble(5.0, 45)
			struck.emit(1.5)
			if _swordsman and state in [S.BLOCK, S.MOVE]:
				_blow_on_shield(true, info.get("overhead", false))
			velocity.x = -from_dir.normalized().x * 2.5
			velocity.z = -from_dir.normalized().z * 2.5
			veer = minf(MAX_VEER, veer + 20.0 * _sun_k)
			veer_changed.emit(veer, MAX_VEER)
			parries += 1
			_turned()
			kindle(4.0, true)
			return "parried"
		# seven arrows of one flight must not wear out an arm that did what was asked of it
		if _wall <= 0.0 and has_skill("faujdar_dhal"):
			_wall = ArmSkills.WALL_EVERY
			skilled.emit("faujdar_dhal")
		else:
			_use_stamina(14.0 * _block_k * float(info.get("weight", 0.35 if info.get("overhead", false) and info.has("projectile") else 1.0)))
		if stamina > 0.0:
			Combat3D.sparks(at, from_dir.normalized(), 12)
			Audio.sfx("block", 0.08, -2.0)
			Combat3D.rumble(2.0, 20)
			if _swordsman:
				_blow_on_shield(false, info.get("overhead", false))
			velocity.x = -from_dir.normalized().x * 1.5
			velocity.z = -from_dir.normalized().z * 1.5
			return "blocked"
	Audio.sfx("hurt", 0.1, -3.0)
	hp = maxf(0.0, hp - float(info.get("damage", 10.0)) * float(Game.difficulty().damage) * _taken_k)
	if living:
		living.struck(info.get("dir", Vector3.ZERO), clampf(float(info.get("damage", 10.0)) / 16.0, 0.4, 1.0))
	health_changed.emit(hp, MAX_HP)
	_iframes = 0.6
	if hp <= 0.0:
		_go(S.DEAD)
		_play(_clip("fall", "death"), 0.1, 1.15 if _swordsman else 1.0)
		Combat3D.rumble(8.0, 120)
		get_tree().create_timer(2.5).timeout.connect(func(): died.emit())
		return "hit"
	_go(S.HURT)
	var d: Vector3 = info.get("dir", -forward())
	velocity.x = d.x * 4.0
	velocity.z = d.z * 4.0
	Combat3D.rumble(5.0, 60)
	Combat3D.impact(at, from_dir.normalized())
	_hurt_len = 0.35
	if not _swordsman:
		_play("dodge", 0.05, 2.0)
	elif info.get("knock", false) and mount == null:
		_hurt_len = 1.55                         # thrown down, then up again
		_iframes = 1.9
		velocity.x = d.x * 7.0
		_act("knock", 0.05, 1.4)
		_anim.queue("getup")
	else:
		_act("hithead" if randf() < 0.4 else "hit", 0.04)
	return "hit"


## Throw the chakram: it flies flat ahead (at the nearest foe if one is close),
## cuts everything it passes once, and curves back to the hand.
func throw_chakram() -> void:
	chakram_ready = false
	_use_stamina(15.0)
	var aim := forward()
	var f := _nearest_foe(16.0)
	if f:
		aim = (f.global_position - global_position)
		aim.y = 0
		aim = aim.normalized()
		rotation.y = atan2(-aim.x, -aim.z)
	Projectile3D.fire(get_parent(), "chakram", global_position + Vector3(0, 1.2, 0) + aim * 0.6, aim * 20.0, 22.0 * _ring_k, self)
	Audio.sfx("swing", 0.05, -2.0)
	get_tree().create_timer(3.0, false).timeout.connect(func(): chakram_ready = true)


func catch_chakram() -> void:
	chakram_ready = true


func revive(at: Vector3) -> void:
	global_position = at
	velocity = Vector3.ZERO
	hp = MAX_HP
	stamina = MAX_ST
	health_changed.emit(hp, MAX_HP)
	stamina_changed.emit(stamina, MAX_ST)
	_iframes = 1.5
	ward = 0
	kindled = 0.0
	answer_t = 0.0
	_over_t = 0.0
	_go(S.MOVE)
	_play("idle", 0.0)
