class_name Warrior
extends Node3D
## A soldier of either side who fights somebody other than the hero: the men who
## march with Pratap, and the Mughals they meet. He has no physics body and is
## not in the "foe3d" group, so he can never block the hero or the horse, catch
## a cut meant for someone else, or crowd the camera. He walks the ground beside
## the lane; a Clash moves him while he is fighting.

const WALK := 1.7
const RUN := 4.4
const DETAIL := 0.3               ## share of full mesh detail kept at a given size on screen

const VILLAGE := ["kisan", "stri"]

signal arrived

var living: LivingBody

var level: SideLevel
var who := ""                    ## whose model he wears: "mewar", "amar", "bhama" ...
var side := "mewar"              ## mewar | mughal
var archer := false
var clash: Clash                 ## the fight he is in, or null
var fallen := false
var hp := 24.0                   ## only Pratap's blade counts against this
var foot := Vector2.ZERO         ## where he stands: x and z
var yaw := 1.0                   ## +1 faces along the lane, -1 back down it
var rest := "guard"              ## what he does when he stands still
var posed := false               ## somebody else moves him and chooses his pose
var carried := false             ## he is not on the ground: somebody else places him
var _goal := Vector2.INF
var _pace := RUN
var _model: Node3D
var _anim: AnimationPlayer
var _blade := {}
var _hold: BowHold               ## an archer's hands on his bow
var _holding := 0.0              ## a posture (sword raised, bow drawn) he keeps for this long
var _laid: MeshInstance3D        ## his sword, laid on the ground


static func enlist(lv: SideLevel, model: String, at: Vector2, facing := 1.0, shadow := true, bow := false) -> Warrior:
	var w := Warrior.new()
	w.level = lv
	w.who = model
	w.side = "mewar" if model in ["mewar", "bhil", "hakim", "amar", "punja", "bhama", "kisan", "stri"] else "mughal"
	w.archer = bow or model == "bhil"
	if model in VILLAGE:                 # they carry no arms and have no guard to keep
		w.rest = "idle"
	w.foot = at
	w.yaw = facing
	lv.add_child(w)
	w._dress(model, shadow)
	return w


func _dress(model: String, shadow: bool) -> void:
	_model = (load("res://assets/3d/cast/%s.glb" % model) as PackedScene).instantiate()
	_model.rotation.y = PI
	_model.scale = Vector3.ONE * randf_range(0.93, 0.98)
	add_child(_model)
	PaintedLook.apply(_model)
	for n in _model.find_children("*_rideskirt*", "MeshInstance3D", true, false):
		(n as Node3D).visible = false
	for n in _model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.lod_bias = DETAIL             # he is never the one the camera closes on
		# his coat and skirt throw the shadow; nobody misses the eyebrows'
		if not shadow or not String(mi.name).contains("cloth"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_anim = _model.find_child("AnimationPlayer", true, false)
	for a in ["idle", "walk", "run", "guard", "jog", "sprint", "push"]:
		if _anim.has_animation(a):
			_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_blade = Combat3D.blade_of(_model)
	if model in ["amar", "jhala", "hakim", "punja", "bhama"]:       # men with a name have a face
		living = LivingBody.give(_model, self)
	if archer:
		if not _blade.is_empty():
			(_blade.mesh as MeshInstance3D).visible = false
		_hold = BowHold.give(_model)
	# he keeps walking off-screen, but nobody pays for a pose that is not seen
	var vis := VisibleOnScreenEnabler3D.new()
	vis.aabb = AABB(Vector3(-1.6, 0, -1.6), Vector3(3.2, 2.8, 3.2))
	vis.enable_node_path = NodePath("../" + String(_model.name))
	add_child(vis)
	_stand()
	rotation.y = -PI * 0.5 * yaw
	play(rest)
	_anim.seek(randf() * 2.0, true)


func free_to_fight() -> bool:
	return who not in VILLAGE and clash == null and not fallen and not archer and not posed and not carried and _laid == null


func go(to: Vector2, pace := RUN) -> void:
	_goal = to
	_pace = pace
	_holding = 0.0


func halt() -> void:
	_goal = Vector2.INF


func moving() -> bool:
	return _goal != Vector2.INF


## The bundle on her head or the sack on his shoulder.
func burden(on: bool) -> void:
	for n in _model.find_children("*_load_*", "MeshInstance3D", true, false):
		(n as Node3D).visible = on


func face(d: float) -> void:
	if absf(d) > 0.01:
		yaw = signf(d)


func play(a: String, speed := 1.0) -> void:
	if a != rest or clash or _anim.current_animation != a:
		_anim.speed_scale = speed
	if _anim.current_animation != a or not _anim.is_playing():
		_anim.play(a, 0.2)
		if a == rest and clash == null:      # no two men stand in step
			_anim.seek(randf() * _anim.current_animation_length)
			_anim.speed_scale = randf_range(0.8, 1.1)


## For men who are at work: the clip at this speed, or held still at 0.
func pose(a: String, speed: float) -> void:
	if fallen or not _anim.has_animation(a):
		return
	if _anim.current_animation != a:
		_anim.play(a, 0.25)
		_anim.seek(randf() * _anim.current_animation_length)
	_anim.speed_scale = speed


## A clip that his own model came without: every soldier has the same bones.
func learn(a: String, from: String) -> void:
	if _anim.has_animation(a):
		return
	var n: Node = (load("res://assets/3d/cast/%s.glb" % from) as PackedScene).instantiate()
	var clip := (n.find_child("AnimationPlayer", true, false) as AnimationPlayer).get_animation(a)
	clip.loop_mode = Animation.LOOP_LINEAR
	_anim.get_animation_library("").add_animation(a, clip)
	n.free()


func act(a: String, blend := 0.08, speed := 1.0, from := 0.0) -> void:
	_anim.speed_scale = speed
	_anim.play(a, blend)
	_anim.seek(from)


## The shield goes up before the blow is there; without one, the sword.
var dhal: ShieldHold
var _looked := false

func ward() -> void:
	if not _looked:
		_looked = true
		dhal = ShieldHold.give(_model)
	if dhal and dhal.there():
		act("guard", 0.08, 0.5, 0.05)
		dhal.over = 0.0
		dhal.flash(0.42)
	else:
		act("block", 0.05, 1.0, 0.02)


## Arrows are coming down: shield over his head, whatever his legs are doing.
func cover(seconds: float) -> void:
	if not _looked:
		_looked = true
		dhal = ShieldHold.give(_model)
	if dhal and dhal.there():
		dhal.over = 1.0
		dhal.flash(seconds)


func tip() -> Vector3:
	if _blade.is_empty():
		return global_position + Vector3(yaw * 0.7, 1.3, 0)
	return Combat3D.blade_world(_blade)[1]


## Sword up, held for a moment: a cheer.
func hail(seconds := 1.4) -> void:
	if fallen or archer:
		return
	halt()
	act("cleave", 0.25, 0.7)
	_holding = seconds


## He stands, and bends his bow toward `at` over `seconds`.
func bend(at: Vector3, seconds := 0.7) -> void:
	halt()
	play("idle")
	if _hold:
		var to := at - bow_at()
		_hold.bend(seconds, atan2(to.y, Vector2(to.x, to.z).length()) + 0.05)


func bow_at() -> Vector3:
	return global_transform * Vector3(0.02, 1.45, -0.6)


## Bow up, then the arrow goes. `target` is a man on the lane.
func loose_at(target: Foe3D) -> void:
	face(target.global_position.x - foot.x)
	bend(target.global_position + Vector3(0, 1.2, 0), 0.6)
	_holding = 1.1
	await get_tree().create_timer(0.8, false).timeout
	if _hold:
		_hold.loose()
	if fallen or not is_instance_valid(target) or not target.alive():
		return
	var from := bow_at()
	var at := target.global_position + Vector3(randf_range(-0.3, 0.3), randf_range(0.9, 1.35), 0)
	var p := Projectile3D.fire(level, "arrow", from, Combat3D.ballistic(from, at, 24.0, 9.8), 7.0, self)
	p.friendly = true
	Audio.sfx("bow", 0.1, -9.0)


## He gives up the fight: his sword goes down on the ground in front of him.
func lay_down_sword() -> void:
	halt()
	rest = "idle"
	play("idle")
	if _blade.is_empty() or _laid:
		return
	var held: MeshInstance3D = _blade.mesh
	var sk: Skeleton3D = _blade.skeleton
	var bone: int = _blade.bone
	_laid = MeshInstance3D.new()
	_laid.mesh = held.mesh
	for i in held.mesh.get_surface_count():
		_laid.set_surface_override_material(i, held.get_surface_override_material(i))
	level.add_child(_laid)
	_laid.global_transform = sk.global_transform * sk.get_bone_global_pose(bone) * sk.get_bone_global_rest(bone).affine_inverse()
	held.visible = false
	# turn it about its own middle until it lies flat
	var box := _laid.mesh.get_aabb()
	var mid := box.get_center()
	var from := _laid.global_transform
	var long := Vector3.RIGHT if box.size.x > maxf(box.size.y, box.size.z) else (Vector3.UP if box.size.y > box.size.z else Vector3.BACK)
	var along := (from.basis * long).normalized()
	var flat := Vector3(yaw, 0, 0.35).normalized()
	var turned := Basis(Quaternion(along, flat)) * from.basis
	var gx := foot.x + yaw * 0.75
	var spot := Vector3(gx, level.ground_at(gx, foot.y) + 0.11, foot.y)
	var start := from * mid
	var tw := _laid.create_tween()
	tw.tween_method(func(t: float):
		var b := from.basis.orthonormalized().slerp(turned.orthonormalized(), t).scaled_local(from.basis.get_scale())
		_laid.global_transform = Transform3D(b, start.lerp(spot, t) - b * mid), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): Audio.sfx("block", 0.2, -12.0))


## And takes it up again, for Mewar.
func take_up_sword() -> void:
	if _laid:
		_laid.queue_free()
		_laid = null
		(_blade.mesh as MeshInstance3D).visible = true
		Audio.sfx("swing", 0.1, -12.0)
	side = "mewar"
	rest = "guard"
	play("guard")


func fall(heavy: bool, dir: float) -> void:
	fallen = true
	if _hold:
		_hold.loose()
	halt()
	act("knock" if heavy else "fall", 0.06, 1.2, 0.0 if heavy else 0.2)
	Audio.sfx("fall", 0.05, -12.0)
	var tw := create_tween()
	tw.tween_property(self, "foot:x", foot.x + dir * (0.9 if heavy else 0.4), 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_interval(5.0)
	tw.tween_property(_model, "position:y", -0.7, 1.4)
	tw.tween_callback(queue_free)


func _stand() -> void:
	global_position = Vector3(foot.x, level.ground_at(foot.x, foot.y), foot.y)


func _physics_process(delta: float) -> void:
	if carried:
		return
	if posed and not fallen:
		rotation.y = -PI * 0.5 * yaw
	elif not fallen:
		if _goal != Vector2.INF:
			_walk(delta)
		elif clash == null:
			if _holding > 0.0:
				_holding -= delta
				if _anim.current_animation == "cleave" and _anim.current_animation_position >= 0.3:
					_anim.pause()
			else:
				play(rest)
		rotation.y = lerp_angle(rotation.y, -PI * 0.5 * yaw, minf(1.0, 8.0 * delta))
	_stand()


var feet: Footwork                  ## his legs in a leap: made for the first one
var _no_feet := false


func _walk(delta: float) -> void:
	var to := _goal - foot
	var step := _pace * delta
	if to.length() <= step:
		foot = _goal
		halt()
		arrived.emit()
		return
	foot += to.normalized() * step
	if absf(to.x) > 0.25:
		face(to.x)
	var off := level.over_gap(foot.x)
	if off and feet == null and _model and not _no_feet:
		feet = Footwork.give(_model)
		_no_feet = feet == null
	if feet:
		var high := level.ground_at(foot.x, foot.y)
		feet.tell(self, Vector3(to.normalized().x * _pace, (high - global_position.y) / delta, 0), not off, true, archer == false, signf(to.x))
	if off:                              # from boat to boat, from roof to roof
		play("air")
	elif _pace > 2.5:
		play("jog", clampf(_pace / 3.2, 0.7, 1.5))
	else:
		play("walk", clampf(_pace / (Foe3D.WALK_CLIP * _model.scale.y), 0.6, 1.7))


func _exit_tree() -> void:
	if _laid and is_instance_valid(_laid):
		_laid.queue_free()
