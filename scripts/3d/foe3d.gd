class_name Foe3D
extends CharacterBody3D
## 3D enemy: the same tiers as the 2D game. minion (one blow), soldier, brute
## (unblockable slam, not staggered by light blows), captain (boss).
## Every attack is telegraphed: a red ring under the foe and a "!" above.
## One threat at a time: only one foe may wind up on the hero at once, with a
## short breather between wind-ups (as in the 2D game).
## Ranged: archers loose real arrows on a ballistic arc, leading a moving
## target; musketeers track the hero with a red aim line, lock it (white) a
## moment before the shot - step out of the line or dodge. Both keep their
## distance and back away from a closing hero.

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
var ranged := false
var _band := Vector2(6.0, 13.0)       ## preferred distance for ranged foes
var _aim_line: MeshInstance3D
var _aim_dir := Vector3.FORWARD
var _prop: Node3D
var shots := 0


func _ready() -> void:
	add_to_group("foe3d")
	collision_layer = 4
	collision_mask = 1
	match archetype:
		"minion": hp = 1.0; damage = 7.0; speed = 3.1; telegraph = 0.75
		"soldier": hp = 55.0; damage = 12.0
		"brute": hp = 170.0; damage = 20.0; speed = 1.8; telegraph = 1.0; reach = 2.0
		"captain": hp = 380.0; damage = 15.0; speed = 2.8; telegraph = 0.55; reach = 1.9
		"archer": hp = 40.0; damage = 10.0; speed = 2.4; telegraph = 0.9; ranged = true; _band = Vector2(6.0, 13.0)
		"musket": hp = 50.0; damage = 24.0; speed = 2.0; telegraph = 1.3; ranged = true; _band = Vector2(8.0, 16.0)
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
	if ranged:
		_arm_ranged()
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


func _mat(c: Color, metal := 0.0, rough := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	return m


## Swap the sword for a bow or a matchlock, held in front of the body.
func _arm_ranged() -> void:
	var b := Combat3D.blade_of(_model)
	if not b.is_empty():
		(b.mesh as MeshInstance3D).visible = false
	_prop = Node3D.new()
	add_child(_prop)
	if archetype == "archer":
		# recurve bow: a curved stave built from short segments, and a string
		_prop.position = Vector3(0.28, 1.3, -0.32)
		var wood := _mat(Color(0.35, 0.2, 0.1))
		var seg := 9
		var r := 0.55
		var span := deg_to_rad(110.0)
		var prev := Vector3.ZERO
		for i in seg + 1:
			var a := -span / 2.0 + span * i / seg
			var p := Vector3(0, sin(a) * r, cos(a) * r - r)       # arc bulging toward the foe's front (-z)
			p.z = -p.z * 0.6
			if i > 0:
				var m := MeshInstance3D.new()
				var c := CylinderMesh.new()
				c.top_radius = 0.012
				c.bottom_radius = 0.012
				c.height = prev.distance_to(p)
				m.mesh = c
				m.material_override = wood
				_prop.add_child(m)
				m.position = (prev + p) / 2.0
				var d := (p - prev).normalized()
				m.basis = Basis(Quaternion(Vector3.UP, d))
			prev = p
		var str_ := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.003
		cy.bottom_radius = 0.003
		cy.height = 2.0 * sin(span / 2.0) * r
		str_.mesh = cy
		str_.material_override = _mat(Color(0.9, 0.88, 0.8))
		str_.position.z = (cos(span / 2.0) * r - r) * -0.6
		_prop.add_child(str_)
	else:
		# toradar matchlock: long barrel on a wooden stock, held at the shoulder
		_prop.position = Vector3(-0.18, 1.38, -0.25)
		var stock := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.06, 0.08, 0.7)
		stock.mesh = bx
		stock.material_override = _mat(Color(0.32, 0.18, 0.08))
		_prop.add_child(stock)
		var barrel := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.016
		cyl.bottom_radius = 0.02
		cyl.height = 1.1
		barrel.mesh = cyl
		barrel.material_override = _mat(Color(0.25, 0.25, 0.27), 0.9, 0.35)
		barrel.rotation.x = PI / 2
		barrel.position = Vector3(0, 0.04, -0.45)
		_prop.add_child(barrel)
		_aim_line = MeshInstance3D.new()
		var ln := BoxMesh.new()
		ln.size = Vector3(0.012, 0.012, 1.0)
		_aim_line.mesh = ln
		var lm := StandardMaterial3D.new()
		lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		lm.albedo_color = Color(1, 0.1, 0.05, 0.7)
		_aim_line.material_override = lm
		_aim_line.top_level = true
		_aim_line.visible = false
		add_child(_aim_line)


func _muzzle() -> Vector3:
	if archetype == "archer":
		return global_transform * Vector3(0.2, 1.4, -0.5)
	return global_transform * Vector3(-0.18, 1.42, -1.05)


func _shoot() -> void:
	if hero == null:
		return
	shots += 1
	var from := _muzzle()
	var target := hero.global_position + Vector3(0, 1.1, 0)
	if archetype == "archer":
		var spd := 24.0
		var t := from.distance_to(target) / spd
		target += Vector3(hero.velocity.x, 0, hero.velocity.z) * t * 0.85        # lead a moving target
		target += Vector3(randf_range(-0.6, 0.6), randf_range(-0.2, 0.3), randf_range(-0.6, 0.6))
		Projectile3D.fire(get_parent(), "arrow", from, Combat3D.ballistic(from, target, spd, 9.8), damage, self)
		Audio.sfx("bow", 0.1, -2.0)
	else:
		Projectile3D.fire(get_parent(), "ball", from, _aim_dir * 140.0, damage, self)
		Audio.sfx("musket", 0.08, 0.0)
		Combat3D.flash(from, Color(1.0, 0.75, 0.4), 1.2, 6.0, 0.1)
		Combat3D.smoke(from, _aim_dir)
		Combat3D.sparks(from, _aim_dir, 14)
		velocity -= Vector3(_aim_dir.x, 0, _aim_dir.z) * 2.0     # recoil


func _ranged_chase(to: Vector3, dist: float, delta: float) -> void:
	_face(to, delta)
	if dist < 2.0:
		# cornered: shove with the bow / musket butt
		_brake(delta)
		if _cool <= 0.0 and _may_attack():
			_go(S.TELEGRAPH)
			set_meta("melee", true)
			_anim.play("attack1", 0.1, 0.4)
		return
	var dir := to.normalized()
	if dist > _band.y:
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		_play("run")
	elif dist < 4.0:
		velocity.x = -dir.x * speed * 0.8
		velocity.z = -dir.z * speed * 0.8
		_play("walk")
	else:
		_brake(delta)
		_play("idle")
		if _cool <= 0.0 and _may_attack():
			remove_meta("melee")
			_go(S.TELEGRAPH)
			_anim.play("heavy", 0.15, 0.5)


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
			if hero and dist < (12.0 if not ranged else _band.y + 4.0) and hero.state != Hero3D.S.DEAD:
				state = S.CHASE
		S.CHASE:
			if hero == null or hero.state == Hero3D.S.DEAD:
				state = S.IDLE
			elif ranged:
				_ranged_chase(to, dist, delta)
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
			var locked := archetype == "musket" and _t > telegraph - 0.3 and not has_meta("melee")
			if not locked:
				_face(to, delta)
			_ring.visible = true
			_mark.visible = true
			var pulse := 0.6 + 0.4 * sin(_t * 30.0)
			(_ring.material_override as StandardMaterial3D).albedo_color.a = pulse
			if ranged and not has_meta("melee"):
				if not locked and hero:
					_aim_dir = (hero.global_position + Vector3(0, 1.1, 0) - _muzzle()).normalized()
				if _aim_line:
					_aim_line.visible = true
					var a := _muzzle()
					var len := 30.0
					_aim_line.global_transform = Transform3D(Basis.looking_at(_aim_dir), a + _aim_dir * len * 0.5)
					_aim_line.scale = Vector3(1, 1, len)
					(_aim_line.material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1, 0.9) if locked else Color(1, 0.1, 0.05, 0.35 + 0.3 * pulse)
				if _t >= telegraph:
					_ring.visible = false
					_mark.visible = false
					if _aim_line:
						_aim_line.visible = false
					_shoot()
					_go(S.RECOVER)
					set_meta("reload", 3.2 if archetype == "musket" else 1.0)
					_play("idle")
			elif _t >= telegraph:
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
					var dmg := damage if not has_meta("melee") else 6.0
					hero.take_hit({"damage": dmg, "dir": to.normalized(), "source": self, "unblockable": archetype == "brute"})
					if archetype == "brute":
						Combat3D.dust(hero.global_position + Vector3(0, 0.1, 0), 1.4)
						Audio.sfx("heavy", 0.05, 0.0)
			if _t > 0.55:
				_go(S.RECOVER)
		S.RECOVER:
			_brake(delta)
			_play("idle")
			if _t > (1.2 if archetype == "brute" else float(get_meta("reload", 0.6))):
				remove_meta("reload")
				_cool = randf_range(0.9, 1.7) * (0.6 if archetype == "captain" else 1.0)
				state = S.CHASE
		S.STAGGER:
			_brake(delta, 6.0)
			if _t > _stagger:
				state = S.CHASE
		S.DEAD:
			_brake(delta)
	if not is_nan(Hero3D.lane):
		velocity.z = 0.0
	move_and_slide()
	if not is_nan(Hero3D.lane) and state != S.DEAD:
		global_position.z = Hero3D.lane
	_update_bar()


func _go(s: S) -> void:
	state = s
	_t = 0.0
	_hit_done = false


func _brake(delta: float, k := 12.0) -> void:
	velocity.x = move_toward(velocity.x, 0.0, k * delta)
	velocity.z = move_toward(velocity.z, 0.0, k * delta)


func _face(dir: Vector3, delta: float) -> void:
	if not is_nan(Hero3D.lane):
		if absf(dir.x) < 0.05:
			return
		dir = Vector3(signf(dir.x), 0, 0)
	if dir.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), minf(1.0, 8.0 * delta))


func _play(a: String) -> void:
	if _anim.current_animation != a:
		_anim.play(a, 0.2)


func can_be_finished() -> bool:
	return state == S.STAGGER and archetype != "captain" and (_stagger >= 0.9 or hp <= max_hp * 0.25)


func finish(_by: Node) -> void:
	take_hit({"damage": hp + 1.0, "heavy": true, "dir": -global_transform.basis.z, "source": _by})


## The weapon falls from the dead hand and tumbles to the ground.
func _drop_prop(d: Vector3) -> void:
	var keep := _prop.global_transform
	remove_child(_prop)
	get_parent().add_child(_prop)
	_prop.global_transform = keep
	var tw := _prop.create_tween().set_parallel(true)
	var land := keep.origin + d * 0.8
	land.y = global_position.y + 0.05
	tw.tween_property(_prop, "global_position", land, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_prop, "rotation", _prop.rotation + Vector3(PI / 2, randf_range(-1, 1), 0), 0.55)
	tw.chain().tween_callback(func(): Combat3D.dust(land, 0.3))
	get_tree().create_timer(6.0, false).timeout.connect(_prop.queue_free)


func on_parried() -> void:
	_ring.visible = false
	_mark.visible = false
	if hero:
		var away := global_position - hero.global_position
		away.y = 0
		velocity.x = away.normalized().x * 3.0
		velocity.z = away.normalized().z * 3.0
	_stagger = 1.1
	_go(S.STAGGER)
	_anim.play("dodge", 0.05, 0.8)


## Returns "guarded" (blade caught on steel), "absorbed", "hit" or "killed".
func take_hit(info: Dictionary) -> String:
	if state == S.DEAD:
		return "ignored"
	# a captain who sees the blow coming catches light strikes on his own blade
	if archetype == "captain" and info.get("source") is Hero3D and not info.get("heavy", false) \
			and not info.has("projectile") and state in [S.CHASE, S.IDLE, S.RECOVER] and randf() < 0.3:
		_anim.play("dodge", 0.05, 2.0)
		_cool = minf(_cool, 0.25)    # and answers quickly
		return "guarded"
	hp -= float(info.get("damage", 10.0))
	if hp <= 0.0:
		_die(info)
		return "killed"
	if archetype == "brute" and not info.get("heavy", false):
		return "absorbed"
	_ring.visible = false
	_mark.visible = false
	if _aim_line:
		_aim_line.visible = false
	var d: Vector3 = info.get("dir", Vector3.ZERO)
	velocity.x = d.x * (5.0 if info.get("heavy", false) else 2.5)
	velocity.z = d.z * (5.0 if info.get("heavy", false) else 2.5)
	_stagger = 0.9 if info.get("heavy", false) else 0.35
	_go(S.STAGGER)
	_anim.play("dodge", 0.05, 2.2)
	return "hit"


func _die(info: Dictionary) -> void:
	_go(S.DEAD)
	_ring.visible = false
	_mark.visible = false
	collision_layer = 0
	_anim.play("death", 0.1, 1.2)
	if _aim_line:
		_aim_line.visible = false
	var d: Vector3 = info.get("dir", Vector3.ZERO)
	velocity.x = d.x * 3.0
	velocity.z = d.z * 3.0
	if info.get("heavy", false) and archetype in ["minion", "archer", "musket", "soldier"]:
		# a heavy blow throws a light body off its feet
		var k := 6.5 if archetype == "minion" else 4.5
		velocity.x = d.x * k
		velocity.z = d.z * k
		velocity.y = 3.8 if archetype == "minion" else 2.6
		_anim.play("death", 0.05, 1.5)
	if _prop:
		_drop_prop(d)
	defeated.emit(self)
	var by_hero: bool = info.get("source") is Hero3D
	Game.earn_coins({"minion": 1, "soldier": 3, "archer": 3, "musket": 4, "brute": 12, "captain": 60}.get(archetype, 2))
	Meta.on_defeat({"soldier": "sword", "captain": "champion", "musket": "musket"}.get(archetype, archetype), by_hero or info.get("projectile", "") == "chakram", info.get("source") is Trap3D)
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
