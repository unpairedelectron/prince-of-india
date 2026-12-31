class_name Combat3D
extends RefCounted
## Shared 3D combat effects and helpers: sparks, dust, musket smoke, muzzle
## flash, blade geometry from the character models, ballistic aiming.

static var _spark_mat: StandardMaterial3D
static var _smoke_mat: StandardMaterial3D
static var _drop_mat: StandardMaterial3D


static func _world() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.current_scene if tree and tree.current_scene else (tree.root if tree else null)


static func _mat_spark() -> StandardMaterial3D:
	if _spark_mat == null:
		_spark_mat = StandardMaterial3D.new()
		_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_spark_mat.vertex_color_use_as_albedo = true
		_spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var g := Gradient.new()                       # soft at the edge, not squares
		g.offsets = [0.0, 0.5, 1.0]
		g.colors = [Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]
		var t := GradientTexture2D.new()
		t.width = 16
		t.height = 16
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_spark_mat.albedo_texture = t
	return _spark_mat


static var _streak_mat: StandardMaterial3D

## Glowing splinters of steel: each a short line of light along its own way.
static func _mat_streak() -> StandardMaterial3D:
	if _streak_mat == null:
		_streak_mat = _mat_spark().duplicate()
		_streak_mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		_streak_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_streak_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_streak_mat.disable_fog = true
	return _streak_mat


static func _mat_smoke() -> StandardMaterial3D:
	if _smoke_mat == null:
		_smoke_mat = StandardMaterial3D.new()
		_smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX      # grey at night, golden at dusk
		_smoke_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_smoke_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		_smoke_mat.roughness = 1.0
		_smoke_mat.vertex_color_use_as_albedo = true
		_smoke_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_smoke_mat.albedo_texture = preload("res://assets/3d/surface/puff.png")
		_smoke_mat.particles_anim_h_frames = 2
		_smoke_mat.particles_anim_v_frames = 2
	return _smoke_mat


static func _mat_drop() -> StandardMaterial3D:
	if _drop_mat == null:
		_drop_mat = _mat_smoke().duplicate()
		_drop_mat.albedo_texture = preload("res://assets/3d/surface/drop.png")
	return _drop_mat


const GRIT := Color(0.93, 0.84, 0.66, 0.95)      ## the dust of a blow
static var _pool := {}            ## look key -> Array of CPUParticles3D, reused
static var _flare_tex: ImageTexture


## One puff of particles. Emitters are pooled: a gallop or a duel makes many
## small bursts and creating nodes for each one stutters on phones.
static func _burst(key: String, pos: Vector3, amount: int, life: float, mesh_size: float, mat: Material, color: Gradient,
		vel: Vector2, dir := Vector3.UP, spread := 180.0, gravity := Vector3(0, -9.8, 0), damping := 0.0) -> void:
	var w := _world()
	if w == null:
		return
	key = "%s%d" % [key, amount]
	var list: Array = _pool.get(key, [])
	var now := Time.get_ticks_msec()
	var p: CPUParticles3D = null
	for k in range(list.size() - 1, -1, -1):
		if not is_instance_valid(list[k]):
			list.remove_at(k)
		elif p == null and now >= int(list[k].get_meta("free_at")):
			p = list[k]
	if p == null and list.size() >= 6:
		p = list[0]                       # a very busy moment: recycle the oldest
		list.push_back(list.pop_front())
	if p == null:
		p = CPUParticles3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(mesh_size, mesh_size)
		q.material = mat
		p.mesh = q
		if mat == _streak_mat and mat != null:          # seen from the side, as everything here is
			q.size = Vector2(mesh_size * 0.75, mesh_size * 6.0)
			p.particle_flag_align_y = true
		p.amount = amount
		p.one_shot = true
		p.explosiveness = 0.95
		p.preprocess = 0.03                # else it is black until time goes on, and a hard blow holds time
		p.color_ramp = color
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.2
		if mat == _smoke_mat or mat == _drop_mat:       # each its own shape, turned its own way
			p.anim_offset_max = 1.0
			p.angle_max = 360.0 if mat == _drop_mat else 40.0
			p.angle_min = -p.angle_max
		if mat == _smoke_mat:                           # a cloud opens as it goes
			p.angular_velocity_max = 25.0
			p.angular_velocity_min = -25.0
			var c := Curve.new()
			c.max_value = 2.0
			c.add_point(Vector2(0, 0.45), 0, 4.0)
			c.add_point(Vector2(1, 1.8))
			p.scale_amount_curve = c
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(p)
		list.append(p)
	_pool[key] = list
	p.lifetime = life
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = vel.x
	p.initial_velocity_max = vel.y
	p.gravity = gravity
	p.damping_min = damping
	p.damping_max = damping
	p.global_position = pos
	p.set_meta("free_at", now + int((life + 0.2) * 1000.0))
	p.restart()


static func _ramp(a: Color, b: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	return g


## Steel on steel: bright sparks thrown along `dir`.
static func sparks(pos: Vector3, dir := Vector3.UP, amount := 22, strong := false) -> void:
	_burst("spark_s" if strong else "spark", pos, amount, 0.35 if not strong else 0.5, 0.035 if not strong else 0.05, _mat_streak(),
		_ramp(Color(1.0, 0.92, 0.66, 1), Color(1.0, 0.38, 0.06, 0)), Vector2(3.0, 7.5 if not strong else 10.0), dir, 70.0)
	flash(pos, Color(1.0, 0.8, 0.45), 1.5 if strong else 0.8, 0.0, 0.14)


## A blow that lands: pale grit and dust beaten out of cloth and mail. Never red:
## it must not be taken for blood (store_test looks at these colours).
static func impact(pos: Vector3, dir: Vector3) -> void:
	_burst("impact", pos, 9, 0.38, 0.13, _mat_drop(), _ramp(GRIT, Color(GRIT, 0.0)),
		Vector2(1.2, 3.6), dir, 38.0)
	_burst("cloth", pos, 5, 0.5, 0.30, _mat_smoke(), _ramp(Color(0.62, 0.54, 0.42, 0.34), Color(0.62, 0.54, 0.42, 0)),
		Vector2(0.3, 1.2), dir, 60.0, Vector3(0, -0.4, 0), 1.5)


## Wood chips from a struck stake.
static func splinters(pos: Vector3, dir: Vector3) -> void:
	_burst("wood", pos, 16, 0.7, 0.07, _mat_spark(), _ramp(Color(0.62, 0.42, 0.24, 1), Color(0.4, 0.26, 0.14, 0)),
		Vector2(2.0, 5.0), (dir + Vector3.UP).normalized(), 45.0)


## The line of the cut: a thin streak of light along the blade's path, gone in
## a tenth of a second. Shows where the steel landed.
static func cut_mark(pos: Vector3, sweep: Vector3, size: float) -> void:
	var w := _world()
	if w == null:
		return
	var s := Sprite3D.new()
	s.texture = _flare()
	s.shaded = false
	s.no_depth_test = true
	s.pixel_size = 0.02
	s.modulate = Color(1.0, 0.93, 0.82)
	w.add_child(s)
	s.global_position = pos + Vector3(0, 0, 0.35)
	s.rotation.z = atan2(sweep.y, sweep.x)
	s.scale = Vector3(1.1, 0.16, 1.0) * size
	var tw := s.create_tween().set_parallel(true)
	tw.tween_property(s, "scale", Vector3(1.9, 0.03, 1.0) * size, 0.13)
	tw.tween_property(s, "modulate:a", 0.0, 0.13)
	tw.chain().tween_callback(s.queue_free)


## Ground dust (footfalls, landings, arrows hitting earth).
static func dust(pos: Vector3, size := 1.0) -> void:
	_burst("dust%d" % int(size * 10.0), pos, int(8 * size) + 4, 1.0, 0.36 * size, _mat_smoke(), _ramp(Color(0.80, 0.66, 0.47, 0.62), Color(0.78, 0.66, 0.50, 0)),
		Vector2(0.4, 1.4 * size), Vector3.UP, 80.0, Vector3(0, 0.3, 0), 1.5)


## Black-powder smoke cloud that drifts and lingers.
static func smoke(pos: Vector3, dir: Vector3) -> void:
	_burst("smoke", pos, 26, 2.6, 0.55, _mat_smoke(), _ramp(Color(0.86, 0.85, 0.82, 0.75), Color(0.7, 0.7, 0.7, 0)),
		Vector2(1.0, 4.5), dir, 22.0, Vector3(0.25, 0.35, 0), 2.6)


## A four-pointed glint, drawn once in code.
static func _flare() -> ImageTexture:
	if _flare_tex == null:
		var n := 64
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x - 31.5, y - 31.5) / 31.5
				var core := pow(clampf(1.0 - d.length(), 0.0, 1.0), 3.0)
				var ray := clampf(1.0 - absf(d.x) * 14.0 * (0.25 + absf(d.y)), 0.0, 1.0) * clampf(1.0 - absf(d.y), 0.0, 1.0)
				ray = maxf(ray, clampf(1.0 - absf(d.y) * 14.0 * (0.25 + absf(d.x)), 0.0, 1.0) * clampf(1.0 - absf(d.x), 0.0, 1.0))
				img.set_pixel(x, y, Color(1, 1, 1, clampf(core + ray * ray, 0.0, 1.0)))
		_flare_tex = ImageTexture.create_from_image(img)
	return _flare_tex


## A brief glint of light (blades meeting, a raised sword catching the sun).
## A sprite, not a light: extra lights redraw every lit mesh around them.
static func flash(pos: Vector3, color: Color, size: float, _rng := 0.0, time := 0.1) -> void:
	var w := _world()
	if w == null:
		return
	var s := Sprite3D.new()
	s.texture = _flare()
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.no_depth_test = true
	s.pixel_size = 0.02
	s.modulate = color
	s.scale = Vector3.ONE * size
	w.add_child(s)
	s.global_position = pos
	var tw := s.create_tween().set_parallel(true)
	tw.tween_property(s, "scale", Vector3.ONE * size * 1.7, time)
	tw.tween_property(s, "modulate:a", 0.0, time)
	tw.chain().tween_callback(s.queue_free)


## The instant of contact is held for a few frames. Never fights slow motion.
static func hitstop(seconds: float) -> void:
	if Engine.time_scale < 0.9:
		return
	Engine.time_scale = 0.04
	(Engine.get_main_loop() as SceneTree).create_timer(seconds, true, false, true).timeout.connect(func():
		if is_equal_approx(Engine.time_scale, 0.04): Engine.time_scale = 1.0)


## The held instant of a turned blow, and for a commander's the moment after it, slowly.
static func turned_blow(slow := 0.0) -> void:
	hitstop(0.11)
	if slow <= 0.0 or not is_equal_approx(Engine.time_scale, 0.04):
		return
	var tree := Engine.get_main_loop() as SceneTree
	tree.create_timer(0.112, true, false, true).timeout.connect(func():
		if Engine.time_scale < 0.9:                # somebody else has it in hand by now
			return
		Engine.time_scale = 0.33
		tree.create_timer(slow, true, false, true).timeout.connect(func():
			if is_equal_approx(Engine.time_scale, 0.33): Engine.time_scale = 1.0))


static var _clash_tex: ImageTexture

## Steel on the dhal: thin strokes that fly out from the spot, as a pen would draw
## them, two of them long, lying along the line of the blow. Gone in a sixth of a second.
static func clash(pos: Vector3, size: float, sweep := 0.6, color := Color(1.0, 0.90, 0.66)) -> void:
	var w := _world()
	if w == null:
		return
	if _clash_tex == null:
		var n := 192
		var c := (n - 1) * 0.5
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var ways := [[0.0, 1.0, 0.030], [PI, 0.86, 0.026]]       # the long ones; then uneven splinters between them
		for i in 16:
			var turn := TAU * (i + 0.5 + 0.38 * sin(i * 5.3)) / 16.0
			ways.append([turn, 0.24 + 0.34 * absf(sin(i * 2.9 + 0.4)), 0.010 + 0.010 * absf(cos(i * 1.7))])
		for y in n:
			for x in n:
				var d := Vector2(x - c, y - c) / c
				var ink := pow(clampf(1.0 - d.length() / 0.16, 0.0, 1.0), 0.7)
				for q in ways:
					var dir := Vector2.from_angle(q[0])
					var along: float = d.dot(dir) / q[1]
					if along > 0.0 and along < 1.0:
						ink = maxf(ink, clampf((q[2] * pow(1.0 - along, 1.3) - absf(d.cross(dir))) * c + 0.5, 0.0, 1.0))
				img.set_pixel(x, y, Color(1, 1, 1, ink))
		img.generate_mipmaps()
		_clash_tex = ImageTexture.create_from_image(img)
	for k in 2:                                    # gold behind, white steel in front
		var s := Sprite3D.new()
		s.texture = _clash_tex
		s.shaded = false
		s.no_depth_test = true
		s.render_priority = 5 + k
		s.pixel_size = 0.0085
		s.modulate = Color(color, 0.8) if k == 0 else Color.WHITE
		w.add_child(s)
		s.global_position = pos + Vector3(0, 0, 0.3)
		s.rotation.z = sweep + k * 0.10
		var wide := size * (1.25 if k == 0 else 0.9)
		s.scale = Vector3(0.7, 0.7, 1.0) * wide
		var tw := s.create_tween().set_parallel(true).set_ignore_time_scale(true)
		tw.tween_property(s, "scale", Vector3(1.35, 0.55, 1.0) * wide, 0.17).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "modulate:a", 0.0, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(s.queue_free)


## Camera shake and phone vibration for a blow.
static func rumble(shake: float, ms := 0) -> void:
	shake *= float(Game.settings.get("shake", 1.0))
	if shake > 0.0:
		(Engine.get_main_loop() as SceneTree).call_group("shake_camera", "shake", shake)
	if ms > 0 and Game.settings.get("vibration", true):
		Input.vibrate_handheld(ms)


## Where the sword sits in a model: the bone it is skinned to and the hilt and
## tip in that bone's space. {} if the model has no weapon mesh.
static func blade_of(model: Node, tag := "_weapon_") -> Dictionary:
	var sk: Skeleton3D = model.find_child("Skeleton3D", true, false)
	if sk == null:
		return {}
	var mi: MeshInstance3D = null
	for c in sk.get_children():
		if c is MeshInstance3D and String(c.name).contains(tag):
			mi = c
	if mi == null or mi.mesh == null:
		return {}
	var bone := sk.find_bone(String(mi.name).get_slice(tag, 1))
	if bone < 0:
		return {}
	var rest := sk.get_bone_global_rest(bone)
	var verts: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var far := rest.origin
	var best := 0.0
	for v in verts:
		var d := v.distance_to(rest.origin)
		if d > best:
			best = d
			far = v
	var inv := rest.affine_inverse()
	var tip := inv * far
	return {"skeleton": sk, "bone": bone, "tip": tip, "hilt": tip * 0.18, "mesh": mi}


## A sword or shield that is a mesh of its own: {"mesh", "skeleton", "bone"}.
static func arm_of(model: Node, tag: String) -> Dictionary:
	for mi in model.find_children("*" + tag + "*", "MeshInstance3D", true, false):
		var sk := mi.get_parent() as Skeleton3D
		var bone := sk.find_bone(String(mi.name).get_slice(tag, 1)) if sk else -1
		if bone >= 0:
			return {"mesh": mi, "skeleton": sk, "bone": bone}
	return {}


static func blade_world(b: Dictionary) -> Array:
	var sk: Skeleton3D = b.skeleton
	var t := sk.global_transform * sk.get_bone_global_pose(b.bone)
	return [t * b.hilt, t * b.tip]


## Launch velocity for a projectile at `speed` from `from` to `to` under `g`
## (low arc). Falls back to a 40-degree lob when out of range.
## How far body `b` could go that way (up to `far`) before a wall or an edge.
static func clear_run(b: CharacterBody3D, dx: float, far: float) -> float:
	var space := b.get_world_3d().direct_space_state
	var at := 0.0
	while at < far:
		var on := minf(far, at + 0.5)
		var x := b.global_position + Vector3(dx * at, 0.8, 0)
		var wall := PhysicsRayQueryParameters3D.create(x, b.global_position + Vector3(dx * (on + 0.35), 0.8, 0), 1)
		if not space.intersect_ray(wall).is_empty():
			return at
		var foot := b.global_position + Vector3(dx * on, 0.8, 0)
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(foot, foot + Vector3(0, -1.9, 0), 1)).is_empty():
			return at
		at = on
	return far


static func ballistic(from: Vector3, to: Vector3, speed: float, g: float) -> Vector3:
	var d := to - from
	var flat := Vector3(d.x, 0, d.z)
	var x := flat.length()
	if x < 0.01:
		return Vector3.UP * speed
	var y := d.y
	var v2 := speed * speed
	var disc := v2 * v2 - g * (g * x * x + 2.0 * y * v2)
	var ang := deg_to_rad(40.0)
	if disc >= 0.0:
		ang = atan((v2 - sqrt(disc)) / (g * x))
	return flat.normalized() * cos(ang) * speed + Vector3.UP * sin(ang) * speed
