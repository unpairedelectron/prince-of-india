class_name HeroBow
extends Node
## Pratap with the bow. ATTACK draws it: let go at once and it is a quick arrow,
## which a shield stops; hold it until the bow is full and the arrow strikes like
## a heavy blow. While he draws he can walk, but he has no guard. He has ten
## arrows for a fight, and no more: a full quiver again at a checkpoint and
## before a duel. They bite deepest while a man's guard is down (OPENED). With
## none left he strikes with the bow itself, so the button always does something. The dhal
## comes off his back for BLOCK. A child of the hero, who hands over to it
## whenever his blow is one of these (`_cut.bow`).

signal changed                    ## the number of arrows
const QUIVER := 10
const OPENED := 1.5               ## an arrow into a man whose guard is down (Foe3D.is_open)
const READY := 0.22               ## sooner than this no arrow leaves the string
const FULL := 0.55                ## so long until the bow is full
const FAR := 10.5                 ## nobody further off is aimed at: he would be out of the picture
const QUICK := 12.0
const GREAT := 37.0
const SPEED := 30.0
const HARD := 44.0
const BUTT := {"clip": "backcut", "from": 0.06, "len": 0.58, "hit": 0.18, "cancel": 0.42, "dmg": 6.0, "reach": 2.0, "heavy": false, "step": 1.0}

const DRAW := {"bow": "draw", "len": 9.0, "hit": 9.0, "cancel": 9.0, "dmg": 0.0, "reach": 0.0, "heavy": false, "step": 0.0}
const RAIN := {"bow": "rain", "len": 1.5, "hit": 9.0, "cancel": 9.0, "dmg": 0.0, "reach": 0.0, "heavy": true, "step": 0.0}
const COMET := {"bow": "comet", "len": 1.25, "hit": 9.0, "cancel": 9.0, "dmg": 0.0, "reach": 0.0, "heavy": true, "step": 0.0}
const CROWN := {"bow": "crown", "len": 0.75, "hit": 9.0, "cancel": 9.0, "dmg": 0.0, "reach": 0.0, "heavy": true, "step": 0.0}

const RAIN_EACH := 6.0
const COMET_DMG := 34.0
const COMET_V := 58.0
const COMET_FAR := 13.0
const CROWN_EACH := 15.0

var hero: Hero3D
var hold: BowHold
var stars: Array = []             ## which of StarForms.FORMS are open
var left := QUIVER
var shots := 0                    ## for the tests
var openings := 0
var quiver: BoneAttachment3D
var _how := ""                    ## "", "step", "over" or "fall"
var _gone := -1.0                 ## when the arrow left
var _full := false
var _sent := 0
var tilt := 0.0                   ## he aims higher or lower himself: the thumb slides on ATTACK, or the up and down keys
var _dots: MultiMeshInstance3D
const TILT := 0.45                ## as far as that goes, in radians


static func give(h: Hero3D) -> HeroBow:
	var b := HeroBow.new()
	b.name = "HeroBow"
	b.hero = h
	b.hold = BowHold.give(h._model)
	if b.hold == null:
		b.free()
		return null
	b.hold.name = "OwnBow"
	b.hold.get_parent().move_child(b.hold, 0)     # the shield arm is laid over it
	h.add_child(b)
	b._hang_quiver()
	b._look_for_strapped()
	b.show_it(false)
	return b


func show_it(on: bool) -> void:
	hold.active = on
	hold.bow.visible = on
	quiver.visible = on
	if not on:
		_strap(true)
		hold.loose()
		hold.draw = 0.0


## At his right hip, the feathers behind his hand.
func _hang_quiver() -> void:
	var sk := hold.get_skeleton()
	quiver = BoneAttachment3D.new()
	quiver.name = "Quiver"
	quiver.bone_name = "Hips"
	sk.add_child(quiver)
	var hang := Node3D.new()
	quiver.add_child(hang)
	var rest := sk.get_bone_global_rest(sk.find_bone("Hips"))
	hang.transform = rest.affine_inverse() * Transform3D(Basis(Vector3.RIGHT, -0.62) * Basis(Vector3.BACK, 0.12), rest.origin + Vector3(-0.21, -0.02, -0.06))
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color(0.30, 0.12, 0.07)
	leather.roughness = 0.7
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.80, 0.60, 0.28)
	brass.metallic = 0.6
	brass.roughness = 0.4
	for part in [[0.062, 0.046, 0.52, 0.0, leather], [0.066, 0.066, 0.035, 0.25, brass], [0.049, 0.046, 0.05, -0.25, brass], [0.058, 0.058, 0.02, 0.08, brass]]:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = part[0]
		c.bottom_radius = part[1]
		c.height = part[2]
		c.radial_segments = 12
		c.rings = 1
		m.mesh = c
		m.position.y = part[3]
		m.material_override = part[4]
		hang.add_child(m)
	for i in 6:
		var a := Projectile3D.arrow_model()
		a.rotation.x = -PI * 0.5                        # its point down
		a.position = Vector3(0.03 * cos(i * 1.05), 0.03 + 0.02 * (i % 3), 0.03 * sin(i * 1.05))
		hang.add_child(a)


## What is on his left arm: the bow, or for the length of a block the dhal, with
## the bow in the other hand.
func guard(up: bool) -> void:
	hold.aside = up
	for mi in hero._model.find_children("*_LeftForeArm", "MeshInstance3D", true, false):
		if mi.has_meta("his_shield"):
			(mi as Node3D).visible = up
	_strap(up)


## Amar Singh's shield is of one piece with the rest of his steel: then that
## piece has a second shape without it.
var _steel: MeshInstance3D
var _with: Mesh
var _without: Mesh

func _strap(on: bool) -> void:
	if _with == null:
		return
	_steel.mesh = _with if on else _without


func _look_for_strapped() -> void:
	var sk := hold.get_skeleton()
	for mi: MeshInstance3D in sk.find_children("*_metal", "MeshInstance3D", true, false):
		var bare := _bare(mi.mesh as ArrayMesh, sk)
		if bare:
			_steel = mi
			_with = mi.mesh
			_without = bare


static var _bared := {}

## The same steel without what is round, half a metre wide and fixed to the left
## forearm; null if there is nothing of the kind.
static func _bare(from: ArrayMesh, sk: Skeleton3D) -> ArrayMesh:
	if from == null or from.get_surface_count() != 1:
		return null
	if _bared.has(from.get_rid()):
		return _bared[from.get_rid()]
	_bared[from.get_rid()] = null
	var a := from.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var tri: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if a[Mesh.ARRAY_BONES] == null or tri.is_empty():
		return null
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / v.size()
	var arm := sk.find_bone("LeftForeArm")
	var p := sk.get_bone_global_rest(arm).origin
	var q := sk.get_bone_global_rest(sk.find_bone("LeftHand")).origin
	# what hangs together there, piece by piece
	var up := PackedInt32Array()
	up.resize(v.size())
	var spot := {}
	for i in v.size():
		up[i] = -1
		for k in per:
			if bones[i * per + k] == arm and weights[i * per + k] > 0.99:
				up[i] = spot.get_or_add(v[i].snapped(Vector3.ONE * 0.0005), i)
	for t in range(0, tri.size(), 3):
		if up[tri[t]] < 0 or up[tri[t + 1]] < 0 or up[tri[t + 2]] < 0:
			continue
		var one := _root(up, tri[t])
		up[_root(up, tri[t + 1])] = one
		up[_root(up, tri[t + 2])] = one
	var box := {}
	for i in v.size():
		if up[i] >= 0:
			var r := _root(up, i)
			box[r] = (box[r] as AABB).expand(v[i]) if box.has(r) else AABB(v[i], Vector3.ZERO)
	var off := {}
	for r in box:
		var c: Vector3 = (box[r] as AABB).get_center()
		if (box[r] as AABB).get_longest_axis_size() > 0.35 or c.distance_to(Geometry3D.get_closest_point_to_segment_uncapped(c, p, q)) > 0.03:
			off[r] = true
	if off.is_empty():
		return null
	var keep := PackedInt32Array()
	for t in range(0, tri.size(), 3):
		if up[tri[t]] >= 0 and off.has(_root(up, tri[t])):
			continue
		keep.append_array([tri[t], tri[t + 1], tri[t + 2]])
	a[Mesh.ARRAY_INDEX] = keep
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	m.surface_set_material(0, from.surface_get_material(0))
	m.custom_aabb = from.get_aabb()
	_bared[from.get_rid()] = m
	return m


static func _root(up: PackedInt32Array, i: int) -> int:
	while up[i] != i:
		i = up[i]
	return i


## The hero goes over to something else: the string goes home.
func went(s: int) -> void:
	_show_way(Vector3.ZERO, 0.0)
	if hold.bent():
		hold.loose()
	hold.over_head = 0.0
	guard(s == Hero3D.S.BLOCK)


## At a checkpoint, before a duel, and when he begins again.
func refill() -> void:
	left = QUIVER
	changed.emit()


# ------------------------------------------------------------------ the shot

## Whom he shoots at: the nearest before him, or whoever is upon him from behind.
func mark(dx := 0.0) -> Foe3D:
	if dx == 0.0:
		dx = signf(hero.forward().x)
	var best: Foe3D = null
	var near := INF
	for f in get_tree().get_nodes_in_group("foe3d"):
		if not f.alive() or not f.is_physics_processing():
			continue
		var d: Vector3 = f.global_position - hero.global_position
		if absf(d.x) > FAR or absf(d.y) > 5.0:
			continue
		var far := absf(d.x)
		if d.x * dx < 0.0:
			if far > 2.6:
				continue
			far += 1.5
		if far < near:
			near = far
			best = f
	return best


func from() -> Vector3:
	return hero.global_transform * Vector3(0.02, 1.45, -0.6)


## The way the arrow has to take, with the man's own way in it.
func _way(f: Foe3D, speed: float) -> Vector3:
	var dx := signf(hero.forward().x)
	var o := _in_the_way(f)
	if o:
		return Combat3D.ballistic(from(), Vector3(o.global_position.x, o.global_position.y + 0.7, 0), speed, 9.8)
	if f == null:
		return Vector3(dx * speed, speed * 0.03, 0)
	var at := f.global_position + Vector3(0, 1.25, 0)
	at.x += clampf(f.velocity.x, -4.0, 4.0) * absf(at.x - from().x) / speed
	if (at.x - from().x) * dx < 0.35:              # body to body
		return Vector3(dx * speed, 0, 0)
	return Combat3D.ballistic(from(), at, speed, 9.8)


func start(how := "") -> void:
	hero._buf = ""
	if left <= 0:
		hero.butt()
		return
	hero._combo = 0
	hero._go(Hero3D.S.ATTACK)
	hero._cut = DRAW
	_how = how
	_sent = 0
	_gone = -1.0
	_full = false
	_turn_to(mark())
	tilt = 0.0
	if how != "":
		if how == "fall":
			hero.velocity.y = maxf(hero.velocity.y, 2.8)
		hold.draw = 0.45
	else:
		hold.draw = maxf(hold.draw, 0.25)
	hold.bend(0.20)
	Audio.sfx("dodge", 0.1, -20.0, 1.7)


## Up is above the line he would take by himself.
func _wanted_tilt() -> float:
	var y := 0.0
	if hero.input_enabled:
		y = Input.get_axis("move_down", "move_up")
		for b in get_tree().get_nodes_in_group("attack_button"):
			var s: float = -b.slide.y
			if absf(s) > 0.35:                   # a thumb that only rests is not aiming
				y += signf(s) * (absf(s) - 0.35) * 0.75
	return clampf(y, -1.0, 1.0) * TILT


func _tilted(v: Vector3) -> Vector3:
	return v.rotated(Vector3.BACK, tilt * signf(v.x)) if absf(tilt) > 0.01 else v


## The way the arrow would take, in points of light that grow fainter.
func _show_way(v: Vector3, k: float) -> void:
	if _dots == null:
		if k <= 0.0:
			return
		_dots = MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 0.19
		mm.mesh = q
		mm.instance_count = 24
		_dots.multimesh = mm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = Kumbhalgarh.halo()
		m.disable_fog = true
		m.no_depth_test = true
		_dots.material_override = m
		_dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_dots.top_level = true
		add_child(_dots)
	_dots.visible = k > 0.0
	if k <= 0.0:
		return
	var at := from()
	var f := mark()
	var stop := FAR if f == null else absf(f.global_position.x - at.x) - 0.1
	_dots.global_transform = Transform3D(Basis(), Vector3.ZERO)
	_dots.custom_aabb = AABB(at - Vector3(14, 8, 2), Vector3(28, 16, 4))
	for i in 24:
		var t := (0.8 + i * 0.42) / maxf(1.0, absf(v.x))
		var p := at + v * t + Vector3.DOWN * 4.9 * t * t
		var seen := absf(p.x - at.x) < stop and p.y > hero.global_position.y - 0.4
		var s := 1.0 - 0.022 * i
		_dots.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s), p + Vector3(0, 0, 0.12)))
		var c := Color(1.0, 0.72, 0.22) if f and f.is_open() else hero._glint() if _full else Color(1.0, 0.95, 0.85)      # gold: now
		c.a = (k * (1.0 if _full else 0.75) * (1.0 - i / 28.0)) if seen else 0.0
		_dots.multimesh.set_instance_color(i, c)


func _turn_to(f: Foe3D) -> void:
	var stick := hero._move_input().x
	var dx := signf(f.global_position.x - hero.global_position.x) if f else (signf(stick) if absf(stick) > 0.3 else signf(hero.forward().x))
	if dx != 0.0:
		hero.rotation.y = atan2(-dx, 0.0)


func step(delta: float) -> void:
	match _how:
		"fall": _fall(delta)
		_: _draw(delta)


func _draw(delta: float) -> void:
	var t: float = hero._t
	var f := mark()
	if _gone < 0.0:
		_turn_to(f)
	if _gone < 0.0 and _how == "":
		tilt = lerpf(tilt, _wanted_tilt(), minf(1.0, 14.0 * delta))
	var v := _tilted(_way(f, HARD if t >= FULL else SPEED))
	_show_way(v, smoothstep(0.12, 0.32, t) if _gone < 0.0 and _how == "" and hero._held("attack") else 0.0)
	hold.pitch = clampf(atan2(v.y, absf(v.x)), -0.7, 0.7)
	_walk(delta)
	if _gone >= 0.0:
		var after := t - _gone
		if after > 0.16 and hero._buffered("attack"):
			start()
		elif after > 0.10 and hero.stamina >= 20.0 and hero._buffered("dodge"):
			_away()
		elif after > 0.22 and hero._held("block") and hero.is_on_floor():
			_shield()
		elif after > 0.34:
			hero._go(Hero3D.S.MOVE)
		return
	if t > READY and hero.stamina >= 20.0 and hero._buffered("dodge"):
		_away()
		return
	if t > 0.12 and _how == "" and hero._pressed("block") and hero.is_on_floor():
		_shield()
		return
	if not _full and t >= FULL and _how == "":     # felt and seen: now it is a great one
		_full = true
		Combat3D.flash(from(), hero._glint(), 0.8, 0.0, 0.18)
		Audio.sfx("parry", 0.0, -15.0, 1.6)
	if t >= READY and (_how != "" or not hero._held("attack")):
		var great := _full or _how != ""
		loose(v if not great else _tilted(_way(f, HARD)), great, _how == "over", "b_line" in stars and _full)
		_gone = t
		hero._cut = DRAW.duplicate()                # what else can be struck in a level asks for the moment of the blow
		hero._cut.hit = t


func _away() -> void:
	var d := hero._move_input()
	hero._start_dodge(d if d.length() > 0.1 else hero.forward())


func _shield() -> void:
	hero._block_t = 0.0
	hero._go(Hero3D.S.BLOCK)


## With the bow up he goes step by step, his face to them.
func _walk(delta: float) -> void:
	if not hero.is_on_floor():
		return
	var x := hero._move_input().x
	if absf(x) > 0.3 and mark() == null:              # nobody near: he shoots as he goes
		hero.velocity.x = move_toward(hero.velocity.x, signf(x) * Hero3D.RUN * 0.62, 30.0 * delta)
		hero._play(hero._clip("sprint", "run"), 0.15, 0.62)
		if hero.is_on_wall() and hero._can_step(signf(x)):
			hero.velocity.y = 5.4
	elif absf(x) < 0.3 or hero._man_in_way(signf(x)):
		hero._brake(delta, 24.0)
		hero._play("guard", 0.15)
	else:
		hero.velocity.x = move_toward(hero.velocity.x, signf(x) * 2.3, 20.0 * delta)
		hero._play("walk", 0.15, 1.25 * signf(x * hero.forward().x))


func loose(v: Vector3, great: bool, over := false, through := false, dmg := -1.0) -> Projectile3D:
	left = maxi(0, left - 1)
	shots += 1
	changed.emit()
	hold.loose()
	Audio.sfx("bow", 0.06, 1.0 if great else -3.0, 0.85 if great else 1.1)
	if great:
		hero._feel(0.03, 3.0, 22)
	var p := _arrow(from(), v, dmg if dmg >= 0.0 else GREAT if great else QUICK)
	p.heavy = great
	p.over = over
	p.through = through
	if great or hero.kindled > 0.0:
		p.shine("star" if hero.kindled > 0.0 or through else "")
	if mark() == null:
		_at_the_others(p, great)
	return p


## One arrow of his.
func _arrow(at: Vector3, v: Vector3, dmg: float) -> Projectile3D:
	var p := Projectile3D.fire(hero.get_parent(), "arrow", at, v, dmg * hero._cut_k * (1.2 if hero.kindled > 0.0 else 1.0), hero)
	p.friendly = true
	p.by_hand = true
	p.drag = 0.0
	return p


## Nobody of his own before him: then into the fight of his men.
func _at_the_others(p: Projectile3D, great: bool) -> void:
	for b in get_tree().get_nodes_in_group("war_band"):
		var w: Warrior = b.before(hero, FAR)
		if w == null:
			continue
		var to := Vector3(w.foot.x, w.global_position.y + 1.2, w.foot.y)
		p.vel = Combat3D.ballistic(p.global_position, to, SPEED, 9.8)
		p.life = absf(to.x - p.global_position.x) / maxf(1.0, absf(p.vel.x))
		p.damage = 0.0
		get_tree().create_timer(p.life, false, true).timeout.connect(func():
			if is_instance_valid(w) and is_instance_valid(b) and is_instance_valid(hero):
				b.strike(w, hero, (GREAT if great else QUICK) * hero._cut_k, great))
		return


## The arrow has reached a man.
func home(f: Foe3D, res: String, p: Projectile3D) -> void:
	if res == "guarded":
		Audio.sfx("block", 0.08, -3.0)
		return
	if res == "ignored" or p.power:
		return
	if f.was_open and not p.has_meta("told"):               # into the opening: seen, heard and felt
		p.set_meta("told", true)
		openings += 1
		var at := f.global_position + Vector3(0, 1.25, 0.15)
		Element.arc("star", at, Element.lie(signf(p.vel.x), 90.0), 0.9, 350.0, 0.28, 1.1)
		Combat3D.flash(at, Color(1.0, 0.82, 0.4), 2.0, 0.0, 0.18)
		Audio.sfx("guard_break", 0.05, -8.0, 1.4)
	Audio.sfx("heavy", 0.06, -3.0 if p.heavy or res == "killed" else -9.0, 0.8)
	hero._feel(0.05 if p.heavy or res == "killed" else 0.0, 4.0 if p.heavy else 2.0, 30 if p.heavy else 12)
	hero.veer = minf(hero.MAX_VEER, hero.veer + (6.0 if p.heavy else 3.5) * hero._sun_k)
	hero.veer_changed.emit(hero.veer, hero.MAX_VEER)
	hero.struck.emit(1.0 if p.heavy else 0.4)


## Out of a jump: three, one after the other, down at them.
func _fall(_delta: float) -> void:
	var t: float = hero._t
	var f := mark()
	var many := 3 if "b_fall" in stars else 1
	var v := _way(f, HARD)
	if f == null:
		v = Vector3(signf(hero.forward().x) * 26.0, -16.0, 0)
	hold.pitch = clampf(atan2(v.y, absf(v.x)), -0.7, 0.7)
	if t < 0.40 and hero.velocity.y < 0.0:          # the air holds him for as long as he shoots
		hero.velocity.y *= 0.72
	if _sent < many and left > 0 and t >= 0.14 + 0.11 * _sent:
		if _sent == 0 and hero._over_t <= 0.0:
			hero._over_t = 5.0
			loose(v, false, true, false, QUICK)
		else:
			loose(v, false, false, false, QUICK * 0.8)
		_sent += 1
		if _sent < many and left > 0:
			hold.draw = 0.6
			hold.bend(0.05, hold.pitch)
	elif _sent >= many or left <= 0:
		if t > 0.16 + 0.11 * many + 0.12:
			hero._go(Hero3D.S.MOVE)


## Something in the way that an axe or a sword would cut: nearer than any man.
func _in_the_way(f: Foe3D) -> Node3D:
	var dx := signf(hero.forward().x)
	for o in get_tree().get_nodes_in_group("choppable"):
		var gap: float = (o.global_position.x - hero.global_position.x) * dx
		if gap > 0.0 and gap < FAR and (f == null or gap < absf(f.global_position.x - hero.global_position.x)):
			return o
	return null


# ------------------------------------------------------------------ his powers

func power(which: String) -> void:
	_sent = 0
	_gone = -1.0
	hero._go(Hero3D.S.SPECIAL)
	hero._combo = 0
	hero._cut = {"rain": RAIN, "comet": COMET, "crown": CROWN}[which]
	hero._iframes = 1.2
	hero.stamina = hero.MAX_ST
	hero.stamina_changed.emit(hero.stamina, hero.MAX_ST)
	_turn_to(mark())
	hero._act("guard", 0.12)
	Audio.sfx("nagara", 0.05, -5.0, 1.1)
	hero.formed.emit({"rain": "b_rain", "comet": "b_comet", "crown": "b_crown"}[which])
	match which:
		"rain":
			hold.bend(0.24)
			hold.over_head = 1.0
			hero._call_out()
		"comet":
			hold.bend(0.45, 0.0)
		"crown":
			hold.draw = 0.6
			hold.bend(0.12, 0.0)
			hero.velocity = Vector3(0, 4.2, 0)


func power_step(delta: float) -> void:
	hero._brake(delta, 40.0)
	match hero._cut.bow:
		"rain": _rain()
		"comet": _comet(delta)
		"crown": _crown()
	if hero._t > float(hero._cut.len) and (hero._cut.bow != "crown" or hero.is_on_floor() or hero._t > 1.6):
		hero._go(Hero3D.S.MOVE)


func _rain() -> void:
	hold.pitch = 1.05
	if _sent < 3 and hero._t >= 0.30 + 0.22 * _sent:
		_sent += 1
		hold.loose()
		Audio.sfx("bow", 0.06, 0.0, 1.0)
		for i in 3:                                  # up and out of the picture: they hurt nobody
			var p := _arrow(from() + Vector3(0, 0.3, 0), Vector3(signf(hero.forward().x) * (5.0 + 2.0 * i), 34.0, 0), 0.0)
			p.shine("star")
			p.life = 0.5
			p.collides = false
		if _sent < 3:
			hold.draw = 0.6
			hold.bend(0.12, 1.05)
		var men: Array = get_tree().get_nodes_in_group("foe3d").filter(func(f):
			return f.alive() and f.is_physics_processing() and absf(f.global_position.x - hero.global_position.x) < FAR)
		men.sort_custom(func(a, b): return absf(a.global_position.x - hero.global_position.x) < absf(b.global_position.x - hero.global_position.x))
		var x := hero.global_position.x + signf(hero.forward().x) * (2.0 + 2.2 * _sent)
		var y := hero.global_position.y
		if not men.is_empty():
			var m: Foe3D = men[(_sent - 1) % men.size()]
			x = m.global_position.x
			y = m.global_position.y
		var r := ArrowRain.on(hero.get_parent(), Vector3(x, y, 0), hero, RAIN_EACH * hero._cut_k, true, 0.55)
		r.power = true


func _comet(_delta: float) -> void:
	var dx := signf(hero.forward().x)
	if _gone < 0.0:
		if fmod(hero._t, 0.14) < 1.0 / 60.0:
			var tip := from() + Vector3(dx * 0.5, 0, 0)
			Element.arc("star", tip, Element.lie(dx, 90.0), 1.0 - hero._t, 330.0, 0.22, 1.1)
		if hero._t < 0.52:
			return
		_gone = hero._t
		hold.loose()
		# along the ground as it lies, so that a slope does not carry it over their heads
		var last: Foe3D = null
		for f in get_tree().get_nodes_in_group("foe3d"):
			var d: Vector3 = f.global_position - hero.global_position
			if not f.alive() or not f.is_physics_processing() or d.x * dx < 0.0 or absf(d.x) > COMET_FAR or absf(d.y) > 0.8 + absf(d.x) * 0.3:
				continue
			if last == null or absf(d.x) > absf(last.global_position.x - hero.global_position.x):
				last = f
			get_tree().create_timer(absf(d.x) / COMET_V, false, true).timeout.connect(_comet_hits.bind(f, dx))
		var way := Vector3(dx, 0, 0)
		if last:
			way = (last.global_position + Vector3(0, 1.25, 0) - from())
			way = Vector3(dx, clampf(way.y / maxf(1.0, absf(way.x)), -0.3, 0.3), 0)
		var p := _arrow(from(), way * COMET_V, 0.0)
		p.gravity = 0.0
		p.life = COMET_FAR / COMET_V
		p.collides = false
		p.shine("star", 4.0)
		hero.spear.streak(from() + Vector3(0, 0, 0.1), dx, atan(way.y), COMET_FAR, 0.18, "star", 0.45)
		hero.velocity.x = -dx * 3.5
		Audio.sfx("bow", 0.0, 3.0, 0.7)
		Audio.sfx("swing_heavy", 0.0, 1.0, 0.8)
		Combat3D.dust(hero.global_position + Vector3(0, 0.05, 0), 1.2)
		hero._feel(0.05, 7.0, 60)


func _comet_hits(f: Foe3D, dx: float) -> void:
	if not is_instance_valid(f) or not f.alive() or not is_instance_valid(hero):
		return
	var at := f.global_position + Vector3(-dx * 0.2, 1.25, 0.15)
	f.take_hit({"damage": COMET_DMG * hero._cut_k * (1.2 if hero.kindled > 0.0 else 1.0), "heavy": true, "dir": Vector3(dx, 0, 0), "source": hero, "projectile": "arrow", "shake": 1.5, "power": true})
	f.flash_hit()
	Element.spray("star", at, Vector3(dx, 0.3, 0), 12, 1.3)
	Combat3D.impact(at, Vector3(dx, 0, 0))
	Audio.sfx("hit", 0.12, 1.0)
	hero.struck.emit(1.0)


func _crown() -> void:
	if _gone < 0.0 and hero.velocity.y < 0.0:
		hero.velocity.y = 0.0
	if _gone >= 0.0 or hero._t < 0.24:
		return
	_gone = hero._t
	hold.loose()
	Audio.sfx("arrow_volley", 0.0, 1.0, 1.1)
	Element.arc("star", hero.global_position + Vector3(0, 1.2, 0.05), Element.lie(signf(hero.forward().x)), 2.3, 350.0, 0.42, 1.2)
	hero._feel(0.05, 6.0, 50)
	var seen: Array = []                              # no man takes more than two of them
	for i in 14:
		var a := lerpf(-0.10, 1.05, float(i % 7) / 6.0)
		var side := 1.0 if i < 7 else -1.0
		var p := _arrow(hero.global_position + Vector3(side * 0.3, 1.3, 0), Vector3(side * cos(a), -sin(a), 0) * 36.0, CROWN_EACH)
		p.heavy = true
		p.power = true
		p.gravity = 0.0
		p.sharing = seen
		p.shine("star")


# ------------------------------------------------------------------ the last form

## Three arrows, each on the heels of the one before; a long step back; the bow
## goes full and everything holds its breath; then one arrow, through his guard
## and on into the distance. He stands there with the bow still up.
func pole(f: Foe3D) -> void:
	hero.sunsets += 1
	hero._go(Hero3D.S.SPECIAL)
	hero._cut = Hero3D.SUNSET
	hero._iframes = 8.0
	hero.velocity = Vector3.ZERO
	hero.kindle(8.0)
	f.hold_for_the_end(hero)
	hero.formed.emit("pole")
	hero.sunset_began.emit(f)
	var dx := signf(f.global_position.x - hero.global_position.x)
	if dx == 0.0:
		dx = 1.0
	hero.rotation.y = atan2(-dx, 0.0)
	hero._act("guard", 0.12)
	Audio.sfx("nagara", 0.0, -1.0, 0.8)
	_back_to(f, dx, 2.6, 0.18)
	await hero._beat(0.12)
	for i in 3:
		if not _still(f):
			return
		hold.draw = 0.5
		hold.bend(0.10, 0.10 - 0.09 * i)
		await hero._beat(0.15)
		if not _still(f):
			return
		hold.loose()
		Audio.sfx("bow", 0.05, 0.0, 1.0 + 0.1 * i)
		hero.spear.streak(from() + Vector3(0, 0, 0.1), dx, 0.05 - 0.10 * i, absf(f.global_position.x - from().x) + 0.8, 0.10, "star", 0.18)
		await hero._beat(0.04)
		if not _still(f):
			return
		hero._ruin_hit(f, dx, 0.22 - 0.22 * i, "star")
		await hero._beat(0.08)
	if not _still(f):
		return
	_back_to(f, dx, 4.4, 0.24)
	Combat3D.dust(hero.global_position + Vector3(0, 0.05, 0), 1.0)
	hold.bend(0.55, 0.0)
	hero.drawn.emit(hero.global_position + Vector3(0, 1.4, 0), 0.7, false)
	for i in 4:
		var tip := from() + Vector3(dx * 0.6, 0, 0)
		Element.arc("star", tip, Element.lie(dx, 90.0 - 28.0 * i), 1.05 - 0.2 * i, 335.0, 0.30, 1.1)
		Combat3D.flash(tip, hero._glint(), 0.8 + 0.4 * i, 0.0, 0.2)
		Audio.sfx("swing_heavy", 0.0, -8.0 + i * 2.0, 1.2 + 0.15 * i)
		await hero._beat(0.17)
		if not _still(f):
			return
	hold.loose()
	hero._act("guard", 0.05)
	Audio.sfx("bow", 0.0, 4.0, 0.6)
	Audio.sfx("war_cry", 0.0, -4.0, 1.1)
	hero.spear.streak(from() + Vector3(0, 0, 0.1), dx, 0.0, absf(f.global_position.x - from().x) + 7.0, 0.26, "star", 0.6)
	await hero._beat(0.05)
	if not _still(f):
		return
	hero._ruin_hit(f, dx, 0.05, "star")
	var chest := f.global_position + Vector3(0, 1.25, 0)
	for k in 3:
		Element.arc("star", chest + Vector3(dx * k * 0.8, 0, -0.5), Element.lie(dx, 90.0), 0.8 + 0.4 * k, 350.0, 0.5, 1.2)
	hero.drawn.emit(chest, 0.35, true)
	if f._anim.has_animation("kneel"):
		f._act("kneel", 0.22, 1.5)
	await hero._beat(0.16)
	hero.fell_at_last(f, dx, "star")


func _still(f: Foe3D) -> bool:
	return is_instance_valid(f) and hero.state == Hero3D.S.SPECIAL and is_inside_tree()


## So far from him, as far as there is ground.
func _back_to(f: Foe3D, dx: float, far: float, secs: float) -> void:
	var gap := absf(f.global_position.x - hero.global_position.x)
	var to := hero.global_position.x
	if gap < far:
		to -= dx * minf(far - gap, Combat3D.clear_run(hero, -dx, far - gap))
	else:
		to += dx * minf(gap - far, Combat3D.clear_run(hero, dx, gap - far))
	hero.create_tween().tween_property(hero, "global_position:x", to, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
