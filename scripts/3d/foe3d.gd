class_name Foe3D
extends CharacterBody3D
## 3D enemy: the same tiers as the 2D game. minion (one blow), soldier, brute
## (unblockable slam, not staggered by light blows), captain (boss).
## Every attack is telegraphed by the body and the blade: the sword goes up and
## is held, then glints just before it falls. An ivory glint can be parried or
## blocked; a vermilion one cannot, so dodge it.
## Nobody stands and takes it: a man who is not busy striking catches light
## cuts on his shield (GUARDS says how many), then answers. A heavy cut breaks
## the guard; a parry, or striking him as he recovers, finds him open.
## One threat at a time: only one foe may wind up on the hero at once, with a
## short breather between wind-ups (as in the 2D game).
## Ranged: archers loose real arrows on a ballistic arc, leading a moving
## target; musketeers track the hero with a red aim line, lock it (white) a
## moment before the shot - step out of the line or dodge. Both keep their
## distance and back away from a closing hero.

signal defeated(foe: Foe3D)

signal posture_changed(value: float)
signal guard_broken
## A spearman has come close for the first time.
signal levels_spear
## The captain has seen the same string before and turns it aside.
signal read_him
## A man with something better to do than fight has done it.
signal errand_done
## The captain has lost half his strength: the level says what he does about it.
signal turned
## his great blow missed, and the weapon is stuck in the ground
signal held_fast
## A man on watch has seen the hero.
signal spotted(foe: Foe3D)

enum S { IDLE, CHASE, TELEGRAPH, ATTACK, RECOVER, STAGGER, DEAD, GUARD, TRICK }

## clip, wind-up reached (then held), blade at full speed, end, damage factor, unblockable
const CUTS := {
	"slash": [0.16, 0.24, 0.72, 1.0, false],
	"backcut": [0.13, 0.22, 0.72, 0.9, false],
	"cleave": [0.34, 0.43, 1.0, 1.5, true],
	"thrust": [0.0, 0.13, 0.42, 1.0, false],      ## with the spear
}
const POSTURE_MAX := 100.0

static var _last_windup := -100.0
const GAP := 0.9
## A cut is not walked through at one speed: fast through the man, then it lingers.
const FLOW_FAST := 1.6
const FLOW_LAST := 0.62
const BESIDE := 0.75
## Two swordsmen never stand closer than this: a blade needs room to land.
const SPACE := 1.45
## Light cuts caught on the shield before one gets through.
const GUARDS := {"minion": 1, "soldier": 2, "spear": 1, "captain": 3}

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
var _swordsman := false
var _blade := {}
var _trail: SwordTrail3D
var _cut := "slash"
var _chain: Array = []           ## cuts still to come in this string
var _tele := 0.6                 ## wind-up time of the current cut
var _glinted := false
var _pressure := 0               ## light cuts caught on the shield lately
var _pressure_t := 0.0
var _side := 0.0
var _taken := 0                  ## cuts the captain has taken without answering
var _answer := 0.7               ## how long he stays behind the shield before striking back
var _seen_t := 0.0
var _open := false               ## his blow found only air: he is open until he recovers
var _seen := 0                   ## how far he has learnt a plain string of cuts (2 = he has read it)
var _flash_mat: StandardMaterial3D
var posture := 0.0               ## captain: fills from parries and blows; full = guard broken
var broken := false
var _pattern := 0
var _bar: Sprite3D
var _bar_hp := -1.0
var hero: Hero3D
var ranged := false
var _band := Vector2(6.0, 13.0)       ## preferred distance for ranged foes
var _aim_line: MeshInstance3D
var _aim_dir := Vector3.FORWARD
var _prop: Node3D
var _hold: BowHold                ## an archer's hands on his bow
var lance: SpearHold              ## a spearman's on his spear, until it is cut through
var _levelled := false
var shots := 0
var strings: Array = []      ## captain: his own strings, [first half, second half]; "~" = holds the blade back
var hold_off := 0.0          ## stands away from the hero for this long, shield up
var poise := 1.0             ## captain: how much a parry or a blow shakes his guard
var turning := 0.0           ## captain: at this strength the duel turns, once (see turned)
var ground := Vector2(-INF, INF) ## the boat or roof he stands on: he does not walk off it, but he can be thrown off
var errand := NAN            ## runs to this x and pays the hero no heed
var errand_time := 3.0       ## and is busy there for this long
var _there := false          ## he has come to it
var guards := -1             ## light cuts he catches before one gets through; -1 = as GUARDS says
var watching := false        ## on watch, and has noticed nothing yet (see watch())
var sight := 7.5             ## how far he sees along the path
var suspicion := 0.0         ## 0..1: at 1 he has seen the hero
var _look := 0.0
var _away := 3.0             ## looks up the road for this long,
var _back := 1.6             ## then back over his shoulder for this long
var _eye: Sprite3D
var weight := 1.0            ## captain: what catching his blow costs, times this (a mace)
var sticks := 0.0            ## and if his great blow finds only air, he is held fast for this long
var element := ""            ## captain: what his blade turns to (Element.KINDS); shown when he is losing
var tricks: BossTricks       ## captain: what nobody expects of him
var mind: FoeMind                ## a commander who learns how he is fought
var living: LivingBody           ## breath, gaze, face
var second := false          ## a commander's man (Champion), not a commander: no last form for him
var quiet := false           ## 2.5D: no name label over the head (the HUD shows it)


func _ready() -> void:
	add_to_group("foe3d")
	collision_layer = 4
	collision_mask = 1
	match archetype:
		"minion": hp = 1.0; damage = 7.0; speed = 3.1; telegraph = 0.75
		"soldier": hp = 55.0; damage = 12.0
		"brute": hp = 170.0; damage = 20.0; speed = 1.8; telegraph = 1.0; reach = 2.0
		"captain": hp = 380.0; damage = 15.0; speed = 2.8; telegraph = 0.55; reach = 1.9
		"spear": hp = 44.0; damage = 11.0; speed = 2.7; telegraph = 0.8; reach = 2.6
		"archer": hp = 40.0; damage = 10.0; speed = 2.4; telegraph = 0.9; ranged = true; _band = Vector2(6.0, 13.0)
		"musket": hp = 50.0; damage = 24.0; speed = 2.0; telegraph = 1.3; ranged = true; _band = Vector2(8.0, 16.0)
	telegraph *= float(Game.difficulty().windup)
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
	_swordsman = _anim.has_animation("cleave")
	living = LivingBody.give(_model, self)
	if _swordsman:
		dhal = ShieldHold.give(_model)
	if ranged:
		_arm_ranged()
	if archetype == "spear":
		lance = SpearHold.give(_model)
		if lance:
			var side_arm := Combat3D.blade_of(_model)
			if not side_arm.is_empty():
				(side_arm.mesh as MeshInstance3D).visible = false
	for a in ["idle", "walk", "run", "guard", "jog", "sprint"]:
		if _anim.has_animation(a):
			_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_anim.play("idle", 0.0, randf_range(0.85, 1.1))
	_anim.seek(randf() * 2.0, true)
	_blade = Combat3D.blade_of(_model)
	if display_name != "" and not quiet:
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


## Swap the sword for a bow in his left hand, or a matchlock held in front of the body.
func _arm_ranged() -> void:
	var b := Combat3D.blade_of(_model)
	if not b.is_empty():
		(b.mesh as MeshInstance3D).visible = false
	if archetype == "archer":
		_hold = BowHold.give(_model)
		if _hold:
			_prop = _hold.bow
			return
	_prop = make_bow() if archetype == "archer" else Node3D.new()
	add_child(_prop)
	if archetype == "musket":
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


static var _bow: ArrayMesh
static var _cord: Mesh
const STRING_Z := 0.1407          ## how far behind the grip the string stands
const TIP := Vector3(0, 0.4505, STRING_Z)

## The stave of a recurve bow, one shared mesh, its grip at the origin.
static func make_bow() -> Node3D:
	if _bow == null:
		_bow = ArrayMesh.new()
		# a composite bow: thick at the grip, thin and broad where it bends, the
		# ears turned forward again beyond the nocks
		var r := 0.55
		var line: Array = []                         # [where, half its width, half its thickness, kind]
		for i in 25:
			var a := deg_to_rad(110.0) * (i / 24.0 - 0.5)
			var u := absf(i / 12.0 - 1.0)
			var p := Vector3(0, sin(a) * r, (r - cos(a) * r) * 0.6)
			line.append([p, lerpf(0.016, 0.0125, u) + 0.006 * sin(PI * u), lerpf(0.017, 0.008, minf(1.0, u * 1.6)), 1 if u < 0.13 else 2 if absf(u - 0.30) < 0.05 or absf(u - 0.88) < 0.05 else 0])
		for k in [1.0, 2.0, 3.0]:
			for end in [-1.0, 1.0]:
				var q := [Vector3(0, end * (0.4505 + 0.026 * k), STRING_Z - 0.006 * k * k), 0.0105 - 0.0022 * k, 0.0085 - 0.0015 * k, 2 if k == 3.0 else 0]
				if end < 0.0:
					line.push_front(q)
				else:
					line.push_back(q)
		for kind in 3:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			const N := 8
			for i in line.size() - 1:
				if int(line[i][3]) != kind:
					continue
				var ring := func(m: int, k: int) -> Array:
					var up: Vector3 = ((line[mini(m + 1, line.size() - 1)][0] as Vector3) - line[maxi(m - 1, 0)][0]).normalized()
					var out := up.cross(Vector3.RIGHT).normalized()
					var c := cos(TAU * k / N)
					var s := sin(TAU * k / N)
					return [(line[m][0] as Vector3) + Vector3.RIGHT * c * line[m][1] + out * s * line[m][2], (Vector3.RIGHT * c + out * s).normalized()]
				for k in N:
					for v in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]:
						var o: Array = ring.call(v[0], v[1])
						st.set_color(Color.WHITE)
						st.set_normal(o[1])
						st.set_uv2(Vector2.ZERO)
						st.add_vertex(o[0])
			var m := Bhala._mat([Color("7a2a17"), Color("2e1a12"), Color("d3a550")][kind], [0.0, 0.0, 0.75][kind], [0.38, 0.85, 0.32][kind])
			m.set_shader_parameter("bow", 1.0)
			st.set_material(m)
			st.commit(_bow)
	var bow := MeshInstance3D.new()
	bow.mesh = _bow
	return bow


## Half the string: a cord one metre long, scaled between a tip and the hand.
static func bow_string() -> Mesh:
	if _cord == null:
		var c := _rod(0.003, 1.0)
		c.radial_segments = 4
		c.material = _plain(Color(0.9, 0.88, 0.8))
		_cord = c
	return _cord


static func _rod(radius: float, length: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = length
	c.radial_segments = 8
	c.rings = 1
	return c


static func _plain(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	return m


func _muzzle() -> Vector3:
	if archetype == "archer":
		return global_transform * Vector3(0.02, 1.47, -0.62)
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
		if _hold:
			_hold.loose()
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
			set_meta("melee", true)
			_wind_up("slash")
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
			_glinted = false
			_tele = telegraph
			_go(S.TELEGRAPH)
			if _hold:
				_hold.bend(telegraph * 0.75)
				_play("idle")
			else:
				_act("heavy", 0.15, 0.5)


func _keep_apart(delta: float) -> void:
	if state == S.TRICK:                     # he goes where he likes, past the hero too
		return
	# his comrades: never two men in one spot; the one further from the hero waits behind
	for f in get_tree().get_nodes_in_group("foe3d"):
		if f == self or not f.alive() or absf(f._side - _side) > 0.5:
			continue
		var gap: float = global_position.x - f.global_position.x
		if absf(gap) >= 0.85:
			continue
		var my_d := absf(global_position.x - hero.global_position.x) if hero else 0.0
		var his_d: float = absf(f.global_position.x - hero.global_position.x) if hero else 0.0
		if my_d < his_d or (is_equal_approx(my_d, his_d) and get_instance_id() < f.get_instance_id()):
			continue
		var out := signf(gap) if absf(gap) > 0.01 else (signf(global_position.x - hero.global_position.x) if hero else 1.0)
		_shift(out * minf(0.85 - absf(gap), 2.5 * delta))
	if hero == null or hero.mount or hero.state in [Hero3D.S.DODGE, Hero3D.S.SPECIAL, Hero3D.S.DEAD]:
		return
	var d := global_position.x - hero.global_position.x
	if absf(global_position.y - hero.global_position.y) > 1.2 or absf(d) >= SPACE:
		return
	# he gives ground slowly: a man is not a cart to be pushed along
	var side := signf(d) if absf(d) > 0.01 else 1.0
	if not _shift(side * minf(SPACE - absf(d), 1.2 * delta)):
		var back := Vector3(-side * minf(SPACE - absf(d), 1.2 * delta), 0, 0)
		if not hero.test_move(hero.global_transform, back):
			hero.global_position += back


func _shift(dx: float) -> bool:
	if global_position.x + dx < ground.x or global_position.x + dx > ground.y:
		return false
	if test_move(global_transform, Vector3(dx, 0, 0)):
		return false
	global_position.x += dx
	return true


func alive() -> bool:
	return state != S.DEAD


## The hero is on another boat, or another roof.
func _cut_off() -> bool:
	return not is_inf(ground.x) and hero != null and (hero.global_position.x < ground.x - 0.5 or hero.global_position.x > ground.y + 0.5)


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
	_spared -= delta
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
	hold_off -= delta
	if not is_nan(errand) and state in [S.IDLE, S.CHASE]:
		_run_errand(delta)
		move_and_slide()
		return
	if watching:
		_watch(delta)
		move_and_slide()
		return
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
			elif tricks and not broken and tricks.due(dist):
				pass
			elif lance:
				_spear_chase(to, dist, delta)
			elif hold_off > 0.0:
				_face(to, delta)
				if dist < 5.0 and not test_move(global_transform, Vector3(-signf(to.x) * 0.4, 0, 0)):
					velocity.x = -signf(to.x) * 2.4
					_play("walk", 1.2)
				else:
					_brake(delta)
					_play("guard")
			elif _cut_off():                       # across a gap: he waits for him, clear of the edge
				_face(to, delta)
				var stand := clampf(hero.global_position.x, ground.x + 1.7, ground.y - 1.7) - global_position.x
				if absf(stand) > 0.25:
					velocity.x = signf(stand) * 1.9
					_play("walk", 1.1)
				else:
					_brake(delta)
					_play("guard" if _swordsman else "idle")
			else:
				_face(to, delta)
				if dist > reach - 0.15:
					var sp := speed if dist > 3.0 else speed * 0.6
					velocity.x = to.normalized().x * sp
					velocity.z = to.normalized().z * sp
					_play(("jog" if _swordsman else "run") if sp > 2.5 else "walk", clampf(sp / (3.2 if sp > 2.5 else 1.5), 0.6, 1.3))
				else:
					_brake(delta)
					_play("guard" if _swordsman else "idle")
					if _cool <= 0.0 and _may_attack():
						_choose_attack()
		S.TELEGRAPH:
			if _swordsman and lance == null and not (ranged and not has_meta("melee")) and _anim.is_playing():
				# up quickly, then slower and slower: he gathers himself
				_anim.speed_scale = CUTS[_cut][0] / (_tele * 0.7) * maxf(0.12, 2.0 - 2.0 * _t / (_tele * 0.7))
			_brake(delta)
			var locked := archetype == "musket" and _t > telegraph - 0.3 and not has_meta("melee")
			if not locked:
				_face(to, delta)
			var pulse := 0.6 + 0.4 * sin(_t * 30.0)
			if _swordsman and lance == null and not (ranged and not has_meta("melee")) and _anim.current_animation_position >= CUTS[_cut][0]:
				_anim.pause()                      # the blade hangs in the air
			if not _glinted and _t > _tele - 0.26:
				_glinted = true
				var bad := _unblockable()
				Combat3D.flash(_tip() if not ranged else _muzzle(), Color(1.0, 0.24, 0.12) if bad else Color(1.0, 0.95, 0.82), 1.7 if bad else 1.1, 0.0, 0.24)
				if bad:
					Audio.sfx("warn", 0.02, -6.0)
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
					if _aim_line:
						_aim_line.visible = false
					_shoot()
					_go(S.RECOVER)
					set_meta("reload", 3.2 if archetype == "musket" else 1.0)
					_play("idle")
			elif _t >= _tele:
				_go(S.ATTACK)
				_taken = 0
				if lance:
					lance.thrust()
					_play("guard")
				elif _swordsman:
					_act(_cut, 0.04, FLOW_FAST, CUTS[_cut][0])
				else:
					_act("attack1", 0.05, 1.3, 0.25)
				Audio.sfx("swing_heavy" if CUTS[_cut][4] else "swing", 0.12, -7.0)
		S.ATTACK:
			var c: Array = CUTS[_cut]
			var hit_at: float = c[1] - c[0] if _swordsman else 0.18
			if _swordsman and lance == null and _anim.speed_scale > 0.0:
				# through him in a flash, and the end of it stands
				_anim.speed_scale = FLOW_FAST if _t < hit_at + 0.05 else move_toward(_anim.speed_scale, FLOW_LAST, 14.0 * delta)
			if _t < hit_at and dist > 1.35 and archetype != "minion":
				velocity.x = -global_transform.basis.z.x * 3.2     # steps in with the cut
			else:
				_brake(delta, 20.0)
			if not _hit_done and _t >= hit_at:
				_hit_done = true
				_open = false
				var before := hero.hp if hero else 0.0
				if hero and dist < reach + 0.45 and absf(hero.global_position.y - global_position.y) < 1.5 \
						and (-global_transform.basis.z).angle_to(to.normalized()) < deg_to_rad(70):
					var dmg: float = (damage if not has_meta("melee") else 6.0) * (c[3] if archetype != "brute" else 1.0)
					hero.take_hit({"damage": dmg, "dir": to.normalized(), "source": self, "unblockable": _unblockable(), "knock": _unblockable(), "weight": weight})
				if hero and hero.hp >= before and hero.state != Hero3D.S.BLOCK:
					_seen = 0                    # his blow was avoided: the opening is earned
					_open = true
				if state != S.ATTACK:
					pass                                         # parried: already staggering
				elif _unblockable():
					Combat3D.dust(global_position - global_transform.basis.z * 1.4 + Vector3(0, 0.1, 0), 1.2)
					Audio.sfx("heavy", 0.05, -3.0)
					Combat3D.rumble(5.0)
			if state == S.ATTACK and _t > (c[2] - c[0] if _swordsman else 0.55):
				if lance:
					lance.guard()
					set_meta("reload", 0.85)           # the shaft is long: it takes him a while to be behind it again
				if not _chain.is_empty() and dist < reach + 1.6 and hero.state != Hero3D.S.DEAD:
					_wind_up(_chain.pop_front(), true)
				else:
					_chain = []
					_go(S.RECOVER)
					if sticks > 0.0 and _open and CUTS[_cut][4]:
						set_meta("reload", sticks)
						set_meta("held", true)
						_anim.pause()                    # bent over it, pulling
						held_fast.emit()
		S.RECOVER:
			_brake(delta)
			if has_meta("held"):
				_model.position.x = sin(_t * 26.0) * 0.012
			else:
				_play("guard" if _swordsman and not ranged else "idle")
			if _t > (1.2 if archetype == "brute" else float(get_meta("reload", 0.6))):
				remove_meta("reload")
				remove_meta("held")
				_cool = randf_range(0.9, 1.7) * (0.6 if archetype == "captain" else 1.0)
				state = S.CHASE
		S.STAGGER:
			_brake(delta, 6.0)
			if _t > _stagger:
				if broken:
					broken = false
					posture = 0.0
					posture_changed.emit(posture)
				state = S.CHASE
		S.TRICK:
			tricks.step(delta, to, dist)
		S.GUARD:
			_brake(delta, 14.0)
			_face(to, delta)
			if _t > _answer:
				if mind and mind.comes_back(dist):
					pass
				elif dist < reach + 0.4 and hold_off <= 0.0:
					_wind_up("backcut", true)      # and answers
				else:
					state = S.CHASE
		S.DEAD:
			_brake(delta)
	if not is_nan(Hero3D.lane):
		velocity.z = 0.0
	_pressure_t -= delta
	_seen_t -= delta
	if _seen_t <= 0.0:                    # even he cannot keep it up for ever
		_seen = 0
	if _pressure_t <= 0.0:
		_pressure = 0
	if archetype == "captain" and state not in [S.STAGGER, S.DEAD] and posture > 0.0:
		posture = maxf(0.0, posture - 3.0 * delta)
		posture_changed.emit(posture)
	if dhal:
		_hold_shield()
	if _swordsman and not ranged and lance == null:
		_show_trail()
	if state not in [S.STAGGER, S.DEAD] and ((global_position.x < ground.x and velocity.x < 0.0) or (global_position.x > ground.y and velocity.x > 0.0)):
		velocity.x = 0.0
	move_and_slide()
	if not is_nan(Hero3D.lane) and state != S.DEAD:
		# a man on foot comes at a rider from the side, on the sword-arm side
		var beside := BESIDE if hero and hero.mount and not ranged else 0.0
		_side = move_toward(_side, beside, 3.0 * delta)
		global_position.z = Hero3D.lane + _side
		_keep_apart(delta)
	_update_bar()


## Sets him to watch the path: he looks away and back by turns, and does not
## know the hero is there until he sees him. Struck before that, he falls to
## one blow.
func watch(away := 3.0, back := 1.6, from := 0.0) -> void:
	watching = true
	_away = away
	_back = back
	_look = from
	_eye = Sprite3D.new()
	_eye.texture = preload("res://assets/ui/eye.png")
	_eye.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_eye.no_depth_test = true
	_eye.pixel_size = 0.0052
	_eye.position.y = 2.2 * _model.scale.y
	add_child(_eye)


func looking_back() -> bool:
	return fmod(_look, _away + _back) > _away


func _watch(delta: float) -> void:
	_brake(delta)
	_play("idle")
	_look += delta
	var back := looking_back()
	rotation.y = lerp_angle(rotation.y, PI * 0.5 if back else -PI * 0.5, minf(1.0, 7.0 * delta))
	var seen := false
	if hero and hero.state != Hero3D.S.DEAD:
		var d := hero.global_position - global_position
		var far := sight * (0.27 if hero.hidden else 1.0)
		seen = absf(d.y) < 1.8 and absf(d.x) < far and -global_transform.basis.z.x * signf(d.x) > 0.35
		if seen:                           # near, he knows him at once; far off, he looks twice
			suspicion += delta / lerpf(0.30, 0.85, absf(d.x) / sight)
	if not seen:
		suspicion = maxf(0.0, suspicion - 0.7 * delta)
	_eye.modulate = Color(1.0, 0.96, 0.86).lerp(Color(1.0, 0.24, 0.10), minf(1.0, suspicion * 1.3))
	_eye.modulate.a = move_toward(_eye.modulate.a, 0.95 if back or seen else 0.34, 1.0)
	_eye.scale = Vector3.ONE * (1.0 + 0.35 * suspicion)
	if suspicion >= 1.0:
		notice()
		spotted.emit(self)


## He knows now, and fights.
func notice() -> void:
	if not watching:
		return
	watching = false
	_cool = 0.5
	state = S.CHASE
	if _eye:
		var tw := _eye.create_tween()
		tw.tween_property(_eye, "scale", Vector3.ONE * 1.7, 0.12)
		tw.tween_property(_eye, "modulate:a", 0.0, 0.5)
		tw.tween_callback(_eye.queue_free)
		_eye = null


## Raise the sword for a cut; `quick` is a follow-up inside a string.
func _wind_up(cut: String, quick := false) -> void:
	var held := cut.ends_with("~")          # he waits for you to flinch
	cut = cut.trim_suffix("~")
	_cut = cut
	_glinted = false
	_tele = telegraph * (0.55 if quick else 1.0) * (1.25 if CUTS[cut][4] else 1.0) * (1.75 if held else 1.0) * (0.78 if tricks and tricks.fury > 0.0 else 1.0)
	_go(S.TELEGRAPH)
	if lance:
		_play("guard")
		lance.draw_back(_tele * 0.7)
	elif _swordsman:
		_act(cut, 0.12 if quick else 0.18, CUTS[cut][0] / (_tele * 0.7))
	else:
		_act("attack1", 0.1, 0.35)


func _run_errand(delta: float) -> void:
	var gap := errand - global_position.x
	# once there he stays there: he must not run to and fro over the spot
	_there = absf(gap) < (1.4 if _there else 0.3)
	if not _there:
		velocity.x = signf(gap) * clampf(absf(gap) * 5.0, 1.2, speed)
		_face(Vector3(gap, 0, 0), delta)
		_play("sprint", 0.9)
		_t = 0.0
		return
	_brake(delta)
	_play("idle")
	if _t > errand_time:
		errand = NAN
		_there = false
		errand_done.emit()


func _guards() -> int:
	return guards if guards >= 0 else int(GUARDS.get(archetype, 0))


func _unblockable() -> bool:
	return archetype == "brute" or (_swordsman and CUTS[_cut][4] and archetype == "captain")


## Which string of cuts comes next. The captain's order is fixed so it can be
## learned; below half strength he adds a cut and hurries.
func _choose_attack() -> void:
	_chain = []
	match archetype:
		"brute":
			_wind_up("cleave")
		"captain":
			var own := strings
			var table := [["slash"], ["slash", "backcut"], ["cleave"], ["backcut", "slash"]] if hp > max_hp * 0.5 \
				else [["slash", "backcut"], ["cleave"], ["slash", "backcut", "cleave"], ["backcut", "slash"]]
			if own.size() == 2:
				table = own[0] if hp > max_hp * 0.5 else own[1]
			_chain = (table[_pattern % table.size()] as Array).duplicate()
			_pattern += 1
			if mind:
				_chain = mind.shape(_chain)
			_wind_up(_chain.pop_front())
		"spear":
			_wind_up("thrust")
		_:
			if archetype == "soldier" and randf() < 0.35:
				_chain = ["backcut"]
			_wind_up("slash")


## Behind the shield, if he carries one; else his sword has to do it.
var dhal: ShieldHold

func ward(speed := 1.0) -> void:
	if not _swordsman:
		_act("dodge", 0.03, speed, 0.04)
	elif dhal and dhal.there():
		if _anim.current_animation != "guard":
			_act("guard", 0.06, 0.5, 0.05)
		dhal.flash(0.45)
		dhal.jolt(0.9)
	else:
		_act("block", 0.03, speed, 0.04)


func _hold_shield() -> void:
	var want := state == S.GUARD or (tricks != null and state == S.TRICK and tricks.now == "stance") or (archetype == "captain" and hold_off > 0.0 and state == S.CHASE)
	if want != dhal.raised:
		dhal.raise(want and dhal.there())


func _act(a: String, blend := 0.08, speed := 1.0, from := 0.0) -> void:
	_anim.speed_scale = speed            # no stop() first: it would throw the blend away
	_anim.play(a, blend)
	_anim.seek(from)


func _tip() -> Vector3:
	if lance:
		return lance.tip()
	if _blade.is_empty():
		return global_position + Vector3(0, 2.0, 0)
	return Combat3D.blade_world(_blade)[1]


func _go(s: S) -> void:
	state = s
	if tricks and s != S.TRICK:
		tricks.stop()
	if has_meta("held"):
		remove_meta("held")
		_model.position.x = 0.0
	if _hold and s != S.TELEGRAPH and _hold.bent():     # struck while he aims: the arrow is not loosed
		_hold.loose()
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


const WALK_CLIP := 1.09              ## m/s, for a man of the figure's own size

func _play(a: String, speed := 1.0) -> void:
	# he gives ground facing his man: his feet go backwards with him, as far as he goes
	if a in ["walk", "jog", "run"]:
		var on := velocity.dot(-global_basis.z)
		if a == "walk" and absf(on) > 0.3:         # the clip walks as fast as he does: no foot slides
			speed = signf(on) * clampf(absf(on) / (WALK_CLIP * _model.scale.y), 0.6, 1.7)
		elif on < -0.3:
			speed = -clampf(-on / 3.2, 0.6, 1.6)
	_anim.speed_scale = speed
	if _anim.current_animation != a or not _anim.is_playing():
		_anim.play(a, 0.2)


## A commander who is losing, or at his great blow: his element is in his blade.
func alight() -> bool:
	return element != "" and (hp < max_hp * BossTricks.LOSING or _unblockable())


## A thin arc of light behind the enemy blade, only while it cuts.
func _show_trail() -> void:
	if _blade.is_empty():
		return
	if state == S.ATTACK:
		if _trail == null:
			_trail = SwordTrail3D.new()
			_trail.source = func(): return Combat3D.blade_world(_blade)
			add_child(_trail)
		_trail.plain = "red" if _unblockable() else "steel"
		_trail.take_up(element if alight() else "")
		_trail.on = true
	elif _trail:
		_trail.on = false


## No shield between him and an arrow: his guard is broken, he reels, or his
## great blow has found only air.
func is_open() -> bool:
	return broken or state == S.STAGGER or (state == S.RECOVER and _open)


var was_open := false              ## as the last arrow reached him


## How hard a blow shakes him: its own kind, and Pratap's force.
func _shaken_by(info: Dictionary) -> float:
	var by: Variant = info.get("source")
	return float(info.get("shake", 1.0)) * (by._force_k if is_instance_valid(by) and by is Hero3D else 1.0)


## Captain only: parries and heavy cuts wear his guard down until it breaks.
func add_posture(v: float) -> bool:
	if archetype != "captain" or broken:
		return false
	posture = minf(POSTURE_MAX, posture + v * poise)
	posture_changed.emit(posture)
	if posture < POSTURE_MAX:
		return false
	broken = true
	if hero:
		hero.guards_broken += 1
	guard_broken.emit()
	_chain = []
	_stagger = 2.6
	_go(S.STAGGER)
	if _swordsman:
		_act("hithead", 0.05, 0.28)
	Combat3D.sparks(global_position + Vector3(0, 1.4, 0), Vector3.UP, 28, true)
	Audio.sfx("guard_break", 0.03, 1.0)
	Combat3D.rumble(8.0, 80)
	return true


## His blade is falling, or about to: a cut of ours will meet it.
func is_cutting() -> bool:
	if ranged or lance or archetype == "brute" or _unblockable():
		return false
	return (state == S.TELEGRAPH and _t > _tele - 0.1) or (state == S.ATTACK and not _hit_done)


## Blades meet in mid-swing: his cut is stopped and he gives ground.
func clash(dir: Vector3) -> void:
	_chain = []
	velocity.x = dir.x * 4.5
	velocity.z = dir.z * 4.5
	if add_posture(10.0 if _seen < 2 else 3.0):
		return
	_stagger = 0.38
	_go(S.STAGGER)
	ward(1.1)


## Knocked flat by a horse: hurt a little, up again in a moment.
func bowl_over(dir: Vector3) -> void:
	if state == S.DEAD:
		return
	_chain = []
	if _aim_line:
		_aim_line.visible = false
	hp = maxf(1.0, hp - 6.0)
	velocity = Vector3(dir.x * 5.0, 2.2, 0)
	var light := archetype in ["minion", "archer", "musket"]
	_stagger = 2.0 if light else 0.9
	_go(S.STAGGER)
	if not _swordsman:
		_act("dodge", 0.05, 0.8)
	elif light:
		_act("knock", 0.05, 1.2)
		_anim.queue("getup")
	else:
		_act("hithead", 0.05, 0.6)


## The Rana's war cry: the small fry lose heart for a moment, a commander gives
## a step and keeps his shield up. `after` seconds later, the farther he stands.
func daunted(side: float, after := 0.0) -> void:
	if after > 0.0:
		await get_tree().create_timer(after, false).timeout
	if state == S.DEAD or state == S.STAGGER or not is_physics_processing():
		return
	if watching:
		notice()
		return
	_chain = []
	if _aim_line:
		_aim_line.visible = false
	velocity.x = side * 2.6
	if archetype == "captain":
		if not add_posture(16.0):
			_go(S.CHASE)
			hold_off = maxf(hold_off, 1.1)
		return
	_stagger = 0.8 if archetype == "brute" else 1.7
	_go(S.STAGGER)
	_act("hithead" if _swordsman else "dodge", 0.12, 0.55)


## The hero fell and begins again at his checkpoint: so does his opponent, with
## all his strength. Nothing struck before counts any more.
func rally() -> void:
	if state == S.DEAD:
		return
	hp = max_hp
	posture = 0.0
	broken = false
	hold_off = 0.0
	_told_end = false
	_ending = false
	_seen = 0
	_taken = 0
	_caught = 0
	_pressure = 0
	_open = false
	_chain = []
	posture_changed.emit(posture)
	if tricks:
		tricks.afresh()
	if mind:
		mind.after_fall()
	if archetype == "captain":
		_go(S.CHASE)
		_cool = 1.2


func can_be_finished() -> bool:
	return state == S.STAGGER and archetype != "captain" and (_stagger >= 0.9 or hp <= max_hp * 0.25)


func finish(_by: Node) -> void:
	take_hit({"damage": hp + 1.0, "heavy": true, "dir": -global_transform.basis.z, "source": _by})


## The weapon falls from the dead hand and tumbles to the ground.
func _drop_prop(d: Vector3) -> void:
	var keep := _prop.global_transform
	_prop.get_parent().remove_child(_prop)
	if _hold:                      # the string goes with it, the hands let go
		_hold.loose()
		_hold.queue_free()
		_hold = null
	get_parent().add_child(_prop)
	_prop.global_transform = keep
	var tw := _prop.create_tween().set_parallel(true)
	var land := keep.origin + d * 0.8
	land.y = global_position.y + 0.05
	tw.tween_property(_prop, "global_position", land, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_prop, "rotation", _prop.rotation + Vector3(PI / 2, randf_range(-1, 1), 0), 0.55)
	tw.chain().tween_callback(func(): Combat3D.dust(land, 0.3))
	get_tree().create_timer(6.0, false).timeout.connect(_prop.queue_free)


## He keeps the point between them: comes no nearer than it reaches, and gives
## ground to a man who gets past it.
func _spear_chase(to: Vector3, dist: float, delta: float) -> void:
	_face(to, delta)
	if not _levelled and dist < 5.5:
		_levelled = true
		levels_spear.emit()
	if hold_off > 0.0 or dist < 1.95:
		velocity.x = -signf(to.x) * 1.7
		if test_move(global_transform, Vector3(-signf(to.x) * 0.3, 0, 0)):
			velocity.x = 0.0
		_play("walk" if absf(velocity.x) > 0.5 else "guard")
		_cool = maxf(_cool, 0.15)
	elif dist > reach - 0.1:
		var sp := speed if dist > 3.6 else speed * 0.55
		velocity.x = signf(to.x) * sp
		_play("jog" if sp > 2.5 else "walk", clampf(sp / (3.2 if sp > 2.5 else 1.5), 0.6, 1.3))
	else:
		_brake(delta)
		_play("guard")
		if _cool <= 0.0 and _may_attack():
			_choose_attack()


## The shaft is cut through. He throws it down and draws his sword.
func snap_spear(dir: Vector3) -> void:
	if lance == null:
		return
	var at := lance.spear.global_position
	Combat3D.splinters(at, dir)
	Audio.sfx("branch", 0.06, 1.0)
	lance.let_go(get_parent(), global_position.y, dir, true)
	lance = null
	_draw_sword()


func _draw_sword() -> void:
	archetype = "soldier"
	reach = 1.7
	telegraph = 0.65 * float(Game.difficulty().windup)
	var b := Combat3D.blade_of(_model)
	if not b.is_empty():
		(b.mesh as MeshInstance3D).visible = true


func on_parried() -> void:
	if lance:
		snap_spear((global_position - hero.global_position).normalized() if hero else Vector3.UP)
	_chain = []
	_seen = 0
	if hero:
		var away := global_position - hero.global_position
		away.y = 0
		velocity.x = away.normalized().x * 3.0
		velocity.z = away.normalized().z * 3.0
	if add_posture(34.0):
		return
	_stagger = 1.25
	_go(S.STAGGER)
	if _swordsman:
		_act("hithead", 0.04, 0.45)
	else:
		_act("dodge", 0.05, 0.8)


const TIRES := 6                 ## on Easy: so many blows an officer catches before his arm gives way
const TIRES_LATER := 8           ## and a commander
var _caught := 0

## Returns "guarded" (blade caught on steel), "absorbed", "hit" or "killed".
## On Easy there is a way through for whoever only strikes, too: without it a
## player who never blocks stood before an officer for ever.
func take_hit(info: Dictionary) -> String:
	var got := _take(info)
	if got == "guarded" and archetype == "captain" and state != S.TRICK and info.get("source") is Hero3D and Game.settings.get("difficulty", "normal") == "easy":
		_caught += 1
		if _caught >= (TIRES if second else TIRES_LATER):
			_caught = 0
			add_posture(POSTURE_MAX * 2.0)
	return got


func _take(info: Dictionary) -> String:
	if state == S.DEAD:
		return "ignored"
	if watching:                           # he never knew
		watching = false
		if _eye:
			_eye.queue_free()
			_eye = null
		hp = 0.0
		_die(info)
		return "killed"
	var heavy: bool = info.get("heavy", false)
	var power: bool = info.has("power")    # one of the Rana's own: nothing he has learnt helps against it
	var arrow: bool = info.has("by_hand")  # the Rana's own shot is met like a cut of his
	var by_blade: bool = info.get("source") is Hero3D and (arrow or not info.has("projectile")) and (info.source as Hero3D).mount == null
	if tricks and by_blade and state == S.TRICK and tricks.baited(info):
		return "guarded"
	if info.has("over"):                   # from above, or before he knows it: no shield is there
		by_blade = false
	if power:
		by_blade = false
		if lance and not info.has("projectile"):
			snap_spear(info.get("dir", Vector3.ZERO))
	var ready := state in [S.CHASE, S.IDLE, S.GUARD] or (archetype == "captain" and state == S.RECOVER and not _open)
	var boss := archetype == "captain"
	if mind and by_blade and mind.holds():   # he knew it was coming
		velocity.x += info.get("dir", Vector3.ZERO).x * 1.2
		dhal.jolt(0.9) if dhal and dhal.there() else ward()
		return "guarded"
	if boss and by_blade and _seen >= 2 and not broken:
		# the same cuts, one after another, beat his guard once. Not twice: until
		# he is parried or made to miss he swings through them, and turns even
		# the great cut aside with an answer already on its way.
		if state == S.TELEGRAPH:
			return "guarded"
		if heavy and state in [S.CHASE, S.IDLE, S.GUARD]:
			_go(S.GUARD)
			_answer = 0.2
			ward()
			velocity.x = info.get("dir", Vector3.ZERO).x * 3.0
			read_him.emit()
			return "guarded"
	if boss and by_blade and (state == S.TELEGRAPH or (heavy and state in [S.CHASE, S.IDLE, S.GUARD])):
		_seen_t = 6.0
		_seen += 2 if heavy else 1        # beaten to it by swinging first, or through his guard
	if boss and by_blade and not heavy and _taken >= 3 and state == S.TELEGRAPH:
		return "guarded"                   # he has had enough: turns the cut aside and swings through
	if boss and _taken >= 4 and not broken and state == S.STAGGER:
		ready = true                       # enough: he gets his shield up again
	if boss and hold_off > 0.0 and not power:            # nothing gets past the shield while he waits
		_go(S.GUARD)
		_answer = 0.3
		ward()
		return "guarded"
	if lance and by_blade and heavy and not arrow:
		snap_spear(info.get("dir", Vector3.ZERO))
	elif lance and by_blade and not arrow and state in [S.TELEGRAPH, S.ATTACK]:
		return "guarded"                   # the shaft is in the way, and the point is still coming
	if by_blade and not heavy and ready and (boss or _pressure < _guards()):
		_pressure += 1
		_pressure_t = 2.2
		var held := _t if state == S.GUARD else 0.0
		_go(S.GUARD)
		_answer = 0.5 if boss else 0.7
		if boss and _pressure >= 2:        # hammering on the shield only invites the answer
			_t = held
			_answer = 0.3
			if _seen < 2:
				add_posture(3.0 * _shaken_by(info))
			if broken:
				return "guarded"
		ward()
		velocity.x = info.get("dir", Vector3.ZERO).x * 2.2
		return "guarded"
	var dmg := float(info.get("damage", 10.0)) * (1.8 if broken else 1.0)
	if arrow:
		was_open = is_open()
		if was_open:
			dmg *= HeroBow.OPENED
	if _ending:
		return "hit"
	var was := hp
	hp -= dmg
	if _told_end and _spared > 0.0 and dmg < 5000.0:
		hp = maxf(hp, 1.0)                    # a cut too many must not take the final blow from the player
	if living:
		living.struck(info.get("dir", Vector3.ZERO), 1.0 if heavy else 0.55)
	if archetype == "captain" and quiet and not second and dmg < 5000.0 and not _told_end and hp <= max_hp * END and turning <= 0.0:
		# he reels: no single blow carries him past this moment
		_told_end = true
		_spared = SPARED
		hp = maxf(hp, minf(was, max_hp * END * 0.6))
		posture = 0.0
		broken = false
		_chain = []
		posture_changed.emit(posture)
		_stagger = 2.5
		_go(S.STAGGER)
		_act("hithead", 0.05, 0.6)
		nearly_done.emit()
		return "hit"
	if turning > 0.0 and hp <= turning and dmg < 5000.0:
		hp = turning
		turning = 0.0
		posture = 0.0
		broken = false
		_chain = []
		posture_changed.emit(posture)
		velocity.x = info.get("dir", Vector3.ZERO).x * 6.0
		_stagger = 0.5
		_go(S.STAGGER)
		_act("hithead", 0.03, 1.0)
		turned.emit()
		return "hit"
	if hp <= 0.0:
		_die(info)
		return "killed"
	if archetype == "brute" and not heavy:
		# a big man, but he feels it: between his blows a cut rocks him back
		if state == S.RECOVER or state == S.STAGGER or (state == S.CHASE and _cool > 0.0):
			_stagger = maxf(0.3, (_stagger - _t) if state == S.STAGGER else 0.0)
			_go(S.STAGGER)
			_act("hit", 0.03, 0.9)
			velocity.x = info.get("dir", Vector3.ZERO).x * 1.5
			return "hit"
		return "absorbed"
	if archetype == "captain":
		# every cut that gets through is felt; only his great blow cannot be stopped
		if broken:
			_act("hit", 0.03, 0.6)
			return "hit"
		if add_posture((16.0 if heavy else 6.0) * _shaken_by(info)):
			return "hit"
		if (state in [S.TELEGRAPH, S.ATTACK] and _unblockable() and not power) or (state == S.TRICK and tricks.steady() and not power):
			return "absorbed"
		_taken += 2 if heavy else 1
		_pressure = 0
	if _aim_line:
		_aim_line.visible = false
	_chain = []
	var d: Vector3 = info.get("dir", Vector3.ZERO)
	var shove := (5.0 if heavy else 2.5) * float(info.get("push", 1.0))      # the weight that was behind it
	velocity.x = d.x * shove
	velocity.z = d.z * shove
	# a cut into an opening does not close it
	_stagger = maxf(0.9 if heavy else 0.42, (_stagger - _t) if state == S.STAGGER else 0.0)
	_go(S.STAGGER)
	if _swordsman:
		_act("hithead" if heavy else "hit", 0.03, 0.6 if heavy else 1.0)
	else:
		_act("dodge", 0.05, 2.2)
	return "hit"


const END := 0.1                  ## of his strength: from here on the last form ends it
signal nearly_done
var _ending := false             ## it is being done
var _told_end := false
const SPARED := 5.0               ## so many seconds only the final blow, or a fall, ends him
var _spared := 0.0


func at_end() -> bool:
	return archetype == "captain" and not second and alive() and not _ending and hp <= max_hp * END + 0.01 and quiet


## He is in the middle of it and does nothing any more.
func hold_for_the_end(_by: Hero3D) -> void:
	_ending = true
	_chain = []
	velocity = Vector3.ZERO
	_stagger = 30.0
	_go(S.STAGGER)
	visible = true
	_act("hithead", 0.1, 0.5)


## The struck man lights up for an instant, so the eye sees who was hit.
func flash_hit() -> void:
	if _flash_mat == null:
		_flash_mat = StandardMaterial3D.new()
		_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	for m in _model.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_overlay = _flash_mat
	_flash_mat.albedo_color = Color(1.0, 0.8, 0.55, 0.2)
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_interval(0.05)
	tw.tween_property(_flash_mat, "albedo_color:a", 0.0, 0.12)
	tw.tween_callback(_flash_over)


func _die(info: Dictionary) -> void:
	_go(S.DEAD)
	collision_layer = 0
	if _trail:
		_trail.on = false
	_act("knock" if _swordsman and info.get("heavy", false) else ("fall" if _swordsman else "death"), 0.06, 1.2, 0.2 if _swordsman and not info.get("heavy", false) else 0.0)
	if _aim_line:
		_aim_line.visible = false
	var d: Vector3 = info.get("dir", Vector3.ZERO)
	velocity.x = d.x * 3.0
	velocity.z = d.z * 3.0
	if info.get("heavy", false) and archetype in ["minion", "archer", "musket", "soldier", "spear"]:
		# a heavy blow throws a light body off its feet
		var k := 6.5 if archetype == "minion" else 4.5
		velocity.x = d.x * k
		velocity.z = d.z * k
		velocity.y = 3.8 if archetype == "minion" else 2.6
		if not _swordsman:
			_act("death", 0.05, 1.5)
	if _prop:
		_drop_prop(d)
	if lance:
		lance.let_go(get_parent(), global_position.y, d)
		lance = null
	Audio.sfx("fall", 0.05, -2.0)
	defeated.emit(self)
	if quiet:                      # 2.5D chapters: no coins, no counters
		var tq := create_tween()
		tq.tween_interval(4.0)
		tq.tween_property(_model, "position:y", -0.6, 1.2)
		tq.tween_callback(queue_free)
		return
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
	_bar.visible = state != S.DEAD and hp < max_hp and not (quiet and archetype == "captain")
	if _bar.visible and not is_equal_approx(hp, _bar_hp):
		_bar_hp = hp
		var img := Image.create(64, 6, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0.6))
		img.fill_rect(Rect2i(1, 1, int(62.0 * maxf(0.0, hp) / max_hp), 4), Color("a8321f"))
		(_bar.texture as ImageTexture).update(img)


## The layer of the flash is taken off again: left on, it was drawn over him, unseen,
## for as long as he lived.
func _flash_over() -> void:
	for m in _model.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_overlay = null
	ClearFigures.redraw(_model)
