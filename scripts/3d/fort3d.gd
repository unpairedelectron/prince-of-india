class_name Fort3D
extends Node3D
## 3D PREVIEW level: "Assault on the Hill Fort". A playable vertical slice of the
## 3D direction: realistic MakeHuman characters with CMU motion capture, the
## same enemy tiers and trap ideas as the 2D game, third-person camera and
## touch controls. Level geometry is built here in code (placeholder stone).
##
## Route (forward is -Z): courtyard skirmish > trap corridor (spears, fire,
## swinging blade) > ramp to the rampart (brute) > boss courtyard (captain).

const HEROES_3D := ["shivaji", "pratap", "lakshmibai", "lachit"]

var hero: Hero3D
var cam: CameraRig3D
var hud: Hud3D
var checkpoints := [Vector3(0, 0.1, 6), Vector3(0, 0.1, -30), Vector3(0, 4.1, -86), Vector3(0, 4.1, -122)]
var cp := 0
var boss: Foe3D
var _done := false
var _stone: StandardMaterial3D
var _dark_stone: StandardMaterial3D
var _ground: StandardMaterial3D
var _wood: StandardMaterial3D


func _ready() -> void:
	_materials()
	_environment()
	_build_level()
	hero = Hero3D.new()
	var h: String = Game.progress.get("hero", "shivaji")
	var path := "res://assets/3d/characters/%s.glb" % h
	hero.model_path = path if ResourceLoader.exists(path) else "res://assets/3d/characters/shivaji.glb"
	add_child(hero)
	hero.global_position = checkpoints[0]
	hero.rotation.y = 0.0
	hero.died.connect(_on_hero_died)
	cam = CameraRig3D.new()
	cam.target = hero
	add_child(cam)
	cam.global_position = hero.global_position + Vector3(0, 1.5, 0)
	hud = Hud3D.new()
	add_child(hud)
	hud.bind(hero)
	hud.objective("Clear the courtyard and break into the fort.")
	hud.toast("ASSAULT ON THE HILL FORT", 3.0)
	_spawn_foes()
	Audio.play_music("battle_theme")


# ------------------------------------------------------------------ look

func _noise_mat(base: Color, scale: float, rough := 0.85) -> StandardMaterial3D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.frequency = 0.035
	n.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 512
	tex.height = 512
	tex.seamless = true
	tex.noise = n
	var g := Gradient.new()
	g.set_color(0, base.darkened(0.25))
	g.set_color(1, base.lightened(0.12))
	tex.color_ramp = g
	var nt := NoiseTexture2D.new()
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 6.0
	nt.noise = n
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.normal_enabled = true
	m.normal_texture = nt
	m.roughness = rough
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	return m


func _materials() -> void:
	_stone = _noise_mat(Color("b38c60"), 0.4)
	_dark_stone = _noise_mat(Color("86664a"), 0.45)
	_ground = _noise_mat(Color("9c7650"), 0.35, 0.95)
	_wood = _noise_mat(Color("6b4428"), 0.6, 0.7)


func _environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("6f93c4")
	sm.sky_horizon_color = Color("e9c895")
	sm.ground_horizon_color = Color("c9a274")
	sm.ground_bottom_color = Color("5a4630")
	sm.sun_angle_max = 20.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.82
	env.fog_enabled = true
	env.fog_light_color = Color("e2c49a")
	env.fog_density = 0.006
	env.glow_enabled = true
	env.glow_intensity = 0.4
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffe2b8")
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	sun.rotation = Vector3(deg_to_rad(-48), deg_to_rad(35), 0)
	add_child(sun)


# ------------------------------------------------------------------ geometry

func _box(pos: Vector3, size: Vector3, mat: Material, collide := true) -> Node3D:
	var root: Node3D = StaticBody3D.new() if collide else Node3D.new()
	root.position = pos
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


## Wall with kangura merlons along its top.
func _wall(from: Vector3, to: Vector3, h: float, thick := 1.2) -> void:
	var mid := (from + to) * 0.5
	var d := to - from
	var len := d.length()
	var along_x := absf(d.x) > absf(d.z)
	var size := Vector3(len, h, thick) if along_x else Vector3(thick, h, len)
	_box(mid + Vector3(0, h * 0.5, 0), size, _stone)
	var n := int(len / 1.6)
	for i in n:
		var t := (i + 0.5) / n
		var p := from.lerp(to, t) + Vector3(0, h + 0.35, 0)
		_box(p, Vector3(0.8, 0.7, thick * 0.9) if along_x else Vector3(thick * 0.9, 0.7, 0.8), _stone, false)


func _torch(p: Vector3) -> void:
	_box(p + Vector3(0, 1.0, 0), Vector3(0.12, 2.0, 0.12), _wood, false)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.65, 0.3)
	l.light_energy = 2.2
	l.omni_range = 7.0
	l.position = p + Vector3(0, 2.2, 0)
	add_child(l)
	var f := CPUParticles3D.new()
	f.amount = 24
	f.lifetime = 0.5
	f.direction = Vector3.UP
	f.spread = 15.0
	f.initial_velocity_min = 0.6
	f.initial_velocity_max = 1.2
	f.gravity = Vector3.ZERO
	var qm := QuadMesh.new()
	qm.size = Vector2(0.25, 0.25)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fm.vertex_color_use_as_albedo = true
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.material = fm
	f.mesh = qm
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.8, 0.3))
	g.set_color(1, Color(1, 0.2, 0.0, 0))
	f.color_ramp = g
	f.position = p + Vector3(0, 2.1, 0)
	add_child(f)


func _trap(kind: String, p: Vector3, phase := 0.0, size := Vector3(2.4, 0.1, 2.0)) -> void:
	var t := Trap3D.new()
	t.kind = kind
	t.phase = phase
	t.size = size
	t.position = p
	add_child(t)


func _build_level() -> void:
	# 1. courtyard
	_box(Vector3(0, -0.5, -10), Vector3(40, 1, 44), _ground)
	_wall(Vector3(-20, 0, 12), Vector3(20, 0, 12), 6.0)
	_wall(Vector3(-20, 0, 12), Vector3(-20, 0, -32), 6.0)
	_wall(Vector3(20, 0, 12), Vector3(20, 0, -32), 6.0)
	_wall(Vector3(-20, 0, -32), Vector3(-3, 0, -32), 6.0)
	_wall(Vector3(3, 0, -32), Vector3(20, 0, -32), 6.0)
	for p in [Vector3(-12, 0, 4), Vector3(12, 0, 4), Vector3(-12, 0, -22), Vector3(12, 0, -22)]:
		_torch(p)
	for p in [Vector3(-8, 0.6, -6), Vector3(9, 0.6, -14), Vector3(-5, 0.6, -18)]:
		_box(p, Vector3(1.2, 1.2, 1.2), _wood)   # supply crates
	# a chhatri pavilion in the courtyard
	for x in [-14.5, -11.5]:
		for z in [-8.5, -5.5]:
			_box(Vector3(x, 1.6, z), Vector3(0.35, 3.2, 0.35), _stone)
	_box(Vector3(-13, 3.35, -7), Vector3(4, 0.3, 4), _stone, false)
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.6
	sm.height = 1.6
	sm.is_hemisphere = true
	dome.mesh = sm
	dome.material_override = _stone
	dome.position = Vector3(-13, 3.5, -7)
	add_child(dome)
	# 2. trap corridor
	_box(Vector3(0, -0.5, -52), Vector3(6, 1, 40), _dark_stone)
	_wall(Vector3(-3.6, 0, -32), Vector3(-3.6, 0, -72), 5.0, 1.2)
	_wall(Vector3(3.6, 0, -32), Vector3(3.6, 0, -72), 5.0, 1.2)
	_trap("spikes", Vector3(0, 0, -38), 0.0, Vector3(5.6, 0.1, 2.4))
	_trap("fire", Vector3(-1.4, 0, -46), 0.0)
	_trap("fire", Vector3(1.4, 0, -49), 0.45)
	_trap("spikes", Vector3(0, 0, -54), 0.5, Vector3(5.6, 0.1, 2.4))
	_trap("blade", Vector3(0, 0, -61), 0.0)
	_trap("blade", Vector3(0, 0, -66), 0.5)
	# 3. ramp to the rampart
	var ramp := _box(Vector3(0, 1.8, -79), Vector3(6, 0.6, 14.8), _stone)
	ramp.rotation.x = atan2(4.0, 14.0)
	_box(Vector3(0, 1.75, -104), Vector3(10, 4.5, 36), _stone)   # rampart deck (top at y=4)
	_wall(Vector3(-5, 4, -86), Vector3(-5, 4, -122), 1.4, 0.8)
	_wall(Vector3(5, 4, -86), Vector3(5, 4, -122), 1.4, 0.8)
	_torch(Vector3(-4, 4, -100))
	_torch(Vector3(4, 4, -112))
	# 4. boss courtyard
	_box(Vector3(0, 1.75, -138), Vector3(30, 4.5, 32), _stone)
	_wall(Vector3(-15, 4, -122), Vector3(-5, 4, -122), 5.0)
	_wall(Vector3(5, 4, -122), Vector3(15, 4, -122), 5.0)
	_wall(Vector3(-15, 4, -122), Vector3(-15, 4, -154), 5.0)
	_wall(Vector3(15, 4, -122), Vector3(15, 4, -154), 5.0)
	_wall(Vector3(-15, 4, -154), Vector3(15, 4, -154), 7.0)
	for p in [Vector3(-10, 4, -130), Vector3(10, 4, -130), Vector3(-10, 4, -148), Vector3(10, 4, -148)]:
		_torch(p)
	# backdrop hills
	for i in 9:
		var hill := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 40.0 + i * 4.0
		hm.height = 30.0 + (i % 3) * 8.0
		hill.mesh = hm
		hill.material_override = _noise_mat(Color("8a7a5a"), 0.02)
		hill.position = Vector3(-140 + i * 35.0, -8.0, -230 - (i % 2) * 40.0)
		add_child(hill)


# ------------------------------------------------------------------ actors

func _foe(arch: String, p: Vector3, name := "") -> Foe3D:
	var f := Foe3D.new()
	f.archetype = arch
	f.display_name = name
	add_child(f)
	f.global_position = p
	f.rotation.y = PI
	return f


func _spawn_foes() -> void:
	for p in [Vector3(-4, 0.1, -10), Vector3(-1, 0.1, -13), Vector3(3, 0.1, -12), Vector3(6, 0.1, -9)]:
		_foe("minion", p)
	_foe("soldier", Vector3(-2, 0.1, -22))
	_foe("soldier", Vector3(4, 0.1, -24))
	_foe("archer", Vector3(-6, 0.1, -28))        # covers the courtyard from the gate
	_foe("archer", Vector3(-1.5, 4.1, -91))      # shoots down the ramp
	_foe("musket", Vector3(2.5, 4.1, -118))      # holds the rampart
	_foe("soldier", Vector3(0, 0.1, -69))
	_foe("brute", Vector3(0, 4.1, -104))
	_foe("soldier", Vector3(-2, 4.1, -112))
	_foe("minion", Vector3(2, 4.1, -114))
	boss = _foe("captain", Vector3(0, 4.1, -142), "Captain of the Fort")
	for p in [Vector3(-6, 4.1, -136), Vector3(6, 4.1, -136)]:
		_foe("minion", p)
	_foe("archer", Vector3(-11, 4.1, -150))
	boss.defeated.connect(func(_f): _victory())


func _process(_d: float) -> void:
	if hero == null:
		return
	# checkpoints by distance along the route
	for i in range(checkpoints.size() - 1, cp, -1):
		if hero.global_position.z < checkpoints[i].z + 1.0 and absf(hero.global_position.y - checkpoints[i].y) < 2.5:
			cp = i
			hud.toast("Checkpoint")
			Audio.sfx("checkpoint", 0.0, -4.0)
			match i:
				1: hud.objective("Cross the trapped corridor. Watch the red warnings.")
				2: hud.objective("Take the rampart. Brutes cannot be blocked - dodge them!")
				3:
					hud.objective("Defeat the Captain of the Fort.")
					hud.show_boss(boss)
			break
	if hero.global_position.y < -10.0 and hero.state != Hero3D.S.DEAD:
		_on_hero_died()


func _on_hero_died() -> void:
	var tw := create_tween()
	tw.tween_property(hud.fade, "color:a", 1.0, 0.4)
	tw.tween_callback(func(): hero.revive(checkpoints[cp]))
	tw.tween_property(hud.fade, "color:a", 0.0, 0.5)


func _victory() -> void:
	if _done:
		return
	_done = true
	hud.objective("")
	hud.toast("THE FORT IS TAKEN", 4.0)
	Audio.sfx("victory", 0.0, -2.0)
	await get_tree().create_timer(4.0).timeout
	var p := PanelContainer.new()
	p.theme = UiKit.theme()
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(UiKit.label("3D PREVIEW COMPLETE", 34, Game.C_GOLD))
	var l := UiKit.label("This slice shows the 3D direction. The full campaign is still the 2D game.", 18)
	v.add_child(l)
	v.add_child(UiKit.button("Main menu", func(): Game.goto(Game.SCENE_MENU)))
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(p)
	hud.add_child(c)
