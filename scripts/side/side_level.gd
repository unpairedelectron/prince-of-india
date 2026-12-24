class_name SideLevel
extends Node3D
## Base for the 2.5D levels: real 3D characters fight along one line (the
## lane, z = 0) while the world is built in depth around them: foreground
## rocks, the fighting ground, mid-ground armies and far painted ridges.
## Subclasses override build() and script the level with the helpers here
## (terrain profiles, props, foes, triggers, captions, cinematics).

signal finished(won: bool)

var hero: Hero3D
var cam: SideCamera
var hud: SideHud
var checkpoints: Array = []      ## Array of [x, Callable or null]
var cp_pos := Vector3.ZERO
var _triggers: Array = []        ## [x, Callable, fired]
var _done := false
var _letterbox: Array = []
var _mats := {}
var level_id := ""
var title := ""
var subtitle := ""
var hero_id := "pratap"
var sun: DirectionalLight3D
var env: Environment


func _ready() -> void:
	Hero3D.lane = 0.0
	Engine.time_scale = 1.0
	hud = SideHud.new()
	add_child(hud)
	build()
	if env == null:
		build_environment()
	hero = Hero3D.new()
	var path := "res://assets/3d/characters/%s.glb" % hero_id
	hero.model_path = path if ResourceLoader.exists(path) else "res://assets/3d/characters/shivaji.glb"
	add_child(hero)
	PaintedLook.apply(hero._model, 0.011)
	hero.global_position = cp_pos
	hero.rotation.y = -PI * 0.5
	hero.died.connect(_on_hero_died)
	hud.bind(hero)
	cam = SideCamera.new()
	cam.target = hero
	add_child(cam)
	start()


func _exit_tree() -> void:
	Hero3D.lane = NAN
	Engine.time_scale = 1.0


## Override: build the level (terrain, props, foes, triggers).
func build() -> void:
	pass


## Override: what happens once the hero is in place (intro, music).
func start() -> void:
	pass


# ------------------------------------------------------------------ look

func build_environment(top := Color("7aa0cf"), horizon := Color("f0cf9c"), fog := Color("e6c79a"), fog_density := 0.012) -> void:
	env = Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = top
	sm.sky_horizon_color = horizon
	sm.ground_horizon_color = horizon.darkened(0.1)
	sm.ground_bottom_color = Color("6b5438")
	sm.sun_angle_max = 18.0
	sm.sky_curve = 0.12
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.78
	env.fog_enabled = true
	env.fog_light_color = fog
	env.fog_density = fog_density
	env.fog_sky_affect = 0.15
	env.glow_enabled = Game.settings.get("effects", "high") == "high" and not OS.has_environment("AJEYA_NOGLOW")
	env.glow_intensity = 0.35
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	var dbg := OS.get_environment("AJEYA_ENVDBG")
	if "nofog" in dbg: env.fog_enabled = false
	if "noadj" in dbg: env.adjustment_enabled = false
	if "noamb" in dbg: env.ambient_light_energy = 0.0
	if "linear" in dbg: env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color("ffe0b0")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	sun.rotation = Vector3(deg_to_rad(-38), deg_to_rad(-30), 0)
	add_child(sun)
	if "nosun" in OS.get_environment("AJEYA_ENVDBG"): sun.light_energy = 0.0
	if "nosky" in OS.get_environment("AJEYA_ENVDBG"):
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color.BLACK
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.3, 0.3, 0.3)


func noise_mat(base: Color, scale: float, rough := 0.9, freq := 0.035, bump := 5.0) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [base.to_html(), scale, freq]
	if _mats.has(key):
		return _mats[key]
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.frequency = freq
	n.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.noise = n
	var g := Gradient.new()
	g.set_color(0, base.darkened(0.22))
	g.set_color(1, base.lightened(0.10))
	tex.color_ramp = g
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	if bump > 0.0:
		var nt := NoiseTexture2D.new()
		nt.width = 256
		nt.height = 256
		nt.seamless = true
		nt.as_normal_map = true
		nt.bump_strength = bump
		nt.noise = n
		m.normal_enabled = true
		m.normal_texture = nt
	m.roughness = rough
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	_mats[key] = m
	return m


func flat_mat(c: Color, rough := 0.9, unshaded := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


# ------------------------------------------------------------------ terrain

## Fighting ground along a height profile [(x, y), ...]: a top surface from
## z_back to z_front with a collision trimesh, and a cliff face below.
func ground(profile: PackedVector2Array, mat: Material, z_back := -10.0, z_front := 16.0, collide := true) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	for i in profile.size() - 1:
		var a := profile[i]
		var b := profile[i + 1]
		var q := [Vector3(a.x, a.y, z_front), Vector3(b.x, b.y, z_front), Vector3(b.x, b.y, z_back), Vector3(a.x, a.y, z_back)]
		for idx in [0, 2, 1, 0, 3, 2]:
			st.add_vertex(q[idx])
			faces.append(q[idx])
		# front skirt so a raised step shows its face
		var lo := minf(a.y, b.y) - 30.0
		var f := [Vector3(a.x, lo, z_front), Vector3(b.x, lo, z_front), Vector3(b.x, b.y, z_front), Vector3(a.x, a.y, z_front)]
		for idx in [0, 2, 1, 0, 3, 2]:
			st.add_vertex(f[idx])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		var cs := CollisionShape3D.new()
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(faces)
		cs.shape = sh
		body.add_child(cs)
		add_child(body)


## Height of a profile at x (for placing props and actors).
static func height_at(profile: PackedVector2Array, x: float) -> float:
	for i in profile.size() - 1:
		if x >= profile[i].x and x <= profile[i + 1].x:
			var t := (x - profile[i].x) / maxf(0.001, profile[i + 1].x - profile[i].x)
			return lerpf(profile[i].y, profile[i + 1].y, t)
	return profile[profile.size() - 1].y if x > profile[0].x else profile[0].y


## A far mountain ridge: a band of noisy peaks at depth z (bigger z = nearer).
func ridge(z: float, x0: float, x1: float, base_y: float, height: float, color: Color, rough_seed := 0, jag := 0.04) -> void:
	var n := FastNoiseLite.new()
	n.seed = rough_seed
	n.frequency = jag
	n.fractal_octaves = 4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := int((x1 - x0) / 3.0)
	var prev := Vector3.ZERO
	var prev_lo := Vector3.ZERO
	for i in steps + 1:
		var x := x0 + (x1 - x0) * i / float(steps)
		var h := base_y + height * (0.55 + 0.45 * n.get_noise_1d(x)) + height * 0.25 * n.get_noise_1d(x * 4.0 + 99.0)
		var top := Vector3(x, h, z + n.get_noise_1d(x + 50.0) * 6.0)
		var lo := Vector3(x, base_y - 20.0, z)
		if i > 0:
			for v in [prev_lo, lo, top, prev_lo, top, prev]:
				st.set_color(color.lightened(0.08) if v.y > base_y + height * 0.6 else color)
				st.add_vertex(v)
		prev = top
		prev_lo = lo
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Irregular boulder: a sphere broken up by 3D noise, flat-shaded like cut stone.
func rock(p: Vector3, size: Vector3, mat: Material, collide := false, rot := -1.0) -> Node3D:
	var root: Node3D = StaticBody3D.new() if collide else Node3D.new()
	root.position = p
	var mi := MeshInstance3D.new()
	mi.mesh = _rock_mesh(randi() % 6)
	mi.scale = size
	mi.rotation = Vector3(randf_range(-0.25, 0.25), randf() * TAU if rot < 0.0 else rot, randf_range(-0.2, 0.2))
	mi.material_override = mat
	root.add_child(mi)
	if collide:
		(root as StaticBody3D).collision_layer = 1
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(size.x * 0.85, size.y * 0.9, 3.0)
		cs.shape = sh
		root.add_child(cs)
	add_child(root)
	return root


static var _rock_cache := {}


static func _rock_mesh(variant: int) -> Mesh:
	if _rock_cache.has(variant):
		return _rock_cache[variant]
	var n := FastNoiseLite.new()
	n.seed = 77 + variant * 13
	n.frequency = 1.6
	n.fractal_octaves = 2
	var sm := SphereMesh.new()
	sm.radial_segments = 14
	sm.rings = 8
	sm.radius = 0.5
	sm.height = 1.0
	var arr := sm.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var moved := PackedVector3Array()
	for v in verts:
		var d := 1.0 + 0.32 * n.get_noise_3dv(v * 2.0)
		var w := v * d
		w.y = maxf(w.y, -0.18)      # flat bottom: sits on the ground
		# facets: quantise a little for chiselled planes
		moved.append(w)
	for i in range(0, idx.size(), 3):
		for k in [0, 1, 2]:
			st.add_vertex(moved[idx[i + k]])
	st.generate_normals(true)
	var m := st.commit()
	_rock_cache[variant] = m
	return m


func box(p: Vector3, size: Vector3, mat: Material, collide := true) -> Node3D:
	var root: Node3D = StaticBody3D.new() if collide else Node3D.new()
	root.position = p
	if collide:
		(root as StaticBody3D).collision_layer = 1
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		root.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	root.add_child(mi)
	add_child(root)
	return root


## Babool / khejri style tree: a leaning trunk and flat clumps of foliage.
func tree(p: Vector3, h := 4.0, lean := 0.15) -> void:
	var root := Node3D.new()
	root.position = p
	root.rotation.y = randf() * TAU
	add_child(root)
	var bark := noise_mat(Color("5a4330"), 1.5, 0.9, 0.08, 2.0)
	var leaf := noise_mat(Color("5e6b2c"), 0.8, 0.95, 0.1, 0.0)
	var trunk := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.09 * h / 4.0
	cm.bottom_radius = 0.2 * h / 4.0
	cm.height = h * 0.75
	cm.radial_segments = 6
	trunk.mesh = cm
	trunk.material_override = bark
	trunk.position.y = h * 0.37
	trunk.rotation.z = lean
	root.add_child(trunk)
	for i in 4:
		var c := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radial_segments = 8
		s.rings = 4
		s.radius = 1.0
		s.height = 0.8
		c.mesh = s
		var r := randf_range(0.8, 1.4) * h / 4.0
		c.scale = Vector3(r * 1.5, r * 0.55, r * 1.3)
		c.position = Vector3(randf_range(-1.0, 1.0) * h / 5.0 + lean * h * 0.7, h * randf_range(0.72, 0.95), randf_range(-0.8, 0.8) * h / 5.0)
		c.material_override = leaf
		root.add_child(c)


## Grass / scrub tuft: thin blades merged into one mesh (one draw call).
func scrub(p: Vector3, n := 5, color := Color("6f6a2c")) -> void:
	var key := "scrub" + color.to_html()
	if not _mats.has(key):
		var mm := StandardMaterial3D.new()
		mm.albedo_color = color
		mm.roughness = 1.0
		mm.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats[key] = mm
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n * 2:
		var base := Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.4, 0.4))
		var w := randf_range(0.03, 0.06)
		var h := randf_range(0.35, 0.95)
		var yaw := randf() * TAU
		var side := Vector3(cos(yaw), 0, sin(yaw)) * w
		var tip := base + Vector3(randf_range(-0.25, 0.25), h, randf_range(-0.1, 0.1))
		st.set_normal(Vector3.UP)
		st.add_vertex(base - side)
		st.add_vertex(base + side)
		st.add_vertex(tip)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mats[key]
	mi.position = p
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## A banner on a pole, cloth waving in the wind.
func banner(p: Vector3, color: Color, h := 4.5, emblem := Color(1, 0.85, 0.4)) -> void:
	var pole := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.04
	cm.bottom_radius = 0.05
	cm.height = h
	pole.mesh = cm
	pole.material_override = flat_mat(Color("4a3322"), 0.7)
	pole.position = p + Vector3(0, h * 0.5, 0)
	add_child(pole)
	var cloth := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.6, 1.0)
	pm.subdivide_width = 10
	pm.subdivide_depth = 4
	pm.orientation = PlaneMesh.FACE_Z
	cloth.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/flag.gdshader")
	sm.set_shader_parameter("color", color)
	sm.set_shader_parameter("emblem", emblem)
	sm.set_shader_parameter("phase", randf() * 10.0)
	cloth.material_override = sm
	cloth.position = p + Vector3(0.8, h - 0.55, 0)
	add_child(cloth)


# ------------------------------------------------------------------ actors

func foe(arch: String, x: float, y: float, facing := -1.0, name := "", model := "") -> Foe3D:
	var f := Foe3D.new()
	f.archetype = arch
	f.display_name = name
	if model != "":
		f.model_path = model
	add_child(f)
	f.global_position = Vector3(x, y + 0.1, 0)
	f.rotation.y = -PI * 0.5 * facing
	PaintedLook.apply(f._model, 0.011)
	return f


## An extra in the background battle: animated, not interactive.
func extra(p: Vector3, clip := "idle", model := "res://assets/3d/characters/soldier.glb", yaw := 0.0) -> Node3D:
	var n: Node3D = (load(model) as PackedScene).instantiate()
	n.position = p
	n.rotation.y = yaw
	add_child(n)
	var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false)
	if ap and ap.has_animation(clip):
		ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		ap.play(clip, 0.0, randf_range(0.8, 1.15))
		ap.seek(randf() * ap.current_animation_length, true)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


func trigger(x: float, f: Callable) -> void:
	_triggers.append([x, f, false])


func checkpoint(x: float, y: float) -> void:
	checkpoints.append(Vector3(x, y + 0.2, 0))


func _process(delta: float) -> void:
	if hero == null:
		return
	var hx := hero.global_position.x
	if hero.mount != null and is_instance_valid(hero.mount):
		hx = hero.mount.global_position.x
	for t in _triggers:
		if not t[2] and hx >= t[0]:
			t[2] = true
			(t[1] as Callable).call()
	for c in checkpoints:
		if hx >= c.x and c.x > cp_pos.x:
			cp_pos = c
			hud.toast("Checkpoint", 1.2)
	if hero.global_position.y < -12.0 and hero.state != Hero3D.S.DEAD:
		_on_hero_died()
	tick(delta)


## Override for per-frame level logic.
func tick(_delta: float) -> void:
	pass


func _on_hero_died() -> void:
	if _done:
		return
	on_death()


## Override to change what a death does (default: back to the last checkpoint).
func on_death() -> void:
	var tw := create_tween()
	tw.tween_property(hud.fade, "color:a", 1.0, 0.4)
	tw.tween_callback(func():
		if hero.mount:
			hero.dismount(cp_pos)
		hero.revive(cp_pos)
		hero.rotation.y = -PI * 0.5
		on_respawn())
	tw.tween_property(hud.fade, "color:a", 0.0, 0.5)


## Override: reset level state after a respawn.
func on_respawn() -> void:
	pass


# ------------------------------------------------------------------ cinematics

func cinematic(on: bool) -> void:
	hero.input_enabled = not on
	hud.cinematic(on)


func slowmo(scale: float, real_seconds: float) -> void:
	Engine.time_scale = scale
	get_tree().create_timer(real_seconds, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


func wait(sec: float) -> void:
	await get_tree().create_timer(sec, false).timeout


func complete(caption: String, body: String) -> void:
	if _done:
		return
	_done = true
	if level_id != "":
		var won: Dictionary = Game.progress.get("side_done", {})
		won[level_id] = true
		Game.progress["side_done"] = won
		Game.save_game()
		Meta.add_stat("level")
		Meta.gain_xp(300)
	hud.end_card(caption, body)
	finished.emit(true)
