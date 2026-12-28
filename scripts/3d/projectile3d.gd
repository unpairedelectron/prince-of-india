class_name Projectile3D
extends Node3D
## A physical projectile: arrow, musket ball or the hero's chakram.
## Moves under gravity and drag; each step sweeps a ray from the previous
## position to the next, so even a fast musket ball cannot tunnel through a
## body. Arrows turn to face their flight path, stick into walls, ground and
## foes, and glance off a raised shield (a parry knocks them aside). Musket
## balls kick up dust. The chakram flies flat, cuts every foe it passes once
## and curves back to its thrower.

const WORLD := 1
const HERO := 2
const FOES := 4

var kind := "arrow"            ## arrow | knife | ball | chakram
var vel := Vector3.ZERO
var gravity := 9.8
var drag := 0.0
var damage := 10.0
var shooter: Node3D
var life := 6.0
var friendly := false          ## loosed by the hero's own side: passes him by
var overhead := false          ## falls from above: a raised shield stops it whichever way he faces
var by_hand := false           ## the Rana's own shot: a shield may stop it, and he feels it land
var heavy := false             ## from a full bow
var over := false              ## not to be caught on a shield
var through := false           ## goes on through one man to the next
var power := false             ## one of his heart powers
var collides := true
var sharing: Variant = null    ## a list for several arrows together: no man takes more than two of them
var _tail: MeshInstance3D
var _done := false
var _hit: Array = []           ## chakram: foes already cut
var _back := false
var _t := 0.0
var _mesh: Node3D
var _spin_axis := Vector3.BACK      ## a spent one tumbles
var _spin := 0.0
var _bounced := false


static func fire(parent: Node, k: String, from: Vector3, v: Vector3, dmg: float, by: Node) -> Projectile3D:
	var p := Projectile3D.new()
	p.kind = k
	p.vel = v
	p.damage = dmg
	p.shooter = by as Node3D
	match k:
		"ball": p.gravity = 2.0; p.drag = 0.0; p.life = 1.5
		"chakram": p.gravity = 0.0; p.life = 2.4
		_: p.gravity = 9.8; p.drag = 0.02
	parent.add_child(p)
	p.global_position = from
	return p


func _ready() -> void:
	match kind:
		"arrow": _mesh = arrow_model()
		"knife": _mesh = _knife_mesh()
		"ball": _mesh = _ball_mesh()
		"chakram": _mesh = _chakram_mesh()
	add_child(_mesh)
	_orient()


## A line of light behind it: "" for a plain one, else the name of an Element.
func shine(what: String, long := 2.4) -> void:
	_long = long
	_what = what
	if _tail == null:
		_tail = MeshInstance3D.new()
		_tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _glow == null:
			_glow = StandardMaterial3D.new()
			_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_glow.vertex_color_use_as_albedo = true
			_glow.cull_mode = BaseMaterial3D.CULL_DISABLED
			_glow.disable_fog = true
		_tail.material_override = _glow
		add_child(_tail)
	_tail.mesh = BhalaHold._dart(what if what != "" else false)
	_draw_out()


var _long := 0.0
var _what := ""

## Painted in the picture's plane, its length along the flight, its layers
## towards the camera; it grows out of the bow with the arrow, never behind it.
func _draw_out() -> void:
	var near := 1.0 if vel.x >= 0.0 else -1.0
	var long := clampf(_t * vel.length(), 0.3, _long)
	_tail.transform = Transform3D(Basis(Vector3(0, 0, -long), Vector3(0, (0.055 if _what == "" else 0.085) * _long / 2.4, 0), Vector3(near, 0, 0)), Vector3(0, 0, long - 0.3))


static var _glow: StandardMaterial3D


func _dim() -> void:
	if _tail:
		_tail.visible = false


static func _mat(c: Color, metal := 0.0, rough := 0.6, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m


static var _arrow: ArrayMesh

## One shared mesh for every arrow: a volley is many of them.
static func arrow_model() -> Node3D:
	if _arrow == null:
		var st := SurfaceTool.new()              # in one piece: a volley is drawn quickly
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var add := func(mesh: Mesh, at: Transform3D, c: Color) -> void:
			var a := mesh.surface_get_arrays(0)
			for i in a[Mesh.ARRAY_INDEX]:
				st.set_color(c)
				st.set_normal((at.basis * (a[Mesh.ARRAY_NORMAL][i] as Vector3)).normalized())
				st.add_vertex(at * (a[Mesh.ARRAY_VERTEX][i] as Vector3))
		var cy := CylinderMesh.new()
		cy.top_radius = 0.013
		cy.bottom_radius = 0.013
		cy.height = 0.8
		cy.radial_segments = 6
		cy.rings = 1
		add.call(cy, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), Color(0.27, 0.17, 0.10))
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.022
		cone.height = 0.08
		cone.radial_segments = 6
		cone.rings = 1
		add.call(cone, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0, -0.44)), Color(0.72, 0.73, 0.77))
		for i in 3:
			var bx := BoxMesh.new()
			bx.size = Vector3(0.003, 0.03, 0.11)
			var turn := i * TAU / 3.0
			add.call(bx, Transform3D(Basis(Vector3.BACK, turn), Vector3(0, 0, 0.34) + Vector3(0, 0.022, 0).rotated(Vector3.BACK, turn)), Color(0.62, 0.52, 0.38))
		var wood := _mat(Color.WHITE, 0.0, 0.5)
		wood.vertex_color_use_as_albedo = true
		wood.vertex_color_is_srgb = true
		st.set_material(wood)
		_arrow = st.commit()
	var m := MeshInstance3D.new()
	m.mesh = _arrow
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## A katar's plain cousin: a short blade with a dark grip, point first.
func _knife_mesh() -> Node3D:
	var n := Node3D.new()
	for part in [[Vector3(0.045, 0.012, 0.24), -0.13, Color(0.8, 0.8, 0.82), 0.9], [Vector3(0.03, 0.03, 0.12), 0.05, Color(0.25, 0.14, 0.08), 0.0]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = part[0]
		m.mesh = b
		m.position.z = part[1]
		m.material_override = _mat(part[2], part[3], 0.3, 0.25 if part[3] > 0.0 else 0.0)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(m)
	return n


func _ball_mesh() -> Node3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.02
	s.height = 0.04
	m.mesh = s
	m.material_override = _mat(Color(1.0, 0.8, 0.5), 0.0, 1.0, 3.0)   # a hot streak so it can be seen
	m.scale = Vector3(1, 1, 6)
	return m


func _chakram_mesh() -> Node3D:
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.13
	t.outer_radius = 0.18
	m.mesh = t
	m.material_override = _mat(Color(0.85, 0.75, 0.45), 1.0, 0.2, 0.4)
	return m


func _orient() -> void:
	if kind == "chakram" or vel.length() < 0.01:
		return
	if has_meta("spent"):                    # it no longer flies: it turns over and over
		return
	var up := Vector3.UP if absf(vel.normalized().dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
	look_at(global_position + vel, up)


func _physics_process(delta: float) -> void:
	if _done:
		return
	_t += delta
	life -= delta
	if _tail and _tail.visible:
		_draw_out()
	if life <= 0.0:
		queue_free()
		return
	if has_meta("spent"):
		rotate(_spin_axis, _spin * delta)
	elif kind == "arrow" and _t < 0.8 and _mesh:      # the shaft bends round the bow and swims after its point
		_mesh.rotation.y = 0.075 * exp(-4.5 * _t) * sin(_t * 62.0)
		_mesh.rotation.x = 0.050 * exp(-4.5 * _t) * cos(_t * 62.0)
	if kind == "chakram":
		_chakram_steer(delta)
		_mesh.rotate_y(28.0 * delta)
	vel.y -= gravity * delta
	vel *= 1.0 - drag * delta
	var from := global_position
	var to := from + vel * delta
	if not collides:
		global_position = to
		_orient()
		return
	var q := PhysicsRayQueryParameters3D.create(from, to, (WORLD | FOES) if friendly else (WORLD | HERO | FOES))
	var ex: Array[RID] = []
	if is_instance_valid(shooter) and shooter is CollisionObject3D:
		ex.append((shooter as CollisionObject3D).get_rid())
	for f in _hit:
		if is_instance_valid(f):
			ex.append(f.get_rid())
	q.exclude = ex
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		global_position = to
		_orient()
		return
	_on_contact(r)


func _on_contact(r: Dictionary) -> void:
	var c: Object = r.collider
	var pos: Vector3 = r.position
	var dir := vel.normalized()
	if (c as Node).is_in_group("unseen"):        # a wall only the fighters feel
		global_position = pos + dir * 0.05
		return
	if has_meta("spent"):
		if c is Hero3D or c is Foe3D:
			global_position = pos + dir * 0.4   # tumble past bodies
		else:
			_lie_down(pos, r.normal)
		return
	if c is Hero3D:
		var res: String = c.take_hit({"damage": damage, "dir": Vector3(dir.x, 0, dir.z).normalized(), "source": shooter,
			"projectile": kind, "overhead": overhead, "unblockable": kind == "ball"})
		if res in ["parried", "blocked"]:
			if res == "blocked" and kind == "arrow" and c._shielded() and c.mount == null:
				_in_shield(c)
			else:
				_glance(pos, r.normal, res == "parried")
			return
		if res == "hit":
			Combat3D.impact(pos, -dir)
		_stop_in(c, pos)
		return
	if c is Foe3D:
		if not c.alive():
			global_position = pos + dir * 0.05
			return
		if sharing != null:
			if sharing.count(c) >= 2:
				_hit.append(c)
				global_position = pos + dir * 0.05
				return
			sharing.append(c)
		var blow := {"damage": damage, "heavy": kind != "arrow" or heavy, "dir": Vector3(dir.x, 0, dir.z).normalized(),
			"source": shooter, "projectile": kind}
		if by_hand:
			blow["by_hand"] = true
		if over:
			blow["over"] = true
		if power:
			blow["power"] = true
		if by_hand and heavy and pos.y - c.global_position.y > 1.52:      # aimed at the head by his own hand
			blow["damage"] = damage * 1.3
			Combat3D.flash(pos, Color(1.0, 0.85, 0.5), 1.4, 0.0, 0.12)
			Audio.sfx("parry", 0.04, -8.0, 1.3)
		if by_hand and heavy:
			blow["push"] = 1.5
		var res: String = c.take_hit(blow)
		if by_hand and is_instance_valid(shooter) and shooter.bow:
			shooter.bow.home(c, res, self)
			if res == "guarded":
				_glance(pos, r.normal, false)
				return
		Combat3D.impact(pos, -dir)
		Audio.sfx("hit", 0.1, -6.0)
		if kind == "chakram" or through:
			_hit.append(c)
			global_position = pos + dir * 0.05
			return
		_stop_in(c, pos)
		return
	if by_hand and (c as Node).is_in_group("choppable"):
		c.chop(pos, dir, heavy)
		_dim()
		queue_free()
		return
	# world: stone, earth, wood
	if kind == "chakram":
		_back = true
		vel = vel.bounce(r.normal) * 0.7
		Combat3D.sparks(pos, r.normal, 10)
		Audio.sfx("block", 0.1, -6.0)
		return
	if kind == "ball":
		Combat3D.dust(pos, 0.6)
		Combat3D.sparks(pos, r.normal, 6)
		queue_free()
		return
	Combat3D.dust(pos, 0.35)
	Audio.sfx("spike", 0.2, -12.0)
	_stop_in(null, pos)


## One little hop, then it lies flat where it is and is gone after a while.
func _lie_down(pos: Vector3, normal: Vector3) -> void:
	if not _bounced and vel.length() > 2.0:
		_bounced = true
		global_position = pos + normal * 0.04
		vel = vel.bounce(normal) * 0.32
		_spin *= 0.6
		Audio.sfx("spike", 0.2, -22.0, 1.5)
		return
	_done = true
	global_position = pos + normal * 0.03
	var z := global_basis.z
	z = z.slide(normal)
	z = z.normalized() if z.length() > 0.1 else Vector3.RIGHT.slide(normal).normalized()
	var flat := Basis(normal.cross(z).normalized(), normal, z)
	var tw := create_tween()
	tw.tween_property(self, "global_basis", flat, 0.10)
	tw.tween_interval(1.6)
	tw.tween_property(_mesh, "scale", Vector3.ONE * 0.01, 0.3)
	tw.tween_callback(queue_free)


## It has struck, and the shaft quivers.
func shiver(k := 0.13) -> void:
	if _mesh == null:
		return
	var tw := create_tween()
	tw.tween_method(func(t: float):
		_mesh.rotation.x = k * exp(-5.5 * t) * sin(t * 75.0)
		_mesh.rotation.y = k * 0.5 * exp(-5.5 * t) * cos(t * 68.0), 0.0, 1.0, 0.9)


const IN_FIGHTER := 0.5         ## seconds in a man who goes on fighting

## Arrow lodges where it struck: in a man it is pinned to his body, so it goes
## down with him. Whoever goes on fighting does not carry it about: it drops out
## of him after a moment, and he never has more than one.
func _stop_in(body: Node, pos: Vector3) -> void:
	_dim()
	if kind != "arrow":
		queue_free()
		return
	_done = true
	if body is Hero3D:
		queue_free()
		return
	if body is Foe3D:
		if body.alive():
			for p in body.find_children("*", "", true, false):
				if p is Projectile3D and p != self:
					p._drop_out()
		_pin(body, pos)
		if body.alive():
			var hold := create_tween()
			hold.tween_interval(IN_FIGHTER)
			hold.tween_callback(func():
				if is_instance_valid(body) and body.alive():
					_drop_out())
	else:
		global_position = pos + vel.normalized() * 0.12
	shiver()
	var tw := create_tween()
	tw.tween_interval(2.5 if body else 4.0)
	tw.tween_property(_mesh, "scale", Vector3.ONE * 0.01, 0.35)
	tw.tween_callback(queue_free)


## Out of the man who had it in him, and to the ground: it hurts nobody any more.
func _drop_out() -> void:
	var hold := get_parent() as BoneAttachment3D
	if not _done or hold == null or has_meta("spent"):
		return
	var level: Node = hold.get_parent()          # the level he fights in
	while level and not level is Foe3D:
		level = level.get_parent()
	if level == null or level.get_parent() == null:
		queue_free()
		return
	level = level.get_parent()
	var at := global_transform.orthonormalized()
	tree_exited.disconnect(hold.queue_free)
	hold.remove_child(self)
	hold.queue_free()
	level.add_child(self)
	global_transform = at
	vel = Vector3(-signf(vel.x) * 1.2, 1.4, randf_range(0.2, 0.8))
	_spin_axis = Vector3.BACK
	_spin = signf(vel.x) * -randf_range(5.0, 9.0)
	gravity = 9.8
	drag = 0.4
	life = 2.0
	shooter = null
	damage = 0.0
	set_meta("spent", true)
	_done = false


## The bones an arrow can lodge in.
const FLESH := ["Hips", "LowerBack", "Spine", "Spine1", "Neck", "LeftArm", "RightArm", "LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg"]

## Into the part of him nearest its path, the head at the bone, half the shaft outside.
func _pin(man: Foe3D, pos: Vector3) -> void:
	var sk := man._model.find_children("*", "Skeleton3D", true, false).front() as Skeleton3D
	if sk == null:
		queue_free()
		return
	var dir := vel.normalized()
	var best := -1
	var gap := INF
	var depth := 0.0
	for n in FLESH:
		var i := sk.find_bone(n)
		if i < 0:
			continue
		var at: Vector3 = sk.global_transform * sk.get_bone_global_pose(i).origin
		var d := (at - pos).dot(dir)
		var off := at.distance_to(pos + dir * d)
		if off < gap:
			gap = off
			best = i
			depth = d
	if best < 0:
		queue_free()
		return
	global_position = pos + dir * (depth - 0.38)
	var keep := global_transform
	var hold := BoneAttachment3D.new()
	hold.bone_idx = best
	sk.add_child(hold)
	hold.global_transform = sk.global_transform * sk.get_bone_global_pose(best)
	get_parent().remove_child(self)
	hold.add_child(self)
	global_transform = keep
	tree_exited.connect(hold.queue_free)


## Held off by the dhal: it sticks in the leather until he shakes it off.
const IN_SHIELD := 4
static var _lodged: Array = []

## He lowers it, or swings: they are shaken off.
static func shake_off() -> void:
	for p in _lodged:
		if is_instance_valid(p):
			p.create_tween().tween_property(p, "scale", Vector3.ONE * 0.01, 0.10).finished.connect(p.queue_free)
	_lodged.clear()


func _in_shield(man: Hero3D) -> void:
	_lodged = _lodged.filter(func(p): return is_instance_valid(p))
	var sk := man.dhal.get_skeleton()
	Combat3D.sparks(global_position, -vel.normalized(), 5)
	if _lodged.size() >= IN_SHIELD:
		_lodged.pop_front().queue_free()
	_lodged.append(self)
	_done = true
	var at := sk.find_bone("LeftForeArm")
	var hold := BoneAttachment3D.new()
	hold.bone_idx = at
	sk.add_child(hold)
	get_parent().remove_child(self)
	hold.add_child(self)
	# its place on the round of the shield, in the arm's own space
	var rest := sk.get_bone_global_rest(at)
	var wrist := sk.get_bone_global_rest(sk.find_bone("LeftHand")).origin
	var spot := (rest.origin + wrist) * 0.5 + Vector3(0.40, randf_range(-0.11, 0.11), randf_range(-0.11, 0.11))
	var lean := Vector3(-1.0, randf_range(-0.35, 0.35), randf_range(-0.35, 0.35)).normalized()
	transform = rest.affine_inverse() * Transform3D(Basis.looking_at(lean, Vector3.UP), spot)
	tree_exited.connect(hold.queue_free)
	shiver(0.10)
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(_mesh, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(queue_free)


## Knocked aside by a shield: tumbles away and falls.
func _glance(pos: Vector3, normal: Vector3, parried: bool) -> void:
	_dim()
	Combat3D.sparks(pos, normal, 14 if parried else 8, parried)
	var side := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	vel = normal * randf_range(2.2, 3.6) + side * 1.6 + Vector3.UP * (5.0 if parried else randf_range(2.6, 3.8))
	_spin_axis = Vector3(randf_range(-0.3, 0.3), randf_range(-0.4, 0.4), 1.0).normalized()
	_spin = randf_range(13.0, 24.0) * (-1.0 if vel.x > 0.0 else 1.0)
	_mesh.rotation = Vector3.ZERO
	gravity = 9.8
	drag = 0.4
	life = 2.0
	shooter = null
	set_meta("spent", true)
	global_position = pos + normal * 0.2
	set_physics_process(true)
	# a spent arrow no longer hurts anyone
	damage = 0.0


func _chakram_steer(delta: float) -> void:
	if not _back and _t > 0.55:
		_back = true
	if _back and is_instance_valid(shooter):
		var home := shooter.global_position + Vector3(0, 1.2, 0)
		var to := home - global_position
		if to.length() < 0.8:
			if shooter.has_method("catch_chakram"):
				shooter.catch_chakram()
			queue_free()
			return
		vel = vel.lerp(to.normalized() * 18.0, minf(1.0, 6.0 * delta))
