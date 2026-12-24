class_name Foe3D
extends CharacterBody3D
## 3D enemy: the same tiers as the 2D game. minion (one blow), soldier, brute
## (unblockable slam, not staggered by light blows), captain (boss).
## Every attack is telegraphed: a red ring under the foe and a "!" above.
## One threat at a time: only one foe may wind up on the hero at once, with a
## short breather between wind-ups (as in the 2D game).

signal defeated(foe: Foe3D)

enum S { IDLE, CHASE, TELEGRAPH, ATTACK, RECOVER, STAGGER, DEAD }

static var _last_windup := -100.0
const GAP := 0.9

var archetype := "soldier"
var model_path := "res://assets/3d/characters/soldier.glb"
var hp := 60.0
var max_hp := 60.0
var damage := 12.0
var speed := 2.6
var reach := 1.7
var telegraph := 0.6
var state := S.IDLE
var display_name := ""
var _t := 0.0
var _cool := 1.0
var _stagger := 0.3
var _hit_done := false
var _model: Node3D
var _anim: AnimationPlayer
var _ring: MeshInstance3D
var _mark: Label3D
var _bar: Sprite3D
var hero: Hero3D


func _ready() -> void:
	add_to_group("foe3d")
	collision_layer = 4
	collision_mask = 1
	match archetype:
		"minion": hp = 1.0; damage = 7.0; speed = 3.1; telegraph = 0.75
		"soldier": hp = 55.0; damage = 12.0
		"brute": hp = 170.0; damage = 20.0; speed = 1.8; telegraph = 1.0; reach = 2.0
		"captain": hp = 380.0; damage = 15.0; speed = 2.8; telegraph = 0.55; reach = 1.9
	max_hp = hp
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.875
	add_child(cs)
	var path := model_path if ResourceLoader.exists(model_path) else "res://assets/3d/characters/shivaji.glb"
	_model = (load(path) as PackedScene).instantiate()
	_model.rotation.y = PI
	var k: float = {"minion": 0.95, "brute": 1.18, "captain": 1.1}.get(archetype, 1.0)
	_model.scale = Vector3.ONE * k
	add_child(_model)
	_anim = _model.find_child("AnimationPlayer", true, false)
	for a in ["idle", "walk", "run"]:
		if _anim.has_animation(a):
			_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_anim.play("idle", 0.0, randf_range(0.85, 1.1))
	_anim.seek(randf() * 2.0, true)
	# telegraph ring and mark
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.55
	tm.outer_radius = 0.7
	_ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(1, 0.15, 0.1, 0.8) if archetype != "brute" else Color(1, 0.0, 0.0, 0.95)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring.material_override = rm
	_ring.position.y = 0.05
	_ring.scale = Vector3(1, 0.2, 1)
	_ring.visible = false
	add_child(_ring)
	_mark = Label3D.new()
	_mark.text = "!!" if archetype == "brute" else "!"
	_mark.font_size = 96
	_mark.modulate = Color(1, 0.25, 0.15)
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.no_depth_test = true
	_mark.position.y = 2.3 * k
	_mark.visible = false
	add_child(_mark)
	if display_name != "":
		var nl := Label3D.new()
		nl.text = display_name
		nl.font_size = 48
		nl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		nl.modulate = Color(1, 0.85, 0.4)
		nl.position.y = 2.55 * k
		add_child(nl)


func alive() -> bool:
	return state != S.DEAD


static func _clock() -> float:
	return Engine.get_physics_frames() / 60.0


func _may_attack() -> bool:
	if archetype == "captain":
		_last_windup = _clock()
		return true
	if _clock() - _last_windup < GAP and archetype != "minion":
		return false
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f != self and f.archetype != "minion" and f.state in [S.TELEGRAPH, S.ATTACK] and archetype != "minion":
			return false
	_last_windup = _clock()
	return true


func _physics_process(delta: float) -> void:
	_t += delta
	_cool -= delta
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	if hero == null:
		hero = get_tree().get_first_node_in_group("hero3d")
	var to := Vector3.ZERO
	var dist := 99.0
	if hero:
		to = hero.global_position - global_position
		to.y = 0
		dist = to.length()
	match state:
		S.IDLE:
			_brake(delta)
			if hero and dist < 12.0 and hero.state != Hero3D.S.DEAD:
				state = S.CHASE
		S.CHASE:
			if hero == null or hero.state == Hero3D.S.DEAD:
				state = S.IDLE
			else:
				_face(to, delta)
				if dist > reach:
					var sp := speed if dist > 3.0 else speed * 0.6
					velocity.x = to.normalized().x * sp
					velocity.z = to.normalized().z * sp
					_play("run" if sp > 2.5 else "walk")
				else:
					_brake(delta)
					_play("idle")
					if _cool <= 0.0 and _may_attack():
						_go(S.TELEGRAPH)
						_anim.play("attack1", 0.1, 0.35)
		S.TELEGRAPH:
			_brake(delta)
			_face(to, delta)
			_ring.visible = true
			_mark.visible = true
			var pulse := 0.6 + 0.4 * sin(_t * 30.0)
			(_ring.material_override as StandardMaterial3D).albedo_color.a = pulse
			if _t >= telegraph:
				_ring.visible = false
				_mark.visible = false
				_go(S.ATTACK)
				_anim.play("attack1", 0.05, 1.3)
				_anim.seek(_anim.current_animation_length * 0.3, true)
		S.ATTACK:
			_brake(delta)
			if not _hit_done and _t > 0.18:
				_hit_done = true
				if hero and dist < reach + 0.5 and (-global_transform.basis.z).angle_to(to.normalized()) < deg_to_rad(70):
					hero.take_hit({"damage": damage, "dir": to.normalized(), "source": self, "unblockable": archetype == "brute"})
			if _t > 0.55:
				_go(S.RECOVER)
		S.RECOVER:
			_brake(delta)
			_play("idle")
			if _t > (1.2 if archetype == "brute" else 0.6):
				_cool = randf_range(0.9, 1.7) * (0.6 if archetype == "captain" else 1.0)
				state = S.CHASE
		S.STAGGER:
			_brake(delta, 6.0)
			if _t > _stagger:
				state = S.CHASE
		S.DEAD:
			_brake(delta)
	move_and_slide()
	_update_bar()


func _go(s: S) -> void:
	state = s
	_t = 0.0
	_hit_done = false


func _brake(delta: float, k := 12.0) -> void:
	velocity.x = move_toward(velocity.x, 0.0, k * delta)
	velocity.z = move_toward(velocity.z, 0.0, k * delta)


func _face(dir: Vector3, delta: float) -> void:
	if dir.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), minf(1.0, 8.0 * delta))


func _play(a: String) -> void:
	if _anim.current_animation != a:
		_anim.play(a, 0.2)


func can_be_finished() -> bool:
	return state == S.STAGGER and archetype != "captain" and (_stagger >= 0.9 or hp <= max_hp * 0.25)


func finish(_by: Node) -> void:
	take_hit({"damage": hp + 1.0, "heavy": true, "dir": -global_transform.basis.z, "source": _by})


func on_parried() -> void:
	_ring.visible = false
	_mark.visible = false
	_stagger = 1.1
	_go(S.STAGGER)
	_anim.play("dodge", 0.05, 0.8)


func take_hit(info: Dictionary) -> void:
	if state == S.DEAD:
		return
	hp -= float(info.get("damage", 10.0))
	if hp <= 0.0:
		_die(info)
		return
	if archetype == "brute" and not info.get("heavy", false):
		return
	_ring.visible = false
	_mark.visible = false
	var d: Vector3 = info.get("dir", Vector3.ZERO)
	velocity.x = d.x * (5.0 if info.get("heavy", false) else 2.5)
	velocity.z = d.z * (5.0 if info.get("heavy", false) else 2.5)
	_stagger = 0.9 if info.get("heavy", false) else 0.35
	_go(S.STAGGER)
	_anim.play("dodge", 0.05, 2.2)


func _die(info: Dictionary) -> void:
	_go(S.DEAD)
	_ring.visible = false
	_mark.visible = false
	collision_layer = 0
	_anim.play("death", 0.1, 1.2)
	var d: Vector3 = info.get("dir", Vector3.ZERO)
	velocity.x = d.x * 3.0
	velocity.z = d.z * 3.0
	defeated.emit(self)
	var by_hero: bool = info.get("source") is Hero3D
	Game.earn_coins({"minion": 1, "soldier": 3, "brute": 12, "captain": 60}.get(archetype, 2))
	Meta.on_defeat({"soldier": "sword", "captain": "champion"}.get(archetype, archetype), by_hero, info.get("source") is Trap3D)
	var tw := create_tween()
	tw.tween_interval(3.5)
	tw.tween_callback(func(): visible = false; process_mode = Node.PROCESS_MODE_DISABLED)


func _update_bar() -> void:
	if _bar == null:
		_bar = Sprite3D.new()
		_bar.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_bar.no_depth_test = true
		_bar.pixel_size = 0.01
		_bar.position.y = 2.15 * _model.scale.y
		var img := Image.create(64, 6, false, Image.FORMAT_RGBA8)
		_bar.texture = ImageTexture.create_from_image(img)
		add_child(_bar)
	_bar.visible = state != S.DEAD and hp < max_hp and archetype != "minion"
	if _bar.visible:
		var img := Image.create(64, 6, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0.6))
		img.fill_rect(Rect2i(1, 1, int(62.0 * maxf(0.0, hp) / max_hp), 4), Color("d9a441"))
		(_bar.texture as ImageTexture).update(img)
