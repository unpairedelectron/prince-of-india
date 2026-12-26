class_name MenuStage
extends SideLevel
## The picture behind the main menu: Pratap on Chetak above the pass at dusk,
## built from the same models, props and light as the chapter itself.

const PROFILE := [Vector2(-60, 0.2), Vector2(-20, 0.0), Vector2(0, 0.4), Vector2(12, 0.4), Vector2(40, -0.6), Vector2(90, 0.0)]

var _profile := PackedVector2Array(PROFILE)
var _horse: Chetak
var _t := 0.0


func _ready() -> void:
	Hero3D.lane = 0.0
	Engine.time_scale = 1.0
	ground_tint = Color(0.98, 0.93, 0.62)
	near_shade = 0.3
	photo = true                          # the land of the first chapter: all of it is in the package
	Scenery.photo = true
	var live := PaintedLook.live
	PaintedLook.live = Game.settings.get("effects", "high") == "high"
	build_environment(Color("f0c792"), load("res://assets/env/photo/sky.jpg"))
	ground(_profile)
	_dress()
	Scenery.photo = false
	_horse = Chetak.new()
	add_child(_horse)
	_horse.global_position = Vector3(0, 0.7, 0)
	_horse.set_dir(1.0)
	_horse.halted = true
	hero = Hero3D.new()
	hero.model_path = "res://assets/3d/cast/pratap.glb"
	add_child(hero)
	hero._model.scale = Vector3.ONE * 0.93
	hero.input_enabled = false
	PaintedLook.apply(hero._model)
	hero.cloak = PaintedLook.cloak_of(hero._model)
	_horse.mount(hero)
	var c := Camera3D.new()
	c.fov = 34.0
	c.far = 900.0
	add_child(c)
	c.current = true
	_lens = c
	PaintedLook.live = live
	Game.apply_smoothing()
	_process(0.0)


var _lens: Camera3D


func _exit_tree() -> void:
	Hero3D.lane = NAN


func _range(tex: Texture2D, x: float, y: float, z: float, width: float, haze: float, mist: float, flip: bool, order: int, col: Color) -> void:
	(scenery.strip(tex, x, y, z, width, haze, mist, flip, order, col, 0.45).material_override as ShaderMaterial).set_shader_parameter("slope", 0.30)


func _dress() -> void:
	seed(1540)
	var hills := [preload("res://assets/env/photo/hills_b.webp"), preload("res://assets/env/photo/hills_a.webp")]
	for i in 3:
		_range(hills[i % 2], -420 + i * 420.0, -48, -520, 540, 0.62, 0.36, i == 1, -50 - i % 2, Color("e6c09c"))
	for i in 3:
		_range(hills[(i + 1) % 2], -190 + i * 186.0, -24, -190, 236, 0.36, 0.30, i == 1, -40 - i % 2, Color("e3b991"))
	for i in 3:
		_range(hills[i % 2], -74 + i * 74.0, -8.5, -66.0 - (i % 2) * 5.0, 96, 0.10, 0.20, i == 2, -30 - i % 2, Color("dfb283"))
	var cards := PhotoCards.new()
	cards.rng.seed = 1540
	add_child(cards)
	var put := func(kind: String, x: float, z: float, h: float, light := 1.0) -> void:
		cards.add(kind, Vector3(x, ground_y(_profile, x, z) - 0.06 * h, z), h, Color.WHITE * light)
	for p in [["crag0", -13.5, -17.0, 7.6], ["crag1", 15.5, -20.0, 8.2], ["crag0", 27.0, -27.0, 9.0], ["crag1", -27.0, -27.0, 8.6], ["dhok1", -8.4, -10.0, 4.6], ["dhok0", 11.0, -11.5, 4.9], ["dhok1", 3.0, -30.0, 5.0],
			["dhok0", -19.0, -23.0, 5.2], ["bush0", 6.8, -7.5, 1.9], ["bush1", -5.6, -7.0, 1.5], ["bush2", 9.6, -5.4, 1.3], ["thor0", 7.4, -4.8, 1.7], ["thor1", -7.6, -4.6, 1.3], ["rock0", -6.4, -5.6, 1.1], ["rock1", 5.4, -6.4, 1.5],
			["rock0", 12.4, -9.0, 2.3], ["rock1", 3.4, 2.7, 0.34], ["rock0", -4.4, 2.9, 0.42]]:
		put.call(p[0], p[1], p[2], p[3])
	for i in 150:
		var x := randf_range(-17, 19)
		var z := randf_range(-22, 3.8)
		if absf(z) > 1.2:
			put.call(["grass1", "grass2", "grass1", "reed0", "weed0"].pick_random(), x, z, randf_range(0.34, 0.72))
	cards.flush()
	scenery.add("wreck1", Vector3(5.6, ground_y(_profile, 5.6, -5.2), -5.2), Vector3.ONE, 0.4)
	scenery.flush()
	var m := FortKit.mist(Vector2(60, 5.0))
	m.position = Vector3(2, -0.2, -13.0)
	(m.material_override as ShaderMaterial).set_shader_parameter("amount", 0.34)
	(m.material_override as ShaderMaterial).set_shader_parameter("color", Color("f0c792"))
	add_child(m)
	Peafowl.by(self, Vector3(4.2, ground_y(_profile, 4.2, -3.6), -3.6)).shy = 0.0
	Peafowl.by(self, Vector3(-3.9, ground_y(_profile, -3.9, -5.0), -5.0), false).shy = 0.0
	for b in [[-4.5, -19.0], [3.4, -15.0]]:
		banner(Vector3(b[0], ground_y(_profile, b[0], b[1]), b[1]), SideLevel.MEWAR, 5.0)
	randomize()


func _process(delta: float) -> void:
	if _lens == null:
		return
	_t += delta
	# horse and rider stand left of centre, whatever the screen's shape; the lens drifts like breath
	var vp := get_viewport().get_visible_rect().size
	var wide := vp.x / maxf(1.0, vp.y)
	var x := 1.05 * wide / 2.1 + sin(_t * 0.11) * 0.18
	_lens.global_position = Vector3(x, 1.75 + sin(_t * 0.17) * 0.05, 8.2)
	_lens.look_at(Vector3(x, 2.05, 0), Vector3.UP)
	_sky_card.global_position = _lens.global_position + Vector3(0, 265.0, -850.0)
	sky.set_shader_parameter("scroll", 0.06)
